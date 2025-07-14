/**
 * @description       : Service class for Account field updates.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-14-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class TF_AccountFieldUpdateService {
    /**
     * @description Updates record type initial logic for Account records
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void updateRecordTypeInitial(Account[] current, Map<Id, Account> historyMap) {
        for (Account account : current) {
            Account oldAccount = historyMap != null ? historyMap.get(account.Id) : null;

            if (oldAccount == null && account.RecordTypeId != null) {
                assignRecordTypeInitial(account);
            } else if (oldAccount != null && account.RecordTypeId != oldAccount.RecordTypeId) {
                assignRecordTypeInitial(account);
            }
        }
    }

    /**
     * @description Assigns the record type initial to the Account record
     * @param account The Account record to assign the record type initial to
     */
    private static void assignRecordTypeInitial(Account account) {
        Map<Id, RecordType> accountRecordTypesMap = UTILS_RecordTypeCache.getRecordTypesById('Account');
        RecordType rt = accountRecordTypesMap.get(account.RecordTypeId);
        String recordTypeName = (rt != null) ? rt.Name : null;
        account.Record_Type_Initial__c = String.isNotBlank(recordTypeName) ? recordTypeName.split(' ')[0] : null;
    }
}
