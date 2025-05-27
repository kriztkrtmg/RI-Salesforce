@SuppressWarnings('PMD.FieldNamingConventions, PMD.ExcessiveParameterList')
public class RI_VoiceAIPayloadFactory {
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

    public static VoiceAIPayload buildPayload(
        EmailMessage email,
        VRNA__Policy__c policy,
        RI_VoiceAIWebhookService.TaskInfoWrapper taskInfoWrapper
    ) {
        VoiceAIPayload payload = new VoiceAIPayload();

        // Map policy fields
        payload.policy_number = policy.VRNA__Policy_Number__c;
        payload.policy_status = policy.VRNA__Status__c;
        payload.carrier_name = policy.VRNA__Issuing_Carrier__r.Name;
        payload.coverage_type = policy.VRNA__Policy_Type__c;
        payload.payment_link = policy.VRNA__Billing_Company__r.Payment_Link__c;
        payload.payment_method = policy.Payment_Type__c;
        payload.pay_mode = policy.Pay_Mode__c;
        payload.branch_name = policy.VRNA__Branch__c;
        payload.branch_phone_number = policy.Agency_Phones__c;
        payload.branch_business_hours = policy.Agency_Timings__c;
        payload.insured_name = policy.VRNA__Account__r.Name;
        payload.insured_phone_number = policy.VRNA__Account__r.Phone;
        payload.insured_email_id = policy.VRNA__Account__r.VRNA__Email__c;
        payload.cancellation_date = String.valueOf(policy.VRNA__Cancellation_Date__c);
        payload.cancellation_reason = policy.VRNA__Cancellation_Reason__c;

        // Map email fields
        payload.email_sent = 'Y';
        payload.email_sent_date = String.valueOf(email.MessageDate);
        payload.email_subject = email.Subject;

        // Map task related fields
        payload.notice = taskInfoWrapper.notice;
        payload.task_comments = taskInfoWrapper.comments;
        return payload;
    }
}
