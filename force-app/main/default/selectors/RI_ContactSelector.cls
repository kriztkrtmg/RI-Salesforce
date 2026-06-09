/**
 * @description       : Helper for getting Contacts
 * @author            : Binod
 * @last modified on  : 12-18-2024
**/
@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_ContactSelector {
    @TestVisible
    static List<Contact> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'AccountId',
        'Account.Id',
        'Account.Name',
        'FirstName',
        'LastName',
        'Email',
        'Name',
        'Phone'
        };

    public static List<Contact> getContactsByAccountIds( List<Id> accountIds){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Contact';
        query += ' WHERE AccountId IN (\'' + String.join(accountIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<Contact> getContactsById( Id contactId){
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Contact';
        query += ' WHERE ID = \'' + contactId + '\' LIMIT 1';
        return queryData(query);
    }

    public static Contact getContactWithFields(String[] fields, String contactId) {
        String query = 'SELECT ' + String.join(fields, ',') + ' FROM Contact WHERE Id = \'' + contactId + '\' LIMIT 1';
        return queryData(query).get(0);
    }

    /**
     * Returns the Account's primary Contact (IsPrimaryContact__c = true) with a caller-supplied
     * dynamic field list. Mirrors RI_VehicleSelector.getVehiclesForAccount so ratingMaster can
     * fetch exactly the Quote_Field_Definition__mdt-mapped fields it needs to prefill Parties
     * questions. Returns an empty list when there is no primary Contact (caller no-ops).
     */
    public static List<Contact> getPrimaryContactForAccount(List<String> fields, Id accountId) {
        if (accountId == null || fields == null || fields.isEmpty()) {
            return new List<Contact>();
        }
        Set<String> fieldSet = new Set<String>(fields);
        fieldSet.add('Id');
        // Id is a typed parameter (injection-safe); concatenated to match this selector's
        // existing style and to keep the bind variable out of queryData's scope.
        String query =
            'SELECT ' +
            String.join(new List<String>(fieldSet), ',') +
            ' FROM Contact WHERE AccountId = \'' +
            accountId +
            '\' AND IsPrimaryContact__c = true LIMIT 1';
        return queryData(query);
    }

    static List<Contact> queryData(String query){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(query);
    }
}