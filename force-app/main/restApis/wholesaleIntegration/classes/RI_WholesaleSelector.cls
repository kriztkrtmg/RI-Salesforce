/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-19-2025
 * @last modified by  : Sankalpa KC
 **/
public with sharing class RI_WholesaleSelector {
    /**
     * @description Gets the account by the insured ID
     * @param insuredId The insured ID
     * @return The account
     */
    public static Account getAccountByInsuredId(String insuredId) {
        List<Account> accounts = [
            SELECT Id, Name, Legacy_AccountId__c, VRNA__Email__c, Phone
            FROM Account
            WHERE Legacy_AccountId__c = :insuredId
            WITH USER_MODE
            LIMIT 1
        ];
        return accounts.isEmpty() ? null : accounts[0];
    }

    /**
     * @description Gets the business NAICS code by the code
     * @param code The code
     * @return The business NAICS code
     */
    public static Business_NAICS_Code__c getBusinessNAICSCodeByCode(String code) {
        List<Business_NAICS_Code__c> naicsCodes = [
            SELECT Id
            FROM Business_NAICS_Code__c
            WHERE NAICS_Code__c = :code
            WITH USER_MODE
            LIMIT 1
        ];
        return naicsCodes.isEmpty() ? null : naicsCodes[0];
    }

    /**
     * @description Gets the underwriters queue ID
     * @return The underwriters queue ID, or null if not found
     */
    public static Id getUnderwritersQueueId() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            WITH USER_MODE
            LIMIT 1
        ];
        return queues.isEmpty() ? null : queues[0].Id;
    }

    /**
     * @description Gets the account by the email
     * @param email The email
     * @return The account
     */
    public static Account getAccountByEmail(String email) {
        Logger.info('RI_WholesaleSelector.getAccountByEmail: Getting account by email=' + email);
        List<Account> accounts = [
            SELECT Id
            FROM Account
            WHERE VRNA__Email__c = :email
            WITH USER_MODE
            LIMIT 1
        ];
        Logger.info(
            'RI_WholesaleSelector.getAccountByEmail: ' +
            (accounts.isEmpty() ? 'No account found' : 'Account found with Id=' + accounts[0].Id)
        );
        return accounts.isEmpty() ? null : accounts[0];
    }
}
