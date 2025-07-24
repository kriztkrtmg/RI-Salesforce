/**
 * @description Collection of all the reusable constants within the org
 **/
public with sharing class RI_Constants {
    /**
     * Account Record types
     */
    public static final Id INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT_RT_ID = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Individual_Account_Suspect_Prospect')
        .getRecordTypeId();

    public static final Id BUSINESS_ACCOUNT_SUSPECT_PROSPECT_RT_ID = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Business_Account_Suspect_Prospect')
        .getRecordTypeId();

    /**
     * Policy Record Types
     */
    public static final Id POLICY_PERSONAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();

    public static final Id POLICY_COMMERCIAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_P_C')
        .getRecordTypeId();

    public static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();
}
