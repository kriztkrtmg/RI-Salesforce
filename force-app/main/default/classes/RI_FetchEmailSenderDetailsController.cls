@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_FetchEmailSenderDetailsController {
    public Id policyId { get; set; }
    
    public String senderName {
        get {
            if (policyId == null) {
                return System.UserInfo.getName();
            }

            VRNA__Policy__c policyRecord = [
                SELECT VRNA__Primary_Producer__r.Name, 
                       VRNA__Account_Manager__r.Name, 
                       VRNA__House__c
                FROM VRNA__Policy__c 
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policyRecord.VRNA__House__c) {
                // If VRNA__House__c is checked, return the Account Manager's name
                return policyRecord.VRNA__Account_Manager__r.Name;
            }

            Account empAccount = [
                SELECT Is_Self_Service_Producer__c 
                FROM Account 
                WHERE Type = 'Employee' 
                AND VRNA__Producers_User_Record__c = :policyRecord.VRNA__Primary_Producer__c
                LIMIT 1
            ];

            return empAccount.Is_Self_Service_Producer__c 
                ? policyRecord.VRNA__Primary_Producer__r.Name 
                : policyRecord.VRNA__Account_Manager__r.Name;
        }
        private set;
    }

    public String senderEmail {
        get {
            if (policyId == null) {
                return System.UserInfo.getUserEmail();
            }

            VRNA__Policy__c policyRecord = [
                SELECT VRNA__Primary_Producer__r.Email, 
                       VRNA__Account_Manager__r.Email, 
                       VRNA__House__c
                FROM VRNA__Policy__c 
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policyRecord.VRNA__House__c) {
                // If VRNA__House__c is checked, return the Account Manager's email
                return policyRecord.VRNA__Account_Manager__r.Email;
            }

            Account empAccount = [
                SELECT Is_Self_Service_Producer__c 
                FROM Account 
                WHERE Type = 'Employee' 
                AND VRNA__Producers_User_Record__c = :policyRecord.VRNA__Primary_Producer__c
                LIMIT 1
            ];

            return empAccount.Is_Self_Service_Producer__c 
                ? policyRecord.VRNA__Primary_Producer__r.Email 
                : policyRecord.VRNA__Account_Manager__r.Email;
        }
        private set;
    }
    
    public RI_FetchEmailSenderDetailsController() {}
}