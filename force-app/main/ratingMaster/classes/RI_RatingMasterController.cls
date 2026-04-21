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

    /**
     * Returns the set of policy IDs (from the given list) that have in-progress Quote Request data.
     * Used by the LWC to auto-select the last policy with progress on load/resume.
     */
    @AuraEnabled
    public static List<String> getPoliciesWithQuoteRequests(List<String> policyIds) {
        try {
            return new List<String>(RI_RatingMasterSelector.queryPoliciesWithQuoteRequests(policyIds));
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
    public static List<RI_RatingMasterDTO.QuestionHeaderWrapper> updateQuoteRequestCarriers(
        String quoteRequestId,
        List<String> carrierCodes,
        Boolean isFullQuote
    ) {
        try {
            return RI_RatingMasterService.updateQuoteRequestCarriers(quoteRequestId, carrierCodes, isFullQuote);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Fetches follow-up questions. Receives the triggering question(s) as JSON.
     * Uses RI_RMPayloadGenerator internally to deep-merge with stored payload.
     * @param selectedAssetId Optional Vehicle__c / Driver__c ID when the user picked
     *        a chip on the parent form entry. Lets follow-ups inherit the same asset's
     *        data (e.g. Vehicle VIN → VIN-specific follow-ups).
     */
    @AuraEnabled
    public static List<RI_RMQuestionWrapper> getFollowUpQuestions(
        String quoteRequestId,
        String category,
        String triggeringQuestionsJson,
        String selectedAssetId
    ) {
        try {
            List<RI_RMQuestionWrapper> triggeringQuestions = (List<RI_RMQuestionWrapper>) JSON.deserialize(
                triggeringQuestionsJson,
                List<RI_RMQuestionWrapper>.class
            );
            return RI_RatingMasterQuestionService.getFollowUpQuestions(
                quoteRequestId,
                category,
                triggeringQuestions,
                selectedAssetId
            );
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

    @AuraEnabled
    public static List<RI_RatingMasterDTO.MultiPolicyConfirmation> getMultiPolicyConfirmationData(
        List<String> policyIds
    ) {
        try {
            return RI_RatingMasterService.getMultiPolicyConfirmationData(policyIds);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveEffectiveDates(Map<String, String> effectiveDateByPolicyId) {
        try {
            RI_RatingMasterService.saveEffectiveDates(effectiveDateByPolicyId);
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

    // ── Prism Quote Submission + Results ──

    /**
     * Builds final payload and submits quote to Prism.
     * Returns the transaction ID for polling.
     */
    @AuraEnabled
    public static String submitQuote(String quoteRequestId) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);

            // Preserve _formEntryData from existing payload before rebuild
            Map<String, Object> oldPayload = String.isNotBlank(qr.JSON_Payload__c)
                ? (Map<String, Object>) JSON.deserializeUntyped(qr.JSON_Payload__c)
                : new Map<String, Object>();

            // Build final submission payload with statusOfTransaction node
            String submissionPayload = new RI_RMPayloadGenerator()
                .setQuestions(new List<RI_RMQuestionWrapper>())
                .setQuoteRequest(qr)
                .setUseExistingPolicyData(true)
                .setBuildForQuoteSubmission(true)
                .build();

            // Carry over _formEntryData so form entries survive submission
            if (oldPayload.containsKey('_formEntryData')) {
                Map<String, Object> newPayload = (Map<String, Object>) JSON.deserializeUntyped(submissionPayload);
                newPayload.put('_formEntryData', oldPayload.get('_formEntryData'));
                submissionPayload = JSON.serialize(newPayload);
            }

            qr.JSON_Payload__c = submissionPayload;

            // Submit to Prism
            String transactionId = RI_RMPrismService.submitQuote(qr);

            // Persist via @Future (avoids "uncommitted work pending" callout error)
            RI_RMQuoteResultHelper.updateQuoteRequestAfterSubmit(qr.Id, submissionPayload, transactionId);

            // Check effective date
            RI_PolicyHelper.checkIfEffectiveDateIsPastThenUpdateToNow(qr.Policy__c);

            return transactionId;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Polls Prism for quote status per carrier (lightweight check).
     */
    @AuraEnabled
    public static List<RI_RMPrismService.QuoteStatusResponse> checkQuoteStatus(String quoteRequestId) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
            // Transaction ID may not be persisted yet (@Future), return empty to retry
            if (String.isBlank(qr.Transaction_Id__c)) {
                return new List<RI_RMPrismService.QuoteStatusResponse>();
            }
            return RI_RMPrismService.getQuoteStatusResults(qr);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets full quote results from Prism.
     * makeCallout=true: fresh call to Prism. false: read from stored Rating_Response__c.
     */
    @AuraEnabled
    public static List<RI_RMPrismService.QuoteResultFlattenedResponse> getQuoteResults(
        String quoteRequestId,
        Boolean makeCallout
    ) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);

            if (!makeCallout && String.isNotBlank(qr.Rating_Response__c)) {
                return (List<RI_RMPrismService.QuoteResultFlattenedResponse>) JSON.deserialize(
                    qr.Rating_Response__c,
                    List<RI_RMPrismService.QuoteResultFlattenedResponse>.class
                );
            }

            List<RI_RMPrismService.QuoteResultFlattenedResponse> results = RI_RMPrismService.getQuoteResult(qr);

            // Persist results via @Future
            RI_RMQuoteResultHelper.updateQuoteRequestWithResults(qr.Id, JSON.serialize(results));

            return results;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Creates Proposed_Carrier__c records for selected carriers.
     */
    @AuraEnabled
    public static void saveQuotes(String quoteRequestId, List<String> selectedCarrierCodes) {
        try {
            RI_RMQuoteResultHelper.createProposedCarriers(quoteRequestId, selectedCarrierCodes);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── Proposed Carriers (Quotes View) ──

    /**
     * Returns Proposed_Carrier__c records for a policy (manual + saved quotes).
     */
    @AuraEnabled
    public static List<Proposed_Carrier__c> getProposedCarriersForPolicy(String policyId) {
        try {
            return RI_RatingMasterSelector.queryProposedCarriersForPolicy(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── Asset Integration ──

    /**
     * Lists all vehicle or driver assets for the account tied to this quote request.
     */
    @AuraEnabled
    public static List<sObject> getAllAssetsByType(Id quoteRequestId, String assetType) {
        try {
            return RI_RMAssetService.getAllAssetsByType(quoteRequestId, assetType);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Prepopulates form questions with data from a specific Vehicle or Driver asset.
     */
    @AuraEnabled
    public static RI_RMAssetService.PopulatedQuestionWrapper populateQuestionsWithAsset(
        Id quoteRequestId,
        String assetId,
        List<RI_RMQuestionWrapper> questions
    ) {
        try {
            return RI_RMAssetService.populateQuestionsWithAsset(quoteRequestId, assetId, questions);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets policy ID and Fenris lookup status for asset lookup.
     */
    @AuraEnabled
    public static Map<String, String> getPolicyData(Id quoteRequestId) {
        try {
            return RI_RMAssetService.getPolicyData(quoteRequestId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Validates all headers have required questions answered. Returns list of incomplete header API names.
     */
    @AuraEnabled
    public static List<String> validateAllHeaders(String quoteRequestId, String headerApiNamesJson) {
        try {
            List<String> headerApiNames = (List<String>) JSON.deserialize(headerApiNamesJson, List<String>.class);
            return RI_RatingMasterQuestionService.validateAllHeaders(quoteRequestId, headerApiNames);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Runs Fenris lookup to discover vehicles/drivers for the policy's account.
     */
    @AuraEnabled
    public static Boolean lookupAssetDetails(String policyId) {
        try {
            return RI_Lookup_Service.lookupDetails(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}