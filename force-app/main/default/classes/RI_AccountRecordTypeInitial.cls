/**
 * @description Utility class for managing Account Record Type Initials.
 * This class handles the creation and updating of Record_Type_Initial__c field
 * on Account records based on their Record Type names.
 * 
 * @author            : Binod Mishra
 * @group             : Account Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_AccountRecordTypeInitial {
    
    /** @description List of Account records to process */
    private List<Account> accounts;

    /**
     * @description Constructor for RI_AccountRecordTypeInitial
     * @param accounts List of Account records to process
     */
    public RI_AccountRecordTypeInitial(List<Account> accounts){
        this.accounts = accounts;
    }
    
    /**
     * @description Creates or updates the Record_Type_Initial__c field on Account records
     * based on the first word of their Record Type names.
     * 
     * @param accounts List of Account records to update
     * @example
     * Account acc = new Account(RecordTypeId = '012000000000000');
     * RI_AccountRecordTypeInitial initializer = new RI_AccountRecordTypeInitial(new List<Account>{acc});
     * initializer.createAccountRecordTypeInitial(new List<Account>{acc});
     */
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