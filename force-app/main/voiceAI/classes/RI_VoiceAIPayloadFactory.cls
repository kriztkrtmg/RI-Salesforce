/**
 * @class RI_VoiceAIPayloadFactory
 * @description
 * Factory class for constructing `VoiceAIPayload` objects used for sending data to the Voice AI system.
 * This class encapsulates the logic required to extract and transform relevant fields from the Policy,
 * EmailMessage, and associated task context into a well-structured payload object.
 *
 * @notes
 * - The `VoiceAIPayload` inner class defines the structure expected by the external webhook.
 * - The `buildPayload()` method maps fields from EmailMessage, Policy, and task info into the payload.
 * - Suppresses PMD rules for field naming and parameter list size for clarity and purpose-fit design.
 *
 * @author Ranjan
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.ExcessiveParameterList')
public class RI_VoiceAIPayloadFactory {
    /**
     * @class VoiceAIPayload
     * @description
     * A simple data container representing the structure of the payload expected by the Voice AI webhook.
     * Contains policy, contact, branch, and communication metadata.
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
     * Builds a `VoiceAIPayload` object by mapping fields from `EmailMessage`, `VRNA__Policy__c`,
     * and `TaskInfoWrapper` into a format suitable for webhook transmission.
     *
     * @param email The `EmailMessage` record that triggered the webhook call.
     * @param policy The associated `VRNA__Policy__c` record containing insurance and customer info.
     * @param taskInfoWrapper An instance of `TaskInfoWrapper` holding task-related metadata such as notice and comments.
     *
     * @return VoiceAIPayload A fully constructed payload object ready to be serialized and sent to the external system.
     *
     * @example
     * RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(email, policy, taskInfo);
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
     * Maps the email fields to the payload.
     *
     * @param payload The `VoiceAIPayload` object to fill.
     * @param email The `EmailMessage` record to fill the fields from.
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
     * Maps the policy fields to the payload.
     *
     * @param payload The `VoiceAIPayload` object to fill.
     * @param policy The `VRNA__Policy__c` record to fill the fields from.
     */
    @SuppressWarnings('PMD.CognitiveComplexity')
    private static VoiceAIPayload mapPolicyFields(VoiceAIPayload payload, VRNA__Policy__c policy) {
        payload.policy_number = policy.VRNA__Policy_Number__c != null ? policy.VRNA__Policy_Number__c : '';
        payload.policy_status = policy.VRNA__Status__c != null ? policy.VRNA__Status__c : '';
        payload.carrier_name = policy.VRNA__Issuing_Carrier__r.Name != null ? policy.VRNA__Issuing_Carrier__r.Name : '';
        payload.coverage_type = policy.VRNA__Policy_Type__c != null ? policy.VRNA__Policy_Type__c : '';
        payload.payment_link = policy.VRNA__Billing_Company__r.Payment_Link__c != null
            ? policy.VRNA__Billing_Company__r.Payment_Link__c
            : '';
        payload.payment_method = policy.Payment_Type__c != null ? policy.Payment_Type__c : '';
        payload.pay_mode = policy.Pay_Mode__c != null ? policy.Pay_Mode__c : '';
        payload.branch_name = policy.VRNA__Branch__c != null ? policy.VRNA__Branch__c : '';
        payload.branch_phone_number = policy.Agency_Phones__c != null ? policy.Agency_Phones__c : '';
        payload.branch_business_hours = policy.Agency_Timings__c != null ? policy.Agency_Timings__c : '';
        payload.insured_name = policy.VRNA__Account__r.Name != null ? policy.VRNA__Account__r.Name : '';
        payload.insured_phone_number = policy.VRNA__Account__r.Phone != null ? policy.VRNA__Account__r.Phone : '';
        payload.insured_email_id = policy.VRNA__Account__r.VRNA__Email__c != null
            ? policy.VRNA__Account__r.VRNA__Email__c
            : '';
        payload.cancellation_date = policy.VRNA__Cancellation_Date__c != null
            ? String.valueOf(policy.VRNA__Cancellation_Date__c)
            : '';
        payload.cancellation_reason = policy.VRNA__Cancellation_Reason__c != null
            ? policy.VRNA__Cancellation_Reason__c
            : '';
        return payload;
    }

    /**
     * @method mapTaskFields
     * @description
     * Maps the task fields to the payload.
     *
     * @param payload The `VoiceAIPayload` object to fill.
     * @param taskInfoWrapper The `TaskInfoWrapper` record to fill the fields from.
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
