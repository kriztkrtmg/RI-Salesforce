/**
 * Cloned from RI_QuoteSubmissionPayloadGenerator for ratingMaster independence.
 * Builder pattern: reads JSON_Payload__c, deep-merges new answers, adds carriers + address.
 * THIS IS THE CORE FIX — follow-ups use this to build the correct merged payload.
 */
public class RI_RMPayloadGenerator {
    final static String POLICY_DATA_KEY = 'policyData';
    final static String ADDRESS_KEY = 'address';
    final static String CARRIER_KEY = 'carriers';
    final static String STATUS_TRANSACTION_KEY = 'statusOfTransaction';

    List<RI_RMQuestionWrapper> questions;
    Quote_Request__c quoteRequest;
    Boolean useExistingPolicyData = false;
    Boolean finalBuildForQuoteSubmission = false;

    public RI_RMPayloadGenerator setQuestions(List<RI_RMQuestionWrapper> questionData) {
        if (questionData != null) {
            this.questions = questionData;
        } else {
            this.questions = new List<RI_RMQuestionWrapper>();
        }
        return this;
    }

    public RI_RMPayloadGenerator setQuoteRequest(Quote_Request__c request) {
        this.quoteRequest = request;
        return this;
    }

    public RI_RMPayloadGenerator setUseExistingPolicyData(Boolean value) {
        this.useExistingPolicyData = value;
        return this;
    }

    public RI_RMPayloadGenerator setBuildForQuoteSubmission(Boolean value) {
        this.finalBuildForQuoteSubmission = value;
        return this;
    }

    /**
     * Main build method. Reads existing payload, processes questions, merges, adds carriers + address.
     * For follow-ups: deep-merges triggering question's policyData with stored policyData.
     */
    public String build() {
        Map<String, Object> objectPayload = new Map<String, Object>();
        Boolean buildDefaultPayload = true;

        // Policy Data
        if (String.isNotBlank(this.quoteRequest.JSON_Payload__c)) {
            objectPayload = (Map<String, Object>) JSON.deserializeUntyped(this.quoteRequest.JSON_Payload__c);
            if (objectPayload.containsKey(POLICY_DATA_KEY)) {
                Map<String, Object> policyData = (Map<String, Object>) objectPayload.get(POLICY_DATA_KEY);
                if (!this.useExistingPolicyData) {
                    // For follow-ups: build policyData from triggering question, then deep-merge with existing
                    Map<String, Object> quoteSubmissionData = RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
                        this.questions,
                        null
                    );
                    Map<String, Object> mergedData = RI_RMPayloadBuilderHelper.deepMerge(
                        policyData,
                        quoteSubmissionData
                    );
                    policyData.clear();
                    policyData.putAll(mergedData);
                } else {
                    policyData.putAll(
                        RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(this.questions, policyData)
                    );
                }
                if (this.finalBuildForQuoteSubmission) {
                    policyData.put(
                        STATUS_TRANSACTION_KEY,
                        RI_RMCalloutServicesUtil.buildStatusTransactionNode(quoteRequest)
                    );
                }
                buildDefaultPayload = false;
            }
        }

        // Build default Policy Data if no existing payload
        if (buildDefaultPayload) {
            objectPayload.put(
                POLICY_DATA_KEY,
                RI_RMPayloadBuilderHelper.buildQuoteSubmissionFromQuestions(this.questions, null)
            );
        }

        // Strip internal metadata keys before sending to external APIs
        objectPayload.remove('_formEntryData');

        // Repair any known multi-select fields that older saves may have written
        // as VALUE_STRING. deepMerge above preserves stored values that the new
        // question set didn't overwrite, so a stored string could still slip
        // through to Phoenix here.
        RI_RMPayloadBuilderHelper.normalizeKnownMultiSelectPaths(objectPayload);

        // Carrier Data
        objectPayload.put(CARRIER_KEY, RI_RMCalloutServicesUtil.buildCarrierNode(quoteRequest));

        // Address Data
        if (!objectPayload.containsKey(ADDRESS_KEY)) {
            objectPayload.put(ADDRESS_KEY, RI_RMCalloutServicesUtil.buildAddressNode(quoteRequest));
        }

        return JSON.serialize(objectPayload);
    }
}