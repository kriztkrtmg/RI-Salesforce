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

        // After a submit, JSON_Payload__c is in the prism-next shape (statusOfTransaction
        // at root, policyData nested under the LOB section). Unwrap to flat shape; if a
        // partial flat policyData is also present, deep-merge so newer answers survive.
        RI_RMPayloadBuilderHelper.unwrapPrismNextShape(payload, qr.Line_of_Business_Type__c);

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
        }

        qr.JSON_Payload__c = JSON.serialize(payload);
        qr.Status__c = 'Answering Questions';
        if (String.isNotBlank(currentHeaderApiName)) {
            qr.Last_Stage__c = 'Q&A: ' + currentHeaderApiName;
        }
        update qr;
    }

    /**
     * Flips the QR into 'Ready to Submit' — Q&A done, awaiting the Prism batch.
     * Called when the user clears the last dynamic header so multi-policy resume can tell
     * "still mid-Q&A" from "finished Q&A, waiting on sibling policies".
     */
    public static void markQuoteRequestReadyToSubmit(Id quoteRequestId) {
        if (quoteRequestId == null) {
            return;
        }
        Quote_Request__c qr = new Quote_Request__c(Id = quoteRequestId);
        qr.Status__c = 'Ready to Submit';
        update qr;
    }

    /**
     * Fetches follow-up questions from Phoenix.
     * Uses RI_RMQuestionCalloutService which builds the payload via RI_RMPayloadGenerator
     * (deep-merges triggering question's answer with stored JSON_Payload__c).
     *
     * Prefill priority for follow-ups: JSON (key present) > Property/Asset > Phoenix default.
     * When selectedAssetId is non-blank, the matching Vehicle__c/Driver__c record is applied
     * with fillBlanksOnly=true so only still-empty follow-ups pick up the chip-selected asset's data.
     */
    public static List<RI_RMQuestionWrapper> getFollowUpQuestions(
        String quoteRequestId,
        String category,
        List<RI_RMQuestionWrapper> triggeringQuestions,
        String selectedAssetId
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

        // Merge SObject field mappings onto questions before storing/prefilling
        applyFieldDefinitions(qr, category, followUpQuestions);

        // Prefill priority: JSON (key present) > Property/Asset > Phoenix default.
        Set<String> resolvedFromJson = new Set<String>();
        if (!followUpQuestions.isEmpty() && String.isNotBlank(qr.JSON_Payload__c)) {
            resolvedFromJson = overrideWithStoredAnswers(followUpQuestions, qr.JSON_Payload__c);
        }
        RI_RMAssetService.prepopulateHomeQuestions(qr, followUpQuestions, resolvedFromJson);

        // Parties: fill Contact-sourced follow-ups from the Account's primary Contact.
        RI_RMAssetService.prepopulateContactQuestions(qr, followUpQuestions, resolvedFromJson);

        // Auto only: when a chip was picked for the parent entry, inherit that asset's
        // values on any still-blank follow-up.
        if (String.isNotBlank(selectedAssetId)) {
            RI_RMAssetService.prepopulateFromAsset(qr, followUpQuestions, selectedAssetId, resolvedFromJson);
        }

        backfillMissingChoices(qr, followUpQuestions);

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

        // Bubble Phoenix errors to the caller instead of silently returning an empty list.
        // The LWC was hiding silent API failures behind empty question pages.
        if (apiResponse.hasErrored()) {
            String msg = apiResponse.errors != null && String.isNotBlank(apiResponse.errors.message)
                ? apiResponse.errors.message
                : 'Phoenix returned an error loading questions for ' + category;
            throw new AuraHandledException('[' + category + '] ' + msg);
        }

        List<RI_RMQuestionWrapper> questions = apiResponse.questions != null
            ? apiResponse.questions
            : new List<RI_RMQuestionWrapper>();

        // Merge SObject field mappings onto questions before storing/prefilling
        applyFieldDefinitions(qr, category, questions);

        // Prefill priority: JSON (key present) > Property > Phoenix default.
        Set<String> resolvedFromJson = new Set<String>();
        if (!questions.isEmpty() && String.isNotBlank(qr.JSON_Payload__c)) {
            resolvedFromJson = overrideWithStoredAnswers(questions, qr.JSON_Payload__c);
        }
        RI_RMAssetService.prepopulateHomeQuestions(qr, questions, resolvedFromJson);

        // Parties: fill Contact-sourced questions from the Account's primary Contact.
        RI_RMAssetService.prepopulateContactQuestions(qr, questions, resolvedFromJson);

        backfillMissingChoices(qr, questions);

        return questions;
    }

    /**
     * Validates the user's latest answers against Phoenix's per-question rules
     * (e.g. valuePurchaseDate must be ≤ next-year-from-today). Posts to /validations
     * and decorates the input list with validationFailedMessage on each failed
     * question. No DML — safe to call before saveAnswers from the LWC.
     *
     * Phoenix evaluates the whole payload at once, so `category` is informational
     * only (kept for parity with the LWC call shape; logged for traceability).
     * Recurses into followUps and formEntryMap entries via the helper walker.
     */
    public static List<RI_RMQuestionWrapper> validateAnswers(
        String quoteRequestId,
        String category,
        List<RI_RMQuestionWrapper> answeredQuestions
    ) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }
        if (answeredQuestions == null || answeredQuestions.isEmpty()) {
            return answeredQuestions;
        }

        List<RI_RMValidationFailedMessage> failures = RI_RMQuestionCalloutService.validateAnswers(
            qr,
            answeredQuestions
        );
        if (failures == null || failures.isEmpty()) {
            return answeredQuestions;
        }

        Map<String, String> messageMap = RI_RatingMasterQuestionServiceHelper.toMessageMap(failures);
        RI_RatingMasterQuestionServiceHelper.attachValidationMessages(answeredQuestions, messageMap);
        return answeredQuestions;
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
     * Merges Quote_Field_Definition__mdt mappings onto each question so
     * RI_RMAssetService.fillupAnswerToQuestions can resolve SObject fields
     * for both auto (vehicle/driver chip pick) and home (Property__c prefill).
     * Recurses into formQuestions and followUps because vehicles/drivers are
     * form entries — missing that recursion would leave chip prefill silently broken.
     */
    private static void applyFieldDefinitions(
        Quote_Request__c qr,
        String category,
        List<RI_RMQuestionWrapper> questions
    ) {
        if (questions == null || questions.isEmpty() || qr == null) {
            return;
        }
        RI_LineOfBusinessType lob;
        try {
            lob = RI_LineOfBusinessType.valueOf(qr.Line_of_Business_Type__c);
        } catch (Exception e) {
            return;
        }

        List<Quote_Field_Definition__mdt> defs = RI_RMFieldDefinitionHelper.getDefinitionsForCategory(lob, category);
        if (defs == null || defs.isEmpty()) {
            return;
        }
        Map<String, Quote_Field_Definition__mdt> defsByQuestionId = new Map<String, Quote_Field_Definition__mdt>();
        for (Quote_Field_Definition__mdt def : defs) {
            if (String.isNotBlank(def.Question_Id__c)) {
                defsByQuestionId.put(def.Question_Id__c, def);
            }
        }
        if (defsByQuestionId.isEmpty()) {
            return;
        }
        applyDefinitionsRecursive(questions, defsByQuestionId);
    }

    private static void applyDefinitionsRecursive(
        List<RI_RMQuestionWrapper> questions,
        Map<String, Quote_Field_Definition__mdt> defsByQuestionId
    ) {
        if (questions == null) {
            return;
        }
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (q.questionId != null && defsByQuestionId.containsKey(q.questionId)) {
                q.mergeDataFromFieldDefinition(defsByQuestionId.get(q.questionId));
            }
            if (q.formQuestions != null && !q.formQuestions.isEmpty()) {
                applyDefinitionsRecursive(q.formQuestions, defsByQuestionId);
            }
            if (q.followUps != null && !q.followUps.isEmpty()) {
                applyDefinitionsRecursive(q.followUps, defsByQuestionId);
            }
        }
    }

    /**
     * Server-side guarantee that any prefilled list question returned to the LWC
     * has its `choices` populated. Without this, prefilled answers render as blank
     * dropdowns until the LWC's async autoFetchMissingChoices catches up — a race
     * that QA hit on Homeowners (Exterior Wall, Foundation) and on vehicle
     * Year/Make/Model/SubModel during resume.
     *
     * Walks top-level questions, followUps, and formEntryMap entries. For form
     * entries the entry's own answered questions are added to the parent context
     * so dependent lookups (Make-after-Year, Model-after-Make, SubModel-after-Model)
     * resolve correctly.
     */
    private static void backfillMissingChoices(Quote_Request__c qr, List<RI_RMQuestionWrapper> questions) {
        if (qr == null || questions == null || questions.isEmpty()) {
            return;
        }
        List<RI_RMQuestionWrapper> contextAnswers = collectAnsweredQuestions(questions);
        backfillChoicesRecursive(qr, questions, contextAnswers);
    }

    private static List<RI_RMQuestionWrapper> collectAnsweredQuestions(List<RI_RMQuestionWrapper> questions) {
        List<RI_RMQuestionWrapper> answered = new List<RI_RMQuestionWrapper>();
        if (questions == null) {
            return answered;
        }
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (String.isNotBlank(q.questionId) && String.isNotBlank(q.answer)) {
                answered.add(q);
            }
            if (q.followUps != null) {
                answered.addAll(collectAnsweredQuestions(q.followUps));
            }
        }
        return answered;
    }

    private static void backfillChoicesRecursive(
        Quote_Request__c qr,
        List<RI_RMQuestionWrapper> questions,
        List<RI_RMQuestionWrapper> contextAnswers
    ) {
        if (questions == null) {
            return;
        }
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (shouldBackfillChoices(q) && hasCalloutBudget()) {
                try {
                    List<RI_RMChoiceWrapper> fetched = RI_RMChoiceCalloutService.getChoicesForQuestion(
                        qr,
                        q.questionId,
                        contextAnswers
                    );
                    if (fetched != null && !fetched.isEmpty()) {
                        q.choices = fetched;
                    }
                    // Empty result / 5xx-exhausted / socket failure: leave choices blank
                    // and let the LWC cascade detect it. The LWC owns the inline-error UX
                    // and debounces it so transient failures rescued by the cascade
                    // don't flash a misleading error.
                } catch (Exception e) {
                    // Same — LWC handles surfacing.
                }
            }
            if (q.followUps != null) {
                backfillChoicesRecursive(qr, q.followUps, contextAnswers);
            }
            if (q.formEntryMap != null && !q.formEntryMap.isEmpty()) {
                for (List<RI_RMQuestionWrapper> entryQuestions : q.formEntryMap.values()) {
                    List<RI_RMQuestionWrapper> entryContext = new List<RI_RMQuestionWrapper>(contextAnswers);
                    entryContext.addAll(collectAnsweredQuestions(entryQuestions));
                    backfillChoicesRecursive(qr, entryQuestions, entryContext);
                }
            } else if (q.formQuestions != null && !q.formQuestions.isEmpty()) {
                // No entries yet (fresh form) — still backfill template questions so
                // the "add entry" flow shows populated dropdowns on first expand.
                backfillChoicesRecursive(qr, q.formQuestions, contextAnswers);
            }
        }
    }

    private static Boolean shouldBackfillChoices(RI_RMQuestionWrapper q) {
        if (q == null || String.isBlank(q.questionId)) {
            return false;
        }
        if (q.inputType == null || !q.inputType.equalsIgnoreCase('list')) {
            return false;
        }
        if (q.isTypeAhead == true) {
            return false;
        }
        return q.choices == null || q.choices.isEmpty();
    }

    private static Boolean hasCalloutBudget() {
        return Limits.getCallouts() < Limits.getLimitCallouts() - 2;
    }

    /**
     * Reads the stored JSON_Payload__c and overrides question answers.
     * Prefill priority: JSON (key present) wins over Property, which wins over Phoenix default.
     * Key presence — not non-null value — defines "resolved from JSON": a stored null means
     * the user cleared the answer and we must respect that over any Property/Phoenix fallback.
     * Returns the set of question IDs resolved from the payload so the caller can skip them
     * during object-based prefill.
     */
    private static Set<String> overrideWithStoredAnswers(List<RI_RMQuestionWrapper> questions, String payloadJson) {
        Set<String> resolvedIds = new Set<String>();
        if (String.isBlank(payloadJson)) {
            return resolvedIds;
        }
        Map<String, Object> fullPayload = (Map<String, Object>) JSON.deserializeUntyped(payloadJson);
        Map<String, Object> payload;
        if (fullPayload.containsKey('policyData') && fullPayload.get('policyData') instanceof Map<String, Object>) {
            payload = (Map<String, Object>) fullPayload.get('policyData');
        } else {
            return resolvedIds;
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
            if (q.hasFormQuestions) {
                if (formEntryData != null) {
                    restoreFormEntryMap(q, formEntryData);
                }
                // Fallback: if _formEntryData was missing or restore produced nothing,
                // reconstruct entries from policyData arrays (vehicles/drivers)
                if (q.formEntryMap == null || q.formEntryMap.isEmpty()) {
                    reconstructFormEntryMapFromPolicyData(q, payload);
                }
            } else if (overrideSingleAnswer(q, payload, dwellingLimit) && String.isNotBlank(q.questionId)) {
                resolvedIds.add(q.questionId);
            }
            if (q.followUps != null) {
                for (RI_RMQuestionWrapper fq : q.followUps) {
                    if (overrideSingleAnswer(fq, payload, dwellingLimit) && String.isNotBlank(fq.questionId)) {
                        resolvedIds.add(fq.questionId);
                    }
                }
            }
        }

        // Convert percentage questions whose answers still come from Phoenix defaults (dollar amounts).
        // overrideSingleAnswer skips questions with no stored value in the payload, so on first visit
        // to the Coverage step, B/C/D keep their raw Phoenix dollar amounts — convert to percentages.
        if (dwellingLimit > 0) {
            for (RI_RMQuestionWrapper q : questions) {
                if (
                    RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(q.questionId) &&
                    String.isNotBlank(q.answer)
                ) {
                    Object storedValue = String.isNotBlank(q.acordPath) ? getNestedValue(payload, q.acordPath) : null;
                    if (storedValue == null) {
                        try {
                            Decimal dollarValue = Decimal.valueOf(q.answer);
                            Decimal percentage = (dollarValue * 100)
                                .divide(Decimal.valueOf(dwellingLimit), 2, RoundingMode.HALF_UP);
                            q.answer = percentage.stripTrailingZeros().toPlainString();
                        } catch (Exception e) {
                            // Keep original answer if conversion fails
                        }
                    }
                }
            }
        }
        return resolvedIds;
    }

    /**
     * Returns true when the payload contains the given dot-separated path,
     * regardless of whether the stored value is null.
     * Distinguishes "user cleared this answer" (key present, null value) from
     * "user never touched this question" (key absent).
     */
    private static Boolean hasNestedKey(Map<String, Object> payload, String path) {
        if (payload == null || String.isBlank(path)) {
            return false;
        }
        List<String> parts = path.split('\\.');
        Object current = payload;
        for (Integer i = 0; i < parts.size(); i++) {
            if (!(current instanceof Map<String, Object>)) {
                return false;
            }
            String key = parts[i];
            Integer arrayIndex = null;
            if (key.contains('[')) {
                arrayIndex = Integer.valueOf(key.substringBetween('[', ']'));
                key = key.substringBefore('[');
            }
            Map<String, Object> asMap = (Map<String, Object>) current;
            if (!asMap.containsKey(key)) {
                return false;
            }
            current = asMap.get(key);
            if (arrayIndex != null) {
                if (!(current instanceof List<Object>)) {
                    return false;
                }
                List<Object> arr = (List<Object>) current;
                if (arrayIndex >= arr.size()) {
                    return false;
                }
                current = arr[arrayIndex];
            }
        }
        return true;
    }

    /**
     * Looks up the dwelling limit from the stored payload by finding
     * the Coverage A question's acordPath and reading its value.
     * Falls back to Coverage A's own answer (from Phoenix API default)
     * when the payload doesn't have a stored value yet (first visit to Coverage step).
     */
    private static Double getDwellingLimitFromPayload(
        List<RI_RMQuestionWrapper> questions,
        Map<String, Object> payload
    ) {
        for (RI_RMQuestionWrapper q : questions) {
            if (q.questionId == RI_QIDs.QUESTION_ID_DWELLING_LIMIT) {
                // First try stored payload
                if (String.isNotBlank(q.acordPath)) {
                    Object value = getNestedValue(payload, q.acordPath);
                    if (value != null) {
                        return Double.valueOf(String.valueOf(value));
                    }
                }
                // Fallback: use question's own answer (from Phoenix API default)
                if (String.isNotBlank(q.answer)) {
                    try {
                        return Double.valueOf(q.answer);
                    } catch (Exception e) {
                        // Not a valid number, skip
                    }
                }
            }
        }
        return 0;
    }

    /**
     * Sets a question's answer from the stored payload.
     * Returns true when the payload "resolved" the question — the acordPath key is present,
     * even if the stored value is null (user cleared the answer). Caller uses the result to
     * skip Property/Phoenix fallback prefill on those questions.
     * Converts epoch longs back to yyyy-MM-dd for date questions (LWC needs date strings).
     * Converts dollar amounts back to percentages for Coverage B/C/D questions.
     */
    private static Boolean overrideSingleAnswer(
        RI_RMQuestionWrapper q,
        Map<String, Object> payload,
        Double dwellingLimit
    ) {
        if (String.isBlank(q.acordPath)) {
            return false;
        }
        String lookupPath = q.acordPath;
        // Multi-select questions store the entire array at the path minus its trailing
        // [index] / [$] segment. The write side (RI_RMPayloadBuilderHelper) strips the
        // bracket suffix before putting the list under e.g. discount.discountsThatApply.
        // Mirror that here so we read the whole List instead of descending into a
        // single element (which would show only the first option as selected).
        if (q.isMultiSelect) {
            Integer bracketIdx = lookupPath.lastIndexOf('[');
            if (bracketIdx >= 0 && lookupPath.endsWith(']')) {
                lookupPath = lookupPath.substring(0, bracketIdx);
            }
        }
        if (!hasNestedKey(payload, lookupPath)) {
            return false;
        }
        Object storedValue = getNestedValue(payload, lookupPath);
        // Key present with a null value → user cleared this answer; honor it over any fallback.
        if (storedValue == null) {
            q.answer = null;
            return true;
        }
        // Skip Boolean values for non-boolean questions — a stored true/false from policyData
        // (e.g., telematicsIndicator) is never a valid answer for list/text/date questions.
        // Treat as "not resolved" so downstream fallback (Property) gets a chance.
        if (storedValue instanceof Boolean && (q.inputType == null || !q.inputType.equalsIgnoreCase('boolean'))) {
            return false;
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
        } else if (storedValue instanceof List<Object>) {
            // Multi-select fields: JSON_Payload stores an array; the wrapper's
            // `answer` is String, so join with ',' (no spaces/parens). The LWC
            // splits on ',' to rebuild the selected set.
            List<String> parts = new List<String>();
            for (Object v : (List<Object>) storedValue) {
                if (v != null) {
                    parts.add(String.valueOf(v));
                }
            }
            q.answer = String.join(parts, ',');
        } else if (
            q.inputType != null &&
            q.inputType.equalsIgnoreCase('address') &&
            storedValue instanceof Map<String, Object>
        ) {
            // Address acordPaths resolve to the ACORD address object
            // (line1/stateOrProvinceCode/...). Serialize it as JSON using the answer-shape
            // keys (street/stateCode/...) the LWC and convertAnswerForType expect, so the
            // value renders and round-trips instead of being String.valueOf'd into a
            // non-JSON dump like {line1=...} — which both displayed raw and corrupted the
            // payload into a String that later failed a Map<String,Object> cast (VRNA-12416).
            q.answer = JSON.serialize(RI_AddressHelpers.translateFromPayload((Map<String, Object>) storedValue));
        } else {
            q.answer = String.valueOf(storedValue);
        }
        return true;
    }

    /**
     * Stores form entry metadata under _formEntryData in the root payload.
     * Uses a lightweight format (questionId + answer + display fields only) to avoid
     * fragile serialization of full RI_RMQuestionWrapper objects with nested types.
     *
     * Falls back to formEntries (List<List<>>) when formEntryMap (Map<String, List<>>)
     * is null — Apex JSON.deserialize can silently drop the complex Map generic type
     * while the simpler List<List<>> deserializes correctly.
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
            if (!q.hasFormQuestions) {
                continue;
            }

            Map<String, Object> lightweightEntries = new Map<String, Object>();

            if (q.formEntryMap != null && !q.formEntryMap.isEmpty()) {
                // Primary: use formEntryMap which has named keys ("Vehicle 1", etc.)
                for (String entryName : q.formEntryMap.keySet()) {
                    lightweightEntries.put(entryName, toLightweightQuestions(q.formEntryMap.get(entryName)));
                }
            } else if (q.formEntries != null && !q.formEntries.isEmpty()) {
                // Fallback: formEntryMap was null (complex generic type deserialization failure),
                // but formEntries (List<List<>>) deserialized correctly. Generate entry names.
                Integer counter = 1;
                for (List<RI_RMQuestionWrapper> entry : q.formEntries) {
                    lightweightEntries.put('Entry ' + counter, toLightweightQuestions(entry));
                    counter++;
                }
            }

            if (!lightweightEntries.isEmpty()) {
                formEntryData.put(q.questionId, lightweightEntries);
            } else {
                // Form question was sent with zero entries — user removed every
                // pill. Drop the prior stored metadata so resume doesn't rebuild
                // the deleted pills from _formEntryData (the policyData array
                // is already cleared by processFormQuestion).
                formEntryData.remove(q.questionId);
            }
        }

        // Always re-attach _formEntryData (even when emptied) so the clear
        // sticks through JSON.serialize. A leftover non-empty _formEntryData
        // from a previous save would otherwise survive untouched.
        payload.put('_formEntryData', formEntryData);
    }

    /**
     * Converts a list of full RI_RMQuestionWrapper objects to lightweight maps
     * containing only the fields needed for restore and display.
     */
    private static List<Map<String, Object>> toLightweightQuestions(List<RI_RMQuestionWrapper> questions) {
        List<Map<String, Object>> lightweight = new List<Map<String, Object>>();
        for (RI_RMQuestionWrapper entryQ : questions) {
            Map<String, Object> lightQ = new Map<String, Object>();
            lightQ.put('questionId', entryQ.questionId);
            lightQ.put('answer', entryQ.answer != null ? String.valueOf(entryQ.answer) : null);
            lightQ.put('label', entryQ.label);
            lightQ.put('category', entryQ.category);
            lightQ.put('inputType', entryQ.inputType);
            lightQ.put('questionDisplayOrder', entryQ.questionDisplayOrder);
            // acordPath is required for processFormQuestion to write follow-up answers
            // back into policyData on save. Without it, Year/Make/Model/SubModel are
            // silently dropped from policyData and the index-matched merge fills them
            // with previously-saved (potentially drifted) values.
            lightQ.put('acordPath', entryQ.acordPath);
            lightweight.add(lightQ);
        }
        return lightweight;
    }

    /**
     * Restores formEntryMap on a form question from stored _formEntryData.
     * Reads lightweight answer data (questionId + answer + display fields) and rebuilds
     * full RI_RMQuestionWrapper entries by merging with the fresh formQuestions template.
     * Falls back to old full-object deserialization for backward compatibility.
     */
    private static void restoreFormEntryMap(RI_RMQuestionWrapper q, Map<String, Object> formEntryData) {
        if (!formEntryData.containsKey(q.questionId)) {
            return;
        }
        Object stored = formEntryData.get(q.questionId);
        if (!(stored instanceof Map<String, Object>)) {
            return;
        }

        Map<String, Object> entriesMap = (Map<String, Object>) stored;

        // Backward compat: detect old full-object format (has acordPath) and try old deserialization
        if (!isLightweightFormat(entriesMap)) {
            try {
                String serialized = JSON.serialize(stored);
                q.formEntryMap = (Map<String, List<RI_RMQuestionWrapper>>) JSON.deserialize(
                    serialized,
                    Map<String, List<RI_RMQuestionWrapper>>.class
                );
                return;
            } catch (Exception e) {
            }
        }

        // Lightweight format: rebuild entries from stored answers + formQuestions template
        Map<String, List<RI_RMQuestionWrapper>> restoredEntryMap = new Map<String, List<RI_RMQuestionWrapper>>();

        for (String entryName : entriesMap.keySet()) {
            Object entryData = entriesMap.get(entryName);
            if (!(entryData instanceof List<Object>)) {
                continue;
            }

            // Build questionId → stored answer data map
            Map<String, Map<String, Object>> answerMap = new Map<String, Map<String, Object>>();
            for (Object sq : (List<Object>) entryData) {
                if (sq instanceof Map<String, Object>) {
                    Map<String, Object> sqMap = (Map<String, Object>) sq;
                    String qId = (String) sqMap.get('questionId');
                    if (qId != null) {
                        answerMap.put(qId, sqMap);
                    }
                }
            }

            // Clone template questions and merge stored answers
            List<RI_RMQuestionWrapper> entryQuestions = new List<RI_RMQuestionWrapper>();
            if (q.formQuestions != null) {
                for (RI_RMQuestionWrapper tq : q.formQuestions) {
                    RI_RMQuestionWrapper cloned = cloneTemplateQuestion(tq);
                    if (answerMap.containsKey(cloned.questionId)) {
                        cloned.answer = (String) answerMap.get(cloned.questionId).get('answer');
                        answerMap.remove(cloned.questionId);
                    }
                    entryQuestions.add(cloned);
                }
            }

            String parentNodeName = FORM_ACORD_TO_NODE.get(q.acordPath);

            // Add remaining stored questions not in template (follow-ups) as minimal wrappers.
            // acordPath is required so processFormQuestion can write follow-up answers back
            // into policyData on the next save — without it, Year/Make/Model/SubModel are
            // dropped and the index-matched merge fills them from the previously-saved
            // (potentially drifted) values in the same slot.
            for (String remainingId : answerMap.keySet()) {
                Map<String, Object> sqMap = answerMap.get(remainingId);
                RI_RMQuestionWrapper extraQ = new RI_RMQuestionWrapper();
                extraQ.questionId = remainingId;
                extraQ.answer = (String) sqMap.get('answer');
                extraQ.label = (String) sqMap.get('label');
                extraQ.category = (String) sqMap.get('category');
                extraQ.inputType = (String) sqMap.get('inputType');
                Object dispOrder = sqMap.get('questionDisplayOrder');
                if (dispOrder != null) {
                    extraQ.questionDisplayOrder = Integer.valueOf(String.valueOf(dispOrder));
                }
                extraQ.acordPath = (String) sqMap.get('acordPath');
                if (String.isBlank(extraQ.acordPath)) {
                    // Legacy _formEntryData saved before acordPath was persisted.
                    // Infer from the parent form node + label so future saves round-trip.
                    extraQ.acordPath = inferFollowUpAcordPath(parentNodeName, extraQ.label, remainingId);
                }
                entryQuestions.add(extraQ);
            }

            restoredEntryMap.put(entryName, entryQuestions);
        }

        q.formEntryMap = restoredEntryMap;
    }

    private static final Map<String, String> LABEL_TO_VEHICLE_FIELD = new Map<String, String>{
        'Year' => 'modelYear',
        'Make' => 'make',
        'Model' => 'model',
        'Sub-Model' => 'subModel',
        'Sub Model' => 'subModel',
        'SubModel' => 'subModel'
    };

    private static final Map<String, String> LABEL_TO_DRIVER_FIELD = new Map<String, String>{
        'First Name' => 'givenName',
        'Last Name' => 'surname'
    };

    /**
     * Best-effort acordPath inference for legacy _formEntryData entries saved before
     * acordPath was persisted. Maps well-known follow-up labels to their top-level
     * field on the parent node; everything else falls back to the questionAnswers
     * sub-map keyed by questionId.
     */
    private static String inferFollowUpAcordPath(String nodeName, String label, String questionId) {
        if (String.isBlank(nodeName) || String.isBlank(questionId)) {
            return null;
        }
        if (nodeName == 'vehicles' && String.isNotBlank(label) && LABEL_TO_VEHICLE_FIELD.containsKey(label)) {
            return nodeName + '[0].' + LABEL_TO_VEHICLE_FIELD.get(label);
        }
        if (nodeName == 'drivers' && String.isNotBlank(label) && LABEL_TO_DRIVER_FIELD.containsKey(label)) {
            return nodeName + '[0].' + LABEL_TO_DRIVER_FIELD.get(label);
        }
        return nodeName + '[0].questionAnswers.' + questionId + '.answer';
    }

    /**
     * Detects whether stored _formEntryData uses the lightweight format vs the old
     * full-object format (a full RI_RMQuestionWrapper serialized). Lightweight now
     * carries acordPath, so it's no longer a useful discriminator — `hasFollowUp`
     * is only emitted by the wrapper's auto-serialization, never by toLightweightQuestions.
     */
    private static Boolean isLightweightFormat(Map<String, Object> entriesMap) {
        for (String key : entriesMap.keySet()) {
            Object val = entriesMap.get(key);
            if (val instanceof List<Object>) {
                List<Object> questions = (List<Object>) val;
                if (!questions.isEmpty() && questions[0] instanceof Map<String, Object>) {
                    Map<String, Object> firstQ = (Map<String, Object>) questions[0];
                    return firstQ.containsKey('questionId') && !firstQ.containsKey('hasFollowUp');
                }
            }
            break;
        }
        return true;
    }

    /**
     * Deep-clones a template question via JSON roundtrip and clears its answer.
     */
    private static RI_RMQuestionWrapper cloneTemplateQuestion(RI_RMQuestionWrapper template) {
        RI_RMQuestionWrapper cloned = (RI_RMQuestionWrapper) JSON.deserialize(
            JSON.serialize(template),
            RI_RMQuestionWrapper.class
        );
        cloned.answer = null;
        return cloned;
    }

    /**
     * Reconstructs formEntryMap from policyData arrays (vehicles/drivers) when _formEntryData is missing.
     * This handles existing records that were saved before _formEntryData was introduced or where
     * submitQuote rebuilt the payload and wiped _formEntryData.
     */
    private static final Map<String, String> FORM_ACORD_TO_NODE = new Map<String, String>{
        'addVehicle' => 'vehicles',
        'addDriver' => 'drivers',
        'addAccidentViolation' => 'accidentViolations'
    };

    private static void reconstructFormEntryMapFromPolicyData(RI_RMQuestionWrapper q, Map<String, Object> policyData) {
        String nodeName = FORM_ACORD_TO_NODE.get(q.acordPath);
        if (String.isBlank(nodeName) || !policyData.containsKey(nodeName)) {
            return;
        }

        Object nodeData = policyData.get(nodeName);
        if (!(nodeData instanceof List<Object>)) {
            return;
        }

        List<Object> entries = (List<Object>) nodeData;
        if (entries.isEmpty()) {
            return;
        }

        Map<String, List<RI_RMQuestionWrapper>> rebuiltEntryMap = new Map<String, List<RI_RMQuestionWrapper>>();
        Integer counter = 1;

        for (Object entryObj : entries) {
            if (!(entryObj instanceof Map<String, Object>)) {
                continue;
            }
            Map<String, Object> entryData = (Map<String, Object>) entryObj;
            List<RI_RMQuestionWrapper> entryQuestions = new List<RI_RMQuestionWrapper>();

            // Clone template questions and set answers from policyData
            if (q.formQuestions != null) {
                for (RI_RMQuestionWrapper tq : q.formQuestions) {
                    RI_RMQuestionWrapper cloned = cloneTemplateQuestion(tq);
                    if (String.isNotBlank(cloned.acordPath)) {
                        // Extract field path: "vehicles[0].modelYear" → "modelYear"
                        List<String> pathParts = cloned.acordPath.split('\\.');
                        if (pathParts.size() > 1) {
                            pathParts.remove(0);
                            String fieldPath = String.join(pathParts, '.');
                            Object value = getNestedValue(entryData, fieldPath);
                            if (value != null) {
                                cloned.answer = reverseConvertAnswer(value, cloned.inputType);
                            }
                        }
                    }
                    entryQuestions.add(cloned);
                }
            }

            if (!entryQuestions.isEmpty()) {
                rebuiltEntryMap.put('Entry ' + counter, entryQuestions);
            }
            counter++;
        }

        if (!rebuiltEntryMap.isEmpty()) {
            q.formEntryMap = rebuiltEntryMap;
        }
    }

    /**
     * Converts a policyData value back to a display-friendly string.
     * Reverses the type conversions done by RI_RMPayloadBuilderHelper.convertAnswerForType.
     */
    private static String reverseConvertAnswer(Object value, String inputType) {
        if (value == null) {
            return null;
        }
        // Date: epoch → yyyy-MM-dd
        if (inputType != null && inputType.equalsIgnoreCase('date')) {
            if (value instanceof Long) {
                return DateTime.newInstance((Long) value).format('yyyy-MM-dd');
            } else if (value instanceof Decimal) {
                return DateTime.newInstance(((Decimal) value).longValue()).format('yyyy-MM-dd');
            }
        }
        return String.valueOf(value);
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
}
