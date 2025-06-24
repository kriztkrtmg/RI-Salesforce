@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_UserSelector {
    @TestVisible
    static List<User> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'VRNA__Agency__c',
        'VRNA__Branch__c',
        //'Agency_Id__c',
        //'Avatar__c',
        'Email',
        'FirstName',
        'IsActive',
        'LastName',
        'MediumPhotoUrl',
        'MobilePhone',
        'Name',
        'Phone',
        //'Sub_Producer_Code__c',
        'Username',
        'VRNA__Producer__c',
        'VRNA__Account_Manager__c',
        'CSR__c'
    };
    public static void setFieldList(List<String> newFieldList) {
        fieldList = newFieldList;
    }

    public static List<User> getUserById(Id userId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM User';
        query += ' WHERE Id = \'' + userId + '\'';
        return queryData(query);
    }

    public static List<User> getUserByEmailAddress(String emailAddress) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM User';
        query += ' WHERE IsActive = TRUE AND Email = \'' + emailAddress + '\' LIMIT 1';
        return queryData(query);
    }

    public static List<User> getUserByMobilePhone(String formattedSMS) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM User';
        query += ' WHERE IsActive = TRUE AND MobilePhone = \'' + formattedSMS + '\' LIMIT 1';
        return queryData(query);
    }

    public static List<User> getUserByUsername(String username) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM User';
        query += ' WHERE IsActive = TRUE AND Username = \'' + username + '\' LIMIT 1';
        return queryData(query);
    }

    public static List<User> getUsersByIds(List<Id> userIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM User';
        query += ' WHERE Id IN (\'' + String.join(userIds, '\',\'') + '\')';
        return queryData(query);
    }

    public static List<User> getUsersByAgencies(List<Id> agencyIds) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM User';
        query += '  WHERE Agency_Id__c IN (\'' + String.join(agencyIds, '\',\'') + '\')';
        return queryData(query);
    }

    static List<User> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData;
        }
        return Database.query(query);
    }
}
