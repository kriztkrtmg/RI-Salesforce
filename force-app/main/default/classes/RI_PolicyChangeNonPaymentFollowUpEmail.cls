public without sharing class RI_PolicyChangeNonPaymentFollowUpEmail implements Schedulable {
    
    public void execute(SchedulableContext sc) {
        Date today = Date.today();
        Date datePlus3 = today.addDays(3);
        Date datePlus1 = today.addDays(1);
        
        List<VRNA__Change_Request_Endorsement__c> recordsToProcess = fetchRecords(datePlus3, datePlus1);
        
        if(recordsToProcess.size() == 0){
            return;
        }
        
        Map<Id, VRNA__Change_Request_Endorsement__c> policyMap = processRecords(recordsToProcess);
        
        sendFollowUpEmails(policyMap, today);
    }
    
    private List<VRNA__Change_Request_Endorsement__c> fetchRecords(Date datePlus3, Date datePlus1) {
        return [
            SELECT Id, VRNA__Policy__c, VRNA__Status__c, VRNA__Is_Pushed__c, VRNA__Type__c, 
                   VRNA__Cancellation_Reason__c, Types_of_Email_Sent__c,
                   CreatedDate, VRNA__Policy__r.VRNA__Cancellation_Date__c,
                   VRNA__Policy__r.VRNA__Billing_Type__c, VRNA__Policy__r.VRNA__Agency_Business_Type__c,
                   VRNA__Policy__r.VRNA__Account_Manager__r.FirstName,
                   VRNA__Policy__r.VRNA__Account_Manager__r.LastName,
                   VRNA__Policy__r.VRNA__Account__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Cancellation_Reason__c = 'Non-Payment'
              AND VRNA__Type__c = 'Cancellation'
              AND VRNA__Status__c IN ('Finished', 'Completed by System')
              AND VRNA__Is_Pushed__c = true 
              AND VRNA__Policy__r.VRNA__Cancellation_Date__c IN (:datePlus3, :datePlus1)
              AND VRNA__Policy__r.VRNA__Billing_Type__c = 'Direct'
              AND VRNA__Policy__r.VRNA__Agency_Business_Type__c != 'Renewal'
            ORDER BY VRNA__Policy__c, CreatedDate DESC
        ];
    }
    
    private Map<Id, VRNA__Change_Request_Endorsement__c> processRecords(List<VRNA__Change_Request_Endorsement__c> records) {
        Map<Id, VRNA__Change_Request_Endorsement__c> policyMap = new Map<Id, VRNA__Change_Request_Endorsement__c>();
        
        for (VRNA__Change_Request_Endorsement__c record : records) {
            Id policyId = record.VRNA__Policy__c;
            if (!policyMap.containsKey(policyId)) {
                policyMap.put(policyId, record);
            }
        }
        
        return policyMap;
    }
    
    private void sendFollowUpEmails(Map<Id, VRNA__Change_Request_Endorsement__c> policyMap, Date today) {
        
        List<VRNA__Change_Request_Endorsement__c> recordsToUpdate = new List<VRNA__Change_Request_Endorsement__c>();

        for (Id policyId : policyMap.keySet()) {

            VRNA__Change_Request_Endorsement__c record = policyMap.get(policyId);
            
            Integer daysUntilCancellation = record.VRNA__Policy__r.VRNA__Cancellation_Date__c.daysBetween(today);
            String accountManagerName = record.VRNA__Policy__r.VRNA__Account_Manager__r.FirstName + ' ' +
                            record.VRNA__Policy__r.VRNA__Account_Manager__r.LastName;
            Boolean followUpEmailAlreadySent = isFollowUpEmailSent(record, daysUntilCancellation);

            Logger.info('daysUntilCancellation ::' + daysUntilCancellation);
            Logger.info('followUpEmailAlreadySent:::'+ followUpEmailAlreadySent + ' policyId:::' + policyId + ' record.Types_of_Email_Sent__c:::'+record.Types_of_Email_Sent__c);
            Logger.saveLog();
            if (!followUpEmailAlreadySent) {
                sendEmail(record, accountManagerName, daysUntilCancellation);
                
                record.Types_of_Email_Sent__c += (daysUntilCancellation == 3) ? ',NP_3_DAY' : ',NP_1_DAY';
                recordsToUpdate.add(record);
            }
        }
        
        // Perform bulk update after processing all records
    	if (!recordsToUpdate.isEmpty()) {
        	update recordsToUpdate;
    	}
        
    }
    
    private Boolean isFollowUpEmailSent(VRNA__Change_Request_Endorsement__c record, Integer daysUntilCancellation) {
        return (record != null && record.Types_of_Email_Sent__c != null && record.Types_of_Email_Sent__c != '') &&
               ((daysUntilCancellation == -3 && record.Types_of_Email_Sent__c.contains('NP_3_DAY')) ||
               (daysUntilCancellation == -1 && record.Types_of_Email_Sent__c.contains('NP_1_DAY')));
    }
    
    private void sendEmail(VRNA__Change_Request_Endorsement__c record, String accountManagerName, Integer daysUntilCancellation) {
        EmailTemplate template = fetchEmailTemplate();
        if (template != null) {
            Contact contact = fetchContact(record);
            OrgWideEmailAddress orgWideEmail = fetchOrgWideEmail(accountManagerName);
            
            if (contact != null && orgWideEmail != null) {
                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setTemplateId(template.Id);
                mail.setTargetObjectId(contact.Id);
                mail.setWhatId(record.VRNA__Policy__c);
                mail.setSenderDisplayName(orgWideEmail.Address);
                mail.setSaveAsActivity(true);
                
                Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
            }
        }
    }
    
    private EmailTemplate fetchEmailTemplate() {
        return [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = 'Non_pay_Pending_Cancellation_Followup_A'
              AND IsActive = true
            LIMIT 1
        ];
    }
    
    private Contact fetchContact(VRNA__Change_Request_Endorsement__c record) {
        return [
            SELECT Id, Email
            FROM Contact
            WHERE AccountId = :record.VRNA__Policy__r.VRNA__Account__c
              AND Email != null
            LIMIT 1
        ];
    }
    
    private OrgWideEmailAddress fetchOrgWideEmail(String accountManagerName) {
        return [
            SELECT Address
            FROM OrgWideEmailAddress
            WHERE DisplayName = :accountManagerName
              AND IsVerified = true
            LIMIT 1
        ];
    }
}