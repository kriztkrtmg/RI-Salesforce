/**
 * Thin controller for Rating Master LWC.
 * All business logic is in RI_RatingMasterService / RI_RatingMasterQuestionService.
 * Question-related methods return RI_RMQuestionWrapper (cloned infra).
 */
public with sharing class RI_RatingMasterController {
    @AuraEnabled(cacheable=true)
    public static List<RI_RatingMasterDTO.PolicyWrapper> getPolicyDetails(List<String> policyIds) {
        try {
            return RI_RatingMasterService.getPolicies(policyIds);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.QuotingSessionState getQuotingSession(String policyId) {
        try {
            return RI_RatingMasterService.getQuotingSession(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.CarrierDataWrapper getCarrierData(String policyId) {
        try {
            return RI_RatingMasterService.getCarrierDataForPolicy(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.StartQuotingResult startQuoting(
        String policyId,
        List<String> carrierCodes,
        Boolean isFullQuote,
        Map<String, String> addressData
    ) {
        try {
            return RI_RatingMasterService.startQuoting(policyId, carrierCodes, isFullQuote, addressData);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Fetches questions for a specific category header from Phoenix API.
     * Returns RI_RMQuestionWrapper with full field set (typeahead, journey, form, validation).
     */
    @AuraEnabled
    public static List<RI_RMQuestionWrapper> getQuestionsForCategory(String quoteRequestId, String category) {
        try {
            return RI_RatingMasterQuestionService.getQuestionsForCategory(quoteRequestId, category);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Saves answered questions to the Quote_Request__c JSON payload.
     * Separated from question fetch to avoid DML + callout in same transaction.
     */
    @AuraEnabled
    public static void saveAnswers(String quoteRequestId, String answeredQuestionsJson, String currentHeaderApiName) {
        try {
            List<RI_RMQuestionWrapper> answeredQuestions = (List<RI_RMQuestionWrapper>) JSON.deserialize(
                answeredQuestionsJson,
                List<RI_RMQuestionWrapper>.class
            );
            RI_RatingMasterQuestionService.saveAnswers(quoteRequestId, answeredQuestions, currentHeaderApiName);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void updateQuoteRequestCarriers(
        String quoteRequestId,
        List<String> carrierCodes,
        Boolean isFullQuote
    ) {
        try {
            RI_RatingMasterService.updateQuoteRequestCarriers(quoteRequestId, carrierCodes, isFullQuote);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Fetches follow-up questions. Receives the triggering question(s) as JSON.
     * Uses RI_RMPayloadGenerator internally to deep-merge with stored payload — THIS IS THE FIX.
     */
    @AuraEnabled
    public static List<RI_RMQuestionWrapper> getFollowUpQuestions(
        String quoteRequestId,
        String category,
        String triggeringQuestionsJson
    ) {
        try {
            List<RI_RMQuestionWrapper> triggeringQuestions = (List<RI_RMQuestionWrapper>) JSON.deserialize(
                triggeringQuestionsJson,
                List<RI_RMQuestionWrapper>.class
            );
            return RI_RatingMasterQuestionService.getFollowUpQuestions(quoteRequestId, category, triggeringQuestions);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.PolicyConfirmationData getPolicyConfirmationData(String policyId) {
        try {
            return RI_RatingMasterService.getPolicyConfirmationData(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveEffectiveDate(String policyId, Date effectiveDate) {
        try {
            VRNA__Policy__c p = new VRNA__Policy__c(Id = policyId, VRNA__Effective_Date__c = effectiveDate);
            update p;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── New Methods for Typeahead, Journey, Address ──

    /**
     * Gets choices for a dependent/journey question based on parent answers.
     */
    @AuraEnabled
    public static List<RI_RMChoiceWrapper> getChoicesForDependentQuestion(
        Id quoteRequestId,
        String questionToGetChoicesFor,
        List<RI_RMQuestionWrapper> answeredQuestions
    ) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
            return RI_RMChoiceCalloutService.getChoicesForQuestion(qr, questionToGetChoicesFor, answeredQuestions);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets typeahead choices based on user-typed text.
     */
    @AuraEnabled
    public static List<RI_RMChoiceWrapper> getChoicesForTypeahead(
        Id quoteRequestId,
        String questionId,
        String valueTyped,
        Boolean useCode
    ) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
            if (useCode) {
                return RI_RMChoiceCalloutService.getChoiceForTypeaheadCode(qr, questionId, valueTyped);
            }
            return RI_RMChoiceCalloutService.getChoicesForTypeahead(qr, questionId, valueTyped);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets address details from Google Places API.
     */
    @AuraEnabled
    public static Map<String, String> getPlaceDetails(String placeId) {
        try {
            RI_GoogleApiResponseClasses.GoogleDetailsResponse placeDetails = RI_GoogleApis.getDetailsForPlace(placeId);
            return RI_AddressHelpers.buildGoogleAddressPayload(placeDetails);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
