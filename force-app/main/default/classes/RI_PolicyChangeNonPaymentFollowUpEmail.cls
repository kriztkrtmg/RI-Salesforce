@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public without sharing class RI_PolicyChangeNonPaymentFollowUpEmail implements Schedulable {
    public void execute(SchedulableContext sc) {
        List<VRNA__Change_Request_Endorsement__c> recordsToProcess = fetchRecords();
        if (recordsToProcess.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap = getPolicyToLatestPCHMap(recordsToProcess);
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        // Fetch all related data upfront
        NotificationDataCache dataCache = new NotificationDataCache(policyToLatestPCHMap.values());
        processNotifications(policyToLatestPCHMap, dataCache);
    }

    //Cache class to hold all queried data
    private without sharing class NotificationDataCache {
        public Map<Id, Contact> accountToContactMap;
        public Map<String, EmailTemplate> templateNameToTemplateMap;
        public Map<String, OrgWideEmailAddress> displayNameToOrgWideEmailMap;
        public Map<Id, RI_DetermineSenderReceiver.Result> policySenderReceiverMap;

        public NotificationDataCache(List<VRNA__Change_Request_Endorsement__c> records) {
            initializeContactMap(records);
            initializeTemplateMap();
            initializeOrgWideEmailMap();
            initializeSenderReceiverMap(records);
        }

        private void initializeContactMap(List<VRNA__Change_Request_Endorsement__c> records) {
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Change_Request_Endorsement__c record : records) {
                accountIds.add(record.VRNA__Policy__r.VRNA__Account__c);
            }

            accountToContactMap = new Map<Id, Contact>();
            for (Contact contact : [
                SELECT Id, AccountId, Email
                FROM Contact
                WHERE AccountId IN :accountIds AND Email != NULL
            ]) {
                if (!accountToContactMap.containsKey(contact.AccountId)) {
                    accountToContactMap.put(contact.AccountId, contact);
                }
            }
        }

        /**
         * Initializes a map of template developer names to EmailTemplate records.
         * Used to dynamically select the appropriate email template based on policy conditions.
         */
        private void initializeTemplateMap() {
            templateNameToTemplateMap = new Map<String, EmailTemplate>();
            for (EmailTemplate template : [
                SELECT Id, DeveloperName, Name
                FROM EmailTemplate
                WHERE
                    DeveloperName IN (
                        'UW_Cancellation_Notice_Follow_Up',
                        'IR_Cancellation_Notice_Follow_Up',
                        'NonPayment_Cancellation_Notice_Followup',
                        'BlankOther_Cancellation_Notice_Follow_Up',
                        'Non_Payment_Mortgagee_5_Days_Prior',
                        'Non_Payment_Mortgagee_1_Day_Prior'
                    )
                    AND IsActive = TRUE
            ]) {
                templateNameToTemplateMap.put(template.DeveloperName, template);
            }
        }

        private void initializeOrgWideEmailMap() {
            displayNameToOrgWideEmailMap = new Map<String, OrgWideEmailAddress>();
            for (OrgWideEmailAddress owa : [
                SELECT Id, Address, DisplayName
                FROM OrgWideEmailAddress
                WHERE IsVerified = TRUE
            ]) {
                displayNameToOrgWideEmailMap.put(owa.DisplayName, owa);
            }
        }

        private void initializeSenderReceiverMap(List<VRNA__Change_Request_Endorsement__c> records) {
            policySenderReceiverMap = new Map<Id, RI_DetermineSenderReceiver.Result>();
            Set<Id> policyIds = new Set<Id>();
            for (VRNA__Change_Request_Endorsement__c record : records) {
                policyIds.add(record.VRNA__Policy__c);
            }

            RI_DetermineSenderReceiver senderReceiver = new RI_DetermineSenderReceiver();
            for (Id policyId : policyIds) {
                policySenderReceiverMap.put(policyId, senderReceiver.determineSenderReceiver(policyId));
            }
        }
    }

    private class NotificationResult {
        public List<Messaging.SingleEmailMessage> emails;
        public List<TwilioSF.TwilioSendSMS.SmsDetail> smsMessages;
        public List<RI_SMSEventBody> smsEventsBody;

        public NotificationResult() {
            this.emails = new List<Messaging.SingleEmailMessage>();
            this.smsMessages = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
            this.smsEventsBody = new List<RI_SMSEventBody>();
        }
    }

    // Helper methods for the execution flow
    private List<VRNA__Change_Request_Endorsement__c> fetchRecords() {
        Date tomorrow = Date.today().addDays(1);
        Date fiveDaysAfter = Date.today().addDays(5);

        return [
            SELECT
                Id,
                VRNA__Cancellation_Reason__c,
                VRNA__Policy__c,
                Types_of_Email_Sent__c,
                VRNA__Policy__r.VRNA__Account__c,
                VRNA__Policy__r.VRNA__Cancellation_Date__c,
                VRNA__Policy__r.VRNA__Billing_Type__c,
                VRNA__Policy__r.VRNA__Policy_Type__c,
                VRNA__Policy__r.VRNA__Policy_Number__c,
                VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c,
                VRNA__Policy__r.VRNA__Account__r.Phone,
                VRNA__Policy__r.VRNA__Billing_Company__r.Carrier_Short_Name__c,
                VRNA__Policy__r.VRNA__Billing_Company__r.Insured_Short_Payment_Link__c,
                VRNA__Policy__r.Payment_Type__c,
                VRNA__Policy__r.Pay_Mode__c,
                VRNA__Policy__r.Agency_Phones__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE
                VRNA__Cancellation_Reason__c IN (
                    'Non-Payment',
                    'Insured\'s Request',
                    'Underwriting Reasons',
                    'Other',
                    ''
                )
                AND VRNA__Type__c = 'Cancellation'
                AND VRNA__Status__c IN ('Finished', 'Completed by System')
                AND VRNA__Is_Pushed__c = TRUE
                AND VRNA__Policy__r.VRNA__Cancellation_Date__c IN (:tomorrow, :fiveDaysAfter)
                AND VRNA__Policy__r.VRNA__Status__c = 'Pending Cancellation'
                AND VRNA__Policy__r.CCV_Policy__c = FALSE
                AND ((NOT (VRNA__Policy__r.VRNA__Superseded_By__r.RecordType.DeveloperName LIKE 'Written%'
                OR (VRNA__Policy__r.VRNA__Superseded_By__r.RecordType.DeveloperName LIKE 'Remarket%'
                AND VRNA__Policy__r.VRNA__Superseded_By__r.VRNA__Status__c = 'Pending')))
                OR VRNA__Policy__r.VRNA__Superseded_By__c = NULL)
            ORDER BY VRNA__Policy__c, CreatedDate DESC
        ];
    }

    private Map<Id, VRNA__Change_Request_Endorsement__c> getPolicyToLatestPCHMap(
        List<VRNA__Change_Request_Endorsement__c> records
    ) {
        Map<Id, VRNA__Change_Request_Endorsement__c> policyToLatestPCHMap = new Map<Id, VRNA__Change_Request_Endorsement__c>();

        // Iterate through the sorted list, and add the first occurrence of each policy
        for (VRNA__Change_Request_Endorsement__c record : records) {
            if (!policyToLatestPCHMap.containsKey(record.VRNA__Policy__c)) {
                policyToLatestPCHMap.put(record.VRNA__Policy__c, record);
            }
        }

        return policyToLatestPCHMap;
    }

    // Process notifications for each record
    private void processNotifications(
        Map<Id, VRNA__Change_Request_Endorsement__c> recordsMap,
        NotificationDataCache dataCache
    ) {
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsMessagesToSend = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
        List<RI_SMSEventBody> smsEventsBody = new List<RI_SMSEventBody>();

        for (VRNA__Change_Request_Endorsement__c record : recordsMap.values()) {
            Integer daysUntilCancellation = Date.today().daysBetween(record.VRNA__Policy__r.VRNA__Cancellation_Date__c);

            if (shouldSendNotification(record.Types_of_Email_Sent__c, daysUntilCancellation)) {
                RI_DetermineSenderReceiver.Result senderReceiverInfo = dataCache.policySenderReceiverMap.get(
                    record.VRNA__Policy__c
                );

                if (senderReceiverInfo.isReceiverAllowed) {
                    String senderName = senderReceiverInfo.finalSenderUser.Name;
                    NotificationResult notificationResult = sendNotification(
                        record,
                        daysUntilCancellation,
                        senderName,
                        dataCache
                    );
                    emailsToSend.addAll(notificationResult.emails);
                    smsMessagesToSend.addAll(notificationResult.smsMessages);
                    smsEventsBody.addAll(notificationResult.smsEventsBody);
                }
            }
        }

        // Bulk send emails
        if (!emailsToSend.isEmpty()) {
            Messaging.sendEmail(emailsToSend);
        }

        // Bulk send SMS
        if (!smsMessagesToSend.isEmpty()) {
            TwilioSF.TwilioSendSMS.sendSMSToNumber(smsMessagesToSend);
        }
        // Bulk event create
        if (!smsEventsBody.isEmpty()) {
            createSMSEvent(smsEventsBody);
        }
    }

    private Boolean shouldSendNotification(String emailTypesSent, Integer daysUntilCancellation) {
        return (daysUntilCancellation == 5) || (daysUntilCancellation == 1);
    }

    // Send email and SMS notifications
    private NotificationResult sendNotification(
        VRNA__Change_Request_Endorsement__c record,
        Integer daysUntilCancellation,
        String senderName,
        NotificationDataCache dataCache
    ) {
        NotificationResult result = new NotificationResult();
        // Email setup
        EmailTemplate template = getEmailTemplate(record, daysUntilCancellation, dataCache.templateNameToTemplateMap);
        Contact contact = (dataCache.accountToContactMap != null &&
            dataCache.accountToContactMap.containsKey(record.VRNA__Policy__r.VRNA__Account__c))
            ? dataCache.accountToContactMap.get(record.VRNA__Policy__r.VRNA__Account__c)
            : null;
        OrgWideEmailAddress orgEmail = (dataCache.displayNameToOrgWideEmailMap != null &&
            dataCache.displayNameToOrgWideEmailMap.containsKey(senderName))
            ? dataCache.displayNameToOrgWideEmailMap.get(senderName)
            : null;
        // SMS setup
        String smsBody = getSMSBody(record, daysUntilCancellation);
        String phone = record.VRNA__Policy__r.VRNA__Account__r.Phone;

        // Send email
        if (template != null && contact != null && orgEmail != null) {
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTemplateId(template.Id);
            email.setTargetObjectId(contact.Id);
            email.setWhatId(record.VRNA__Policy__c);
            email.setOrgWideEmailAddressId(orgEmail.Id);
            email.setSaveAsActivity(true);
            result.emails.add(email);
        }

        // Send SMS
        if (smsBody != null && phone != null && contact != null) {
            result.smsMessages.add(new TwilioSF.TwilioSendSMS.SmsDetail(phone, smsBody, contact.Id));
            result.smsEventsBody.add(
                new RI_SMSEventBody(
                    smsBody,
                    record.VRNA__Policy__c,
                    template != null ? template.Name + ' - SMS - Phone: ' + phone : 'SMS - Phone: ' + phone
                )
            );
        }
        return result;
    }

    /**
     * Retrieves the appropriate EmailTemplate based on the policy type and how many days
     * are left until cancellation. The template name is constructed dynamically using
     * a naming convention that includes the policy type and timing.
     *
     * @param policyType The type of policy (e.g., "Auto", "Home").
     * @param daysUntilCancellation Days between today and the cancellation date (1 or 5).
     * @param templateMap A map of DeveloperName to EmailTemplate, preloaded for efficiency.
     * @return The matching EmailTemplate, or null if none found.
     */

    private EmailTemplate getEmailTemplate(
        VRNA__Change_Request_Endorsement__c record,
        Integer daysUntilCancellation,
        Map<String, EmailTemplate> templateMap
    ) {
        Map<String, String> reasonToTemplate = new Map<String, String>{
            'Underwriting Reasons' => 'UW_Cancellation_Notice_Follow_Up',
            'Insured\'s Request' => daysUntilCancellation == 1 ? 'IR_Cancellation_Notice_Follow_Up' : null,
            'Non-Payment' => (record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct' &&
                record.VRNA__Policy__r.Payment_Type__c != 'Mortgagee Pay' &&
                record.VRNA__Policy__r.Pay_Mode__c != 'Autopay')
                ? 'NonPayment_Cancellation_Notice_Followup'
                : (record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct' &&
                      record.VRNA__Policy__r.Payment_Type__c == 'Mortgagee Pay' &&
                      record.VRNA__Policy__r.Pay_Mode__c == 'Autopay')
                      ? (daysUntilCancellation == 5
                            ? 'Non_Payment_Mortgagee_5_Days_Prior'
                            : (daysUntilCancellation == 1 ? 'Non_Payment_Mortgagee_1_Day_Prior' : null))
                      : null
        };
        String cancellationReason = record.VRNA__Cancellation_Reason__c;
        String templateName = (cancellationReason == null ||
            cancellationReason == 'Other')
            ? 'BlankOther_Cancellation_Notice_Follow_Up'
            : reasonToTemplate.get(cancellationReason);

        return templateMap.get(templateName);
    }

    /**
     * Generates the SMS message body to be sent to the insured, based on the
     * policy type and days until cancellation. The messages are pre-defined and vary
     * based on how soon the cancellation is scheduled.
     *
     * @param policyType The type of policy (e.g., "Auto", "Home").
     * @param daysUntilCancellation Days remaining until the policy is canceled.
     * @return A formatted string containing the SMS message to be sent.
     */

    private String getSMSBody(VRNA__Change_Request_Endorsement__c record, Integer daysUntilCancellation) {
        Map<String, Map<Integer, String>> smsTemplates = new Map<String, Map<Integer, String>>{
            'Underwriting Reasons' => new Map<Integer, String>{
                1 => 'Hi {0}, your {1} policy may cancel tomorrow. Call {6} asap to ensure coverage. Ignore if reinstated.',
                5 => 'Hi {0}, your {1} insurance may cancel on {5}. Call {6} to discuss options for continuous protection. Ignore if reinstated.'
            },
            'Insured\'s Request' => new Map<Integer, String>{
                1 => 'Hi {0}, your {1} insurance policy will cancel tomorrow. Please call {6} to maintain uninterrupted coverage.'
            },
            'Non-Payment' => (record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct' &&
                record.VRNA__Policy__r.Payment_Type__c != 'Mortgagee Pay' &&
                record.VRNA__Policy__r.Pay_Mode__c != 'Autopay')
                ? new Map<Integer, String>{
                      1 => 'Hi {0}, your {1} insurance, {2}, will cancel tomorrow. Please call {6} to ensure coverage. Ignore if paid.',
                      5 => 'Hi {0}, your {3} {1} insurance will cancel on {5}. Pay online @ {4} or call {6} for continuous protection. Ignore if paid.'
                  }
                : (record.VRNA__Policy__r.VRNA__Billing_Type__c == 'Direct' &&
                      record.VRNA__Policy__r.Payment_Type__c == 'Mortgagee Pay' &&
                      record.VRNA__Policy__r.Pay_Mode__c == 'Autopay')
                      ? new Map<Integer, String>{
                            1 => 'Hi {0}, your {1} insurance may be cancelled tomorrow due to an outstanding payment. Please call 770-723-3933 to ensure coverage. Ignore if paid.',
                            5 => 'Hi {0}, your {1} insurance may cancel on {5}. Please check with your mortgage company or call 770-723-3933 for continuous protection. Ignore if paid.'
                        }
                      : null
        };

        // Default template for 'Other' or null cancellation reason
        Map<Integer, String> defaultTemplate = new Map<Integer, String>{
            1 => 'Hi {0}, your {1} policy may cancel tomorrow. Call {6} asap to ensure coverage. Ignore if reinstated.',
            5 => 'Hi {0}, your {1} insurance may cancel on {5}. Call {6} to discuss options for continuous protection. Ignore if reinstated.'
        };

        // Handle null or 'Other' cancellation reason
        String cancellationReason = record.VRNA__Cancellation_Reason__c;
        Map<Integer, String> daysToMessageMap = (cancellationReason == null ||
            cancellationReason == 'Other')
            ? defaultTemplate
            : smsTemplates.get(cancellationReason);

        // If no matching template, return null
        String template = (daysToMessageMap != null) ? daysToMessageMap.get(daysUntilCancellation) : null;
        if (template == null) {
            return null;
        }

        // Retrieve necessary fields only once
        String clientFirstName = record.VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c; // {0}
        String policyType = record.VRNA__Policy__r.VRNA__Policy_Type__c; // {1}
        String policyNumber = record.VRNA__Policy__r.VRNA__Policy_Number__c; // {2}
        String carrierShortName = record.VRNA__Policy__r.VRNA__Billing_Company__r.Carrier_Short_Name__c; // {3}
        String carrierShortLink = record.VRNA__Policy__r.VRNA__Billing_Company__r.Insured_Short_Payment_Link__c; // {4}
        String formattedCancellationDate = DateTime.newInstance(
                record.VRNA__Policy__r.VRNA__Cancellation_Date__c,
                Time.newInstance(0, 0, 0, 0)
            )
            .format('MMM dd, yyyy'); // {5}
        String agencyPhone = record.VRNA__Policy__r.Agency_Phones__c; // {6}
        String formattedPhone =
            agencyPhone.substring(0, 3) +
            '-' +
            agencyPhone.substring(3, 6) +
            '-' +
            agencyPhone.substring(6);

        // Use String.format to replace placeholders in the template with actual values
        return String.format(
            template,
            new List<String>{
                clientFirstName,
                policyType,
                policyNumber,
                carrierShortName,
                carrierShortLink,
                formattedCancellationDate,
                formattedPhone
            }
        );
    }

    private static void createSMSEvent(List<RI_SMSEventBody> eventsBody) {
        List<Event> events = new List<Event>();
        for (RI_SMSEventBody eventBody : eventsBody) {
            Event event = new Event();
            event.WhatId = eventBody.whatId;
            event.Subject = eventBody.subject;
            event.StartDateTime = System.now();
            event.EndDateTime = System.now();
            event.Description = eventBody.description;
            event.Type = 'SMS';
            events.add(event);
        }
        if (!events.isEmpty()) {
            Database.insert(events);
        }
    }
}
