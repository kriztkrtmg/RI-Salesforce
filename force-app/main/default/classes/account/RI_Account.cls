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
    public RI_Account(List<Account> accountList, Map<Id, Account> oldAccountMap) {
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
    public void populateNormalizedPhoneField(){

        for(Account accountRecord : this.accountList){
            Account oldAccountRecord = (this.oldAccountMap != null) ? this.oldAccountMap.get(accountRecord.Id) : null;

            if((oldAccountRecord == null || oldAccountRecord.Phone != accountRecord.Phone) && accountRecord.Phone != null){
                accountRecord.Normalized_Phone__c = RI_PhoneUtility.stripFormatting(accountRecord.Phone);
            }
        }
    }
    
}