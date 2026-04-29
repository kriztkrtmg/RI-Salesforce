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
     *
     * Phoenix question/follow-up builds keep the legacy flat shape: { policyData, carriers, address }.
     * Final Prism submission build (finalBuildForQuoteSubmission=true) emits the prism-next shape:
     *   { auto|home|flood: { policyData }, carriers, address, statusOfTransaction }
     */
    public String build() {
        Map<String, Object> objectPayload = new Map<String, Object>();
        Boolean buildDefaultPayload = true;

        // Policy Data
        if (String.isNotBlank(this.quoteRequest.JSON_Payload__c)) {
            objectPayload = (Map<String, Object>) JSON.deserializeUntyped(this.quoteRequest.JSON_Payload__c);
            // Strip leftover top-level statusOfTransaction from a previous final-submit
            // build before we re-process for question flows, so it never leaks back into
            // Phoenix bodies.
            objectPayload.remove(STATUS_TRANSACTION_KEY);

            // Unwrap any prism-next LOB section so we can operate on a flat policyData.
            String lobSection = lobSectionKey();
            if (objectPayload.containsKey(lobSection) && objectPayload.get(lobSection) instanceof Map<String, Object>) {
                Map<String, Object> lobMap = (Map<String, Object>) objectPayload.get(lobSection);
                if (lobMap.containsKey(POLICY_DATA_KEY)) {
                    objectPayload.put(POLICY_DATA_KEY, lobMap.get(POLICY_DATA_KEY));
                }
                objectPayload.remove(lobSection);
            }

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

        if (this.finalBuildForQuoteSubmission) {
            // prism-next: nest policyData under auto/home/flood and lift statusOfTransaction to root.
            Object policyDataObj = objectPayload.remove(POLICY_DATA_KEY);
            objectPayload.put(
                lobSectionKey(),
                new Map<String, Object>{ POLICY_DATA_KEY => policyDataObj }
            );
            objectPayload.put(
                STATUS_TRANSACTION_KEY,
                RI_RMCalloutServicesUtil.buildStatusTransactionNode(quoteRequest)
            );
        }

        return JSON.serialize(objectPayload);
    }

    private String lobSectionKey() {
        return String.isNotBlank(this.quoteRequest.Line_of_Business_Type__c)
            ? this.quoteRequest.Line_of_Business_Type__c.toLowerCase()
            : '';
    }
}