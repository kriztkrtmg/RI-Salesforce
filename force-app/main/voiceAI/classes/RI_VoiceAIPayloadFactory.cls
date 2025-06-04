/**
 * @class RI_VoiceAIPayloadFactory
 * @description
 * Factory class responsible for constructing `VoiceAIPayload` objects that encapsulate
 * policy, email, and task-related metadata used by the Voice AI system.
 *
 * This class provides a structured mapping of various Salesforce records—such as
 * `EmailMessage`, `VRNA__Policy__c`, and task context (wrapped in `TaskInfoWrapper`)—into
 * a single payload structure consumable by external webhook endpoints.
 *
 * @notes
 * - Contains an inner class `VoiceAIPayload`, which acts as a DTO for the webhook.
 * - Provides a public static method `buildPayload()` for aggregating fields from multiple sources.
 * - Internal helper methods (`mapEmailFields`, `mapPolicyFields`, `mapTaskFields`) ensure separation of concerns.
 *
 * @author Ranjan
 */
@SuppressWarnings(
    'PMD.FieldNamingConventions, PMD.ExcessivePublicCount, PMD.TooManyFields, PMD.VariableNamingConventions'
)
public class RI_VoiceAIPayloadFactory {
    /**
     * @class VoiceAIPayload
     * @description
     * A plain data transfer object (DTO) representing the JSON structure expected by
     * the Voice AI webhook. Fields are derived from Salesforce objects such as
     * `VRNA__Policy__c`, `EmailMessage`, and task metadata.
     */
    public class VoiceAIPayload {
        public String policy_number;
        public String policy_status;
        public String carrier_name;
        public String coverage_type;
        public String payment_link;
        public String payment_method;
        public String pay_mode;
        public String branch_name;
        public String branch_phone_number;
        public String branch_business_hours;
        public String insured_name;
        public String insured_phone_number;
        public String insured_email_id;
        public String cancellation_date;
        public String cancellation_reason;
        public String notice;
        public String task_comments;
        public String email_sent;
        public String email_sent_date;
        public String email_subject;
    }

    /**
     * @method buildPayload
     * @description
     * Factory method that aggregates information from a given `EmailMessage`, `VRNA__Policy__c`,
     * and `TaskInfoWrapper` to create a well-structured `VoiceAIPayload`.
     *
     * @param email The `EmailMessage` object associated with the voice AI interaction.
     * @param policy The `VRNA__Policy__c` record that holds policyholder and policy details.
     * @param taskInfoWrapper A wrapper around task data containing cancellation notice and comments.
     *
     * @return VoiceAIPayload A fully populated payload object suitable for serialization and transmission.
     *
     * @example
     * RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(email, policy, taskInfoWrapper);
     */
    public static VoiceAIPayload buildPayload(
        EmailMessage email,
        VRNA__Policy__c policy,
        RI_VoiceAIWebhookService.TaskInfoWrapper taskInfoWrapper
    ) {
        VoiceAIPayload payload = new VoiceAIPayload();

        if (email != null) {
            payload = mapEmailFields(payload, email);
        }

        if (policy != null) {
            payload = mapPolicyFields(payload, policy);
        }

        if (taskInfoWrapper != null) {
            payload = mapTaskFields(payload, taskInfoWrapper);
        }

        return payload;
    }

    /**
     * @method mapEmailFields
     * @description
     * Internal helper method to extract and populate email-specific metadata into the payload.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param email The `EmailMessage` source of email metadata.
     *
     * @return VoiceAIPayload The same instance with updated email fields.
     */
    private static VoiceAIPayload mapEmailFields(VoiceAIPayload payload, EmailMessage email) {
        payload.email_sent = 'Y';
        payload.email_sent_date = email.MessageDate != null ? String.valueOf(email.MessageDate) : '';
        payload.email_subject = email.Subject != null ? email.Subject : '';
        return payload;
    }

    /**
     * @method mapPolicyFields
     * @description
     * Internal helper method that populates all policy-related fields into the payload
     * by invoking field-specific mapping methods.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param policy The `VRNA__Policy__c` object holding policy data.
     *
     * @return VoiceAIPayload The same instance with updated policy fields.
     */
    private static VoiceAIPayload mapPolicyFields(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload = populatePolicyBasicInfo(payload, policy);
        payload = populateBillingInfo(payload, policy);
        payload = populateBranchInfo(payload, policy);
        payload = populateInsuredInfo(payload, policy);
        payload = populateCancellationInfo(payload, policy);
        return payload;
    }

    /**
     * @method populatePolicyBasicInfo
     * @description
     * Extracts and maps policy number, status, carrier name, and coverage type.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param policy The `VRNA__Policy__c` object holding policy data.
     *
     * @return VoiceAIPayload The same instance with updated policy fields.
     */
    private static VoiceAIPayload populatePolicyBasicInfo(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload.policy_number = (policy.VRNA__Policy_Number__c != null) ? policy.VRNA__Policy_Number__c : '';
        payload.policy_status = (policy.VRNA__Status__c != null) ? policy.VRNA__Status__c : '';
        payload.carrier_name = (policy.VRNA__Issuing_Carrier__r != null &&
            policy.VRNA__Issuing_Carrier__r.Name != null)
            ? policy.VRNA__Issuing_Carrier__r.Name
            : '';
        payload.coverage_type = (policy.VRNA__Policy_Type__c != null) ? policy.VRNA__Policy_Type__c : '';
        return payload;
    }

    /**
     * @method populateBillingInfo
     * @description
     * Maps billing-related fields including payment link, method, and mode.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param policy The `VRNA__Policy__c` object holding policy data.
     *
     * @return VoiceAIPayload The same instance with updated policy fields.
     */
    private static VoiceAIPayload populateBillingInfo(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload.payment_link = (policy.VRNA__Billing_Company__r != null &&
            policy.VRNA__Billing_Company__r.Payment_Link__c != null)
            ? policy.VRNA__Billing_Company__r.Payment_Link__c
            : '';
        payload.payment_method = (policy.Payment_Type__c != null) ? policy.Payment_Type__c : '';
        payload.pay_mode = (policy.Pay_Mode__c != null) ? policy.Pay_Mode__c : '';
        return payload;
    }

    /**
     * @method populateBranchInfo
     * @description
     * Maps branch name, phone, and business hours.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param policy The `VRNA__Policy__c` object holding policy data.
     *
     * @return VoiceAIPayload The same instance with updated policy fields.
     */
    private static VoiceAIPayload populateBranchInfo(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload.branch_name = (policy.VRNA__Branch__c != null) ? policy.VRNA__Branch__c : '';
        payload.branch_phone_number = (policy.Agency_Phones__c != null) ? policy.Agency_Phones__c : '';
        payload.branch_business_hours = (policy.Agency_Timings__c != null) ? policy.Agency_Timings__c : '';
        return payload;
    }

    /**
     * @method populateInsuredInfo
     * @description
     * Extracts and sets insured party's name, phone, and email.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param policy The `VRNA__Policy__c` object holding policy data.
     *
     * @return VoiceAIPayload The same instance with updated policy fields.
     */
    private static VoiceAIPayload populateInsuredInfo(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload.insured_name = (policy.VRNA__Account__r != null &&
            policy.VRNA__Account__r.Name != null)
            ? policy.VRNA__Account__r.Name
            : '';
        payload.insured_phone_number = (policy.VRNA__Account__r != null &&
            policy.VRNA__Account__r.Normalized_Phone_Number__c != null)
            ? '+1' + policy.VRNA__Account__r.Normalized_Phone_Number__c
            : '';
        payload.insured_email_id = (policy.VRNA__Account__r != null &&
            policy.VRNA__Account__r.VRNA__Email__c != null)
            ? policy.VRNA__Account__r.VRNA__Email__c
            : '';
        return payload;
    }

    /**
     * @method populateCancellationInfo
     * @description
     * Extracts and sets cancellation date and reason fields.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param policy The `VRNA__Policy__c` object holding policy data.
     *
     * @return VoiceAIPayload The same instance with updated policy fields.
     */
    private static VoiceAIPayload populateCancellationInfo(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload.cancellation_date = (policy.VRNA__Cancellation_Date__c != null)
            ? String.valueOf(policy.VRNA__Cancellation_Date__c)
            : '';
        payload.cancellation_reason = (policy.VRNA__Cancellation_Reason__c != null)
            ? policy.VRNA__Cancellation_Reason__c
            : '';
        return payload;
    }

    /**
     * @method mapTaskFields
     * @description
     * Internal helper method to populate task-related details such as cancellation notice and agent comments.
     *
     * @param payload The `VoiceAIPayload` instance being built.
     * @param taskInfoWrapper The wrapper holding task-specific fields.
     *
     * @return VoiceAIPayload The same instance with updated task fields.
     */
    private static VoiceAIPayload mapTaskFields(
        VoiceAIPayload payload,
        RI_VoiceAIWebhookService.TaskInfoWrapper taskInfoWrapper
    ) {
        payload.notice = taskInfoWrapper.notice != null ? taskInfoWrapper.notice : '';
        payload.task_comments = taskInfoWrapper.comments != null ? taskInfoWrapper.comments : '';
        return payload;
    }
}
