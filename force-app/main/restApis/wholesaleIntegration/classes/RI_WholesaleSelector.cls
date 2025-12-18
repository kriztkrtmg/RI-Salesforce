/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-18-2025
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
            SELECT Id, Legacy_AccountId__c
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
}
