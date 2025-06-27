/**
 * @description This class is used to generate the payload for the quote submission.
 * @author Tridev Rai
 * @date 2025-06-24
 * @lastModifiedBy Tridev Rai
 * @lastModifiedDate 2025-06-24
 */
public class RI_QuoteSubmissionPayloadGenerator {
    final static String POLICY_DATA_KEY = 'policyData';
    final static String ADDRESS_KEY = 'address';
    final static String CARRIER_KEY = 'carriers';
    final static String STATUS_TRANSACTION_KEY = 'statusOfTransaction';
    final static String MAILING_ADDRESS_TYPE_CODE = 'MAILING_ADDRESS';
    final static Map<String, String> QUESTION_PATH_TO_NODE_NAME = new Map<String, String>{
        'addDriver' => 'drivers',
        'addVehicle' => 'vehicles',
        'addAccidentViolation' => 'accidentViolations'
    };
    final static List<String> NODE_NAMES_FOR_IDS = new List<String>{ 'vehicles', 'drivers' };

    List<RI_QuestionWrapper> questions;
    Quote_Request__c quoteRequest;
    Boolean useExistingPolicyData = false;
    Boolean finalBuildForQuoteSubmission = false;
    /**
     * @description Sets the list of questions to be processed into the payload.
     * @param questionData A list of RI_QuestionWrapper objects.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setQuestions(List<RI_QuestionWrapper> questionData) {
        if (questionData != null) {
            this.questions = questionData;
        } else {
            this.questions = new List<RI_QuestionWrapper>();
        }
        return this;
    }

    /**
     * @description Sets the quote request record to be used.
     * @param request The Quote_Request__c record.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setQuoteRequest(Quote_Request__c request) {
        this.quoteRequest = request;
        return this;
    }

    /**
     * @description Sets a flag to determine whether to use existing policy data from the payload.
     * @param value Boolean flag.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setUseExistingPolicyData(Boolean value) {
        this.useExistingPolicyData = value;
        return this;
    }

    /**
     * @description Sets a flag to indicate if this is the final build for submission, which adds transaction status.
     * @param value Boolean flag.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setBuildForQuoteSubmission(Boolean value) {
        this.finalBuildForQuoteSubmission = value;
        return this;
    }

    /**
     * @description Main method to build the final JSON payload string. It deserializes an existing payload if present,
     *              processes questions to update the policy data, and adds carrier and address information.
     * @return A JSON-serialized string representing the final payload.
     */
    public String build() {
        Map<String, Object> objectPayload = new Map<String, Object>();
        Boolean buildDefaultPayload = true;
        //Policy Data
        if (String.isNotBlank(this.quoteRequest.JSON_Payload__c)) {
            //If we have an existing payload add on to it.
            objectPayload = (Map<String, Object>) JSON.deserializeUntyped(this.quoteRequest.JSON_Payload__c);
            if (objectPayload.containsKey(POLICY_DATA_KEY)) {
                Map<String, Object> policyData = (Map<String, Object>) objectPayload.get(POLICY_DATA_KEY);
                if (!this.useExistingPolicyData) {
                    //Currently only for follow ups
                    Map<String, Object> quoteSubmissionData = RI_PayloadBuilderHelper.buildQuoteSubmissionFromQuestions(
                        this.questions,
                        null
                    );
                    Map<String, Object> mergedData = RI_PayloadBuilderHelper.deepMerge(policyData, quoteSubmissionData);
                    policyData.clear();
                    /**
                     * In case of Follow up, only the triggering question will be in the payload. @see {quoteFollowupQuestion.js #getFollowupQuestions()}
                     * This is not sufficient to build the final payload to get appropriate question from Phoenix Service.
                     * For example, question SAGE_EZLYNX_HOME_0027 is a follow up question for its controlling question SAGE_EZLYNX_HOME_0104.
                     * Since SAGE_EZLYNX_HOME_0027 is a choice type question which again has conditional choices based on another question SAGEPLHOME0012.
                     * Therefore if we only returned response from buildQuoteSubmissionFromQuestions(null) then we will not have correct choices for SAGE_EZLYNX_HOME_0027.
                     * So we send merged one that has both old and new context.
                     */
                    policyData.putAll(mergedData);
                } else {
                    policyData.putAll(
                        RI_PayloadBuilderHelper.buildQuoteSubmissionFromQuestions(this.questions, policyData)
                    );
                }
                // This is building the final note when the quote is being submitted.
                if (this.finalBuildForQuoteSubmission) {
                    policyData.put(
                        STATUS_TRANSACTION_KEY,
                        RI_CalloutServicesUtil.buildStatusTransactionNode(quoteRequest)
                    );
                }
                buildDefaultPayload = false;
            }
        }
        //Build default Policy Data
        if (buildDefaultPayload) {
            objectPayload.put(
                POLICY_DATA_KEY,
                RI_PayloadBuilderHelper.buildQuoteSubmissionFromQuestions(this.questions, null)
            );
        }
        //Carrier Data
        objectPayload.put(CARRIER_KEY, RI_CalloutServicesUtil.buildCarrierNode(quoteRequest));
        //Address Data
        if (!objectPayload.containsKey(ADDRESS_KEY)) {
            objectPayload.put(ADDRESS_KEY, RI_CalloutServicesUtil.buildAddressNode(quoteRequest));
        }
        return JSON.serialize(objectPayload);
    }
}
