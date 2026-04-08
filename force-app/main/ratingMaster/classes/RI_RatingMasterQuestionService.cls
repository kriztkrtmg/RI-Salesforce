/**
 * Question service for ratingMaster module.
 * Uses cloned RI_RM* infrastructure for Phoenix API integration.
 * Follow-ups use RI_RMPayloadGenerator for correct deep-merge payload.
 */
public with sharing class RI_RatingMasterQuestionService {
    /**
     * Saves answered questions into the Quote_Request__c JSON payload (DML only, no callout).
     * Uses RI_RMPayloadBuilderHelper for proper type conversion (dates→epoch, phones→stripped, etc.).
     */
    public static void saveAnswers(
        String quoteRequestId,
        List<RI_RMQuestionWrapper> answeredQuestions,
        String currentHeaderApiName
    ) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }

        Map<String, Object> payload = String.isNotBlank(qr.JSON_Payload__c)
            ? (Map<String, Object>) JSON.deserializeUntyped(qr.JSON_Payload__c)
            : new Map<String, Object>();

        if (answeredQuestions != null && !answeredQuestions.isEmpty()) {
            // Answers go under "policyData" — Phoenix expects this structure
            Map<String, Object> policyData;
            if (payload.containsKey('policyData') && payload.get('policyData') instanceof Map<String, Object>) {
                policyData = (Map<String, Object>) payload.get('policyData');
            } else {
                policyData = new Map<String, Object>();
            }

            // Use PayloadBuilderHelper for proper type conversion
            policyData.putAll(
                RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(answeredQuestions, policyData)
            );

            payload.put('policyData', policyData);

            // Store form entry metadata for resume (lightweight: nickname → questions with answers)
            storeFormEntryMetadata(answeredQuestions, payload);

            // Store typeahead display labels for resume
            storeTypeaheadLabels(answeredQuestions, payload);
        }

        qr.JSON_Payload__c = JSON.serialize(payload);
        qr.Status__c = 'Answering Questions';
        if (String.isNotBlank(currentHeaderApiName)) {
            qr.Last_Stage__c = 'Q&A: ' + currentHeaderApiName;
        }
        update qr;
    }

    /**
     * Fetches follow-up questions from Phoenix.
     * Uses RI_RMQuestionCalloutService which builds the payload via RI_RMPayloadGenerator
     * (deep-merges triggering question's answer with stored JSON_Payload__c).
     * THIS IS THE CORE BUG FIX.
     */
    public static List<RI_RMQuestionWrapper> getFollowUpQuestions(
        String quoteRequestId,
        String category,
        List<RI_RMQuestionWrapper> triggeringQuestions
    ) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }

        RI_RMQuestionApiResponse apiResponse = RI_RMQuestionCalloutService.getFollowUpQuestions(
            qr,
            triggeringQuestions
        );

        List<RI_RMQuestionWrapper> followUpQuestions = new List<RI_RMQuestionWrapper>();
        if (!apiResponse.hasErrored() && apiResponse.questions != null) {
            for (RI_RMQuestionWrapper responseQuestion : apiResponse.questions) {
                if (responseQuestion.category != null && responseQuestion.category.equalsIgnoreCase(category)) {
                    followUpQuestions.add(responseQuestion);
                }
            }
        }

        // Override with stored answers for resume case
        if (!followUpQuestions.isEmpty() && String.isNotBlank(qr.JSON_Payload__c)) {
            overrideWithStoredAnswers(followUpQuestions, qr.JSON_Payload__c);
        }

        return followUpQuestions;
    }

    /**
     * Fetches questions for a specific category from Phoenix API.
     * Uses RI_RMQuestionCalloutService which sends the accumulated JSON payload.
     */
    public static List<RI_RMQuestionWrapper> getQuestionsForCategory(String quoteRequestId, String category) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }

        RI_RMQuestionApiResponse apiResponse = RI_RMQuestionCalloutService.getQuestionsByCategory(qr, category);

        List<RI_RMQuestionWrapper> questions = new List<RI_RMQuestionWrapper>();
        if (!apiResponse.hasErrored() && apiResponse.questions != null) {
            questions = apiResponse.questions;
        }

        // Override with stored answers from JSON_Payload__c
        if (!questions.isEmpty() && String.isNotBlank(qr.JSON_Payload__c)) {
            overrideWithStoredAnswers(questions, qr.JSON_Payload__c);
            Map<String, Object> fullPayload = (Map<String, Object>) JSON.deserializeUntyped(qr.JSON_Payload__c);
            restoreTypeaheadLabels(questions, fullPayload);
        }

        return questions;
    }

    /**
     * Validates all headers have their required questions answered.
     * Returns a list of header labels that have unanswered required questions.
     */
    public static List<String> validateAllHeaders(String quoteRequestId, List<String> headerApiNames) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }

        List<String> incompleteHeaders = new List<String>();
        for (String category : headerApiNames) {
            RI_RMQuestionApiResponse apiResponse = RI_RMQuestionCalloutService.getQuestionsByCategory(qr, category);
            List<RI_RMQuestionWrapper> questions = new List<RI_RMQuestionWrapper>();
            if (!apiResponse.hasErrored() && apiResponse.questions != null) {
                questions = apiResponse.questions;
            }
            if (!questions.isEmpty() && String.isNotBlank(qr.JSON_Payload__c)) {
                overrideWithStoredAnswers(questions, qr.JSON_Payload__c);
            }
            for (RI_RMQuestionWrapper q : questions) {
                if (q.isRequired && String.isBlank(q.answer)) {
                    incompleteHeaders.add(category);
                    break;
                }
            }
        }
        return incompleteHeaders;
    }

    // ── Private Helpers ──

    /**
     * Reads the stored JSON_Payload__c and overrides question answers.
     * Stored answers take priority over Phoenix defaultAnswer values.
     */
    private static void overrideWithStoredAnswers(List<RI_RMQuestionWrapper> questions, String payloadJson) {
        if (String.isBlank(payloadJson)) {
            return;
        }
        Map<String, Object> fullPayload = (Map<String, Object>) JSON.deserializeUntyped(payloadJson);
        Map<String, Object> payload;
        if (fullPayload.containsKey('policyData') && fullPayload.get('policyData') instanceof Map<String, Object>) {
            payload = (Map<String, Object>) fullPayload.get('policyData');
        } else {
            return;
        }

        Double dwellingLimit = getDwellingLimitFromPayload(questions, payload);

        // Restore form entry metadata for form questions
        Map<String, Object> formEntryData = null;
        if (
            fullPayload.containsKey('_formEntryData') &&
            fullPayload.get('_formEntryData') instanceof Map<String, Object>
        ) {
            formEntryData = (Map<String, Object>) fullPayload.get('_formEntryData');
        }

        for (RI_RMQuestionWrapper q : questions) {
            if (q.hasFormQuestions && formEntryData != null) {
                restoreFormEntryMap(q, formEntryData);
            } else {
                overrideSingleAnswer(q, payload, dwellingLimit);
            }
            if (q.followUps != null) {
                for (RI_RMQuestionWrapper fq : q.followUps) {
                    overrideSingleAnswer(fq, payload, dwellingLimit);
                }
            }
        }
    }

    /**
     * Looks up the dwelling limit from the stored payload by finding
     * the Coverage A question's acordPath and reading its value.
     */
    private static Double getDwellingLimitFromPayload(
        List<RI_RMQuestionWrapper> questions,
        Map<String, Object> payload
    ) {
        for (RI_RMQuestionWrapper q : questions) {
            if (q.questionId == RI_QIDs.QUESTION_ID_DWELLING_LIMIT && String.isNotBlank(q.acordPath)) {
                Object value = getNestedValue(payload, q.acordPath);
                if (value != null) {
                    return Double.valueOf(String.valueOf(value));
                }
            }
        }
        return 0;
    }

    /**
     * Sets a question's answer from the stored payload.
     * Converts epoch longs back to yyyy-MM-dd for date questions (LWC needs date strings).
     * Converts dollar amounts back to percentages for Coverage B/C/D questions.
     */
    private static void overrideSingleAnswer(
        RI_RMQuestionWrapper q,
        Map<String, Object> payload,
        Double dwellingLimit
    ) {
        if (String.isBlank(q.acordPath)) {
            return;
        }
        Object storedValue = getNestedValue(payload, q.acordPath);
        if (storedValue == null) {
            return;
        }
        // Date questions: payload stores epoch (Long) but LWC needs yyyy-MM-dd
        if (q.inputType != null && q.inputType.equalsIgnoreCase('date') && storedValue instanceof Long) {
            Long epoch = (Long) storedValue;
            DateTime dt = DateTime.newInstance(epoch);
            q.answer = dt.format('yyyy-MM-dd');
        } else if (q.inputType != null && q.inputType.equalsIgnoreCase('date') && storedValue instanceof Decimal) {
            Long epoch = ((Decimal) storedValue).longValue();
            DateTime dt = DateTime.newInstance(epoch);
            q.answer = dt.format('yyyy-MM-dd');
        } else if (
            RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(q.questionId) && dwellingLimit > 0
        ) {
            // Reverse the percentage-to-dollar conversion done in RI_RMPayloadBuilderHelper.getQuestionAnswer()
            Decimal dollarValue = Decimal.valueOf(String.valueOf(storedValue));
            Decimal percentage = (dollarValue * 100).divide(dwellingLimit, 2, RoundingMode.HALF_UP);
            q.answer = percentage.stripTrailingZeros().toPlainString();
        } else {
            q.answer = String.valueOf(storedValue);
        }
    }

    /**
     * Stores form entry metadata under _formEntryData in the root payload.
     * Each form question's entries are stored as Map<nickname, List<{questionId, answer, ...}>>.
     * This lightweight data enables resume without reversing the processed payload.
     */
    private static void storeFormEntryMetadata(
        List<RI_RMQuestionWrapper> answeredQuestions,
        Map<String, Object> payload
    ) {
        Map<String, Object> formEntryData = new Map<String, Object>();
        if (payload.containsKey('_formEntryData') && payload.get('_formEntryData') instanceof Map<String, Object>) {
            formEntryData = (Map<String, Object>) payload.get('_formEntryData');
        }

        for (RI_RMQuestionWrapper q : answeredQuestions) {
            if (q.hasFormQuestions && q.formEntryMap != null && !q.formEntryMap.isEmpty()) {
                // Serialize the formEntryMap for this question
                formEntryData.put(q.questionId, q.formEntryMap);
            }
        }

        if (!formEntryData.isEmpty()) {
            payload.put('_formEntryData', formEntryData);
        }
    }

    /**
     * Restores formEntryMap on a form question from stored _formEntryData.
     */
    private static void restoreFormEntryMap(RI_RMQuestionWrapper q, Map<String, Object> formEntryData) {
        if (!formEntryData.containsKey(q.questionId)) {
            return;
        }
        Object stored = formEntryData.get(q.questionId);
        if (stored instanceof Map<String, Object>) {
            // Deserialize back into the wrapper's formEntryMap
            String serialized = JSON.serialize(stored);
            q.formEntryMap = (Map<String, List<RI_RMQuestionWrapper>>) JSON.deserialize(
                serialized,
                Map<String, List<RI_RMQuestionWrapper>>.class
            );
        }
    }

    /**
     * Reads a value from a nested map using a dot-separated ACORD path.
     */
    private static Object getNestedValue(Map<String, Object> payload, String path) {
        List<String> parts = path.split('\\.');
        Object current = payload;
        for (String part : parts) {
            if (current == null) {
                return null;
            }
            String key = part;
            Integer arrayIndex = null;
            if (key.contains('[')) {
                arrayIndex = Integer.valueOf(key.substringBetween('[', ']'));
                key = key.substringBefore('[');
            }
            if (current instanceof Map<String, Object>) {
                current = ((Map<String, Object>) current).get(key);
            } else {
                return null;
            }
            if (arrayIndex != null && current instanceof List<Object>) {
                List<Object> arr = (List<Object>) current;
                current = arrayIndex < arr.size() ? arr[arrayIndex] : null;
            }
        }
        return current;
    }

    /**
     * Stores typeahead display labels in the root payload under _typeaheadLabels.
     * Maps questionId → answerLabel for typeahead questions that have a label set.
     */
    private static void storeTypeaheadLabels(List<RI_RMQuestionWrapper> answeredQuestions, Map<String, Object> payload) {
        Map<String, Object> labels = new Map<String, Object>();
        if (payload.containsKey('_typeaheadLabels') && payload.get('_typeaheadLabels') instanceof Map<String, Object>) {
            labels = (Map<String, Object>) payload.get('_typeaheadLabels');
        }
        for (RI_RMQuestionWrapper q : answeredQuestions) {
            if (q.isTypeAhead == true && String.isNotBlank(q.answerLabel)) {
                labels.put(q.questionId, q.answerLabel);
            }
            if (q.followUps != null) {
                for (RI_RMQuestionWrapper fq : q.followUps) {
                    if (fq.isTypeAhead == true && String.isNotBlank(fq.answerLabel)) {
                        labels.put(fq.questionId, fq.answerLabel);
                    }
                }
            }
        }
        if (!labels.isEmpty()) {
            payload.put('_typeaheadLabels', labels);
        }
    }

    /**
     * Restores typeahead answerLabel from stored _typeaheadLabels in the payload.
     */
    private static void restoreTypeaheadLabels(List<RI_RMQuestionWrapper> questions, Map<String, Object> fullPayload) {
        if (!fullPayload.containsKey('_typeaheadLabels') || !(fullPayload.get('_typeaheadLabels') instanceof Map<String, Object>)) {
            return;
        }
        Map<String, Object> labels = (Map<String, Object>) fullPayload.get('_typeaheadLabels');
        for (RI_RMQuestionWrapper q : questions) {
            if (q.isTypeAhead == true && labels.containsKey(q.questionId)) {
                q.answerLabel = String.valueOf(labels.get(q.questionId));
            }
            if (q.followUps != null) {
                for (RI_RMQuestionWrapper fq : q.followUps) {
                    if (fq.isTypeAhead == true && labels.containsKey(fq.questionId)) {
                        fq.answerLabel = String.valueOf(labels.get(fq.questionId));
                    }
                }
            }
        }
    }
}