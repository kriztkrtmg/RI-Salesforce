public with sharing class RI_AccountRecordTypeInitial {
    
    private List<Account> accounts;

    public RI_AccountRecordTypeInitial(List<Account> accounts){
        this.accounts = accounts;
    }
    
    public void createAccountRecordTypeInitial(List<Account> accounts){
        Set<Id> recordTypeIds = new Set<Id>();
        for (Account account : accounts) {
            recordTypeIds.add(account.RecordTypeId);
        }
        Map<Id, RecordType> recordTypesMap = new Map<Id, RecordType>([SELECT Id, Name FROM RecordType WHERE Id IN :recordTypeIds]);
        for (Account account : accounts) {
            account.Record_Type_Initial__c = recordTypesMap.get(account.RecordTypeId).Name.split(' ')[0];
        }
    }
}