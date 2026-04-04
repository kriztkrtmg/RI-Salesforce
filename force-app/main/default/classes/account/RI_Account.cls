/**
 * @description
 * A common handler class of all the trigger events
 * happening on an Account recor
 */
public with sharing class RI_Account {

    // Stores list of account records coming from the trigger's new record context
    List<Account> accountList;
    // Stores map of account records coming from trigger's old record context
    Map<Id, Account> oldAccountMap;

    public static Boolean addressVerified = false;

    /**
     * @description
     * A constructor to initialize
     * accountList and oldAccountMap
     * coming from trigger
     * @param accountList has list of account records coming from the trigger's new record context
     * @param oldAccountMap has map of account records coming from the trigger's old record context
     */
    public  RI_Account(List<Account> accountList, Map<Id, Account> oldAccountMap) {
        this.accountList = accountList;
        this.oldAccountMap = oldAccountMap;
    }

    /**
     * @description
     * Method to poulate normalized phone field
     * in the account record coming from the trigger
     * 
     * Test class reference : 
     */
    public RI_Account populateNormalizedPhoneField(){

        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            this.accountList,
            this.oldAccountMap,
            new List<String> { 'Phone' },
            TF_TriggerScopeUtils.FieldChangeMode.ALL_CHANGE
        );

        for(Account accountRecord : scope){
            accountRecord.Normalized_Phone__c = RI_PhoneUtility.stripFormatting(accountRecord.Phone);
        }

        return this;
    }

    /**
     * @description
     * Method to update the record type initial field
     * 
     * Test class reference : 
     */
    public RI_Account updateRecordTypeInitial() {

        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            this.accountList,
            this.oldAccountMap,
            new List<String>{ 'RecordTypeId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        Map<Id, RecordType> accountRecordTypesMap = UTILS_RecordTypeCache.getRecordTypesById(RI.ACCOUNT);

        for (Account accountRecord : scope) {
            RecordType rt = accountRecordTypesMap.get(accountRecord.RecordTypeId);
            String recordTypeName = (rt != null) ? rt.Name : null;
            accountRecord.Record_Type_Initial__c = String.isNotBlank(recordTypeName) ? recordTypeName.split(' ')[0] : null;
        }

        return this;
    }

    
}