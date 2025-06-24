/**
 * @description Utility class for creating test data in test classes
 * @author Sumee
 * @group Test Utilities
 * @last modified on 05-07-2025
 * @last modified by Sankalpa KC
 **/
/**
 * @description Utility class for creating test data in test classes
 * @author Sumee
 * @group Test Utilities
 * @last modified on 05-07-2025
 * @last modified by Sankalpa KC
 **/
/**
 * @description Utility class for creating test data in test classes
 * @author Sumee
 * @group Test Utilities
 * @last modified on 05-07-2025
 * @last modified by Sankalpa KC
 **/
/**
 * @description Utility class for creating test data in test classes
 * @author Sumee
 * @group Test Utilities
 * @last modified on 05-07-2025
 * @last modified by Sankalpa KC
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, VariableNamingConventions')
@IsTest
public class RI_TestUtility {
    @TestVisible
    static Integer counter = 1;
    @TestVisible
    static final String EMAIL_VALUE = 'test@country.com';
    @TestVisible
    static final String PHONE_VALUE = '9999999999';
    @TestVisible
    static final Id INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Individual_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id CARRIER_ACCOUNT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id BUSINESS_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Business_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id ACCOUNT_BILLING_COMPANY = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id EMPLOYEE = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Employee')
        .getRecordTypeId();
    @TestVisible
    static final Id CERTIFICATE_LIABILITY_INSURANCE = Schema.SObjectType.VRNA__Certificates_Evidence__c.getRecordTypeInfosByDeveloperName()
        .get('Certificate')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_COMMERCIAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_P_C')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_BASIC_BENEFITS_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_Basic_Benefits')
        .getRecordTypeId();
    @TestVisible
    public static final Id POLICY_REMARKET = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Remarket_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id TASK_PAYMENT_COLLECTION_PENDING_RT_ID = Schema.SobjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Payment_Collection_Pending')
        .getRecordTypeId();
    /**
     * JSON Payloads
     */
    @TestVisible
    static final String ERROR_JSON = '{"status":400,"message":"Invalid value","subErrors":[{"fieldName":"carriers","message":"must not be null"}]}';
    @TestVisible
    static final String CHOICE_JSON = '"choices":[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
    static final String PROP_JSON = '{"propagationCondition":{"operator":"EQUAL","constantValue":["SUSPENDED","ACCWITHPEDESTRIAN"]}}';
    static final String VALIDATION_JSON = '"operator":"LESS_THAN","constantValue":"100"';
    static final String PRESENTATION_JSON =
        '"priority":1,"row":1,"column":1,"label":"License Status","inputType":"SEARCHABLE_LIST","validate":false,"mandatory":true,"validationCondition":{' +
        VALIDATION_JSON +
        '},"category":"SAGE_DRIVER"';
    @TestVisible
    static final String QUESTION_PAYLOAD =
        '[{"id":"SAGEPL0040", "category":"SAGE_DRIVER", "acordPath":"driver.firstName", "hasFormQuestions":false, "choiceDetail":{' +
        CHOICE_JSON +
        '},"type":"SIMPLE","elementName":"driverLicense","defaultAnswer":{},"propagation":[' +
        PROP_JSON +
        '],"presentation":{' +
        PRESENTATION_JSON +
        '},"links":[]}]';
    @TestVisible
    static final String CARRIER_JSON = '[{"carrierName":"CARRIER_2","carrierCode":"C2","enabled":true,"jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_1","carrierCode":"C1","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_3","carrierCode":"C3","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"C3_RATER"}]},{"carrierName":"CARRIER_4","carrierCode":"C4","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_5","carrierCode":"C5","enabled":false,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]}]';

    /**
     * @description Creates a System Administrator user with required permission sets
     * @return User The created admin user
     */
    @TestVisible
    static User createAdminUser() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
    @TestVisible
    static Integer counter = 1;
    @TestVisible
    static final String EMAIL_VALUE = 'test@country.com';
    @TestVisible
    static final String PHONE_VALUE = '9999999999';
    @TestVisible
    static final Id INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Individual_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id CARRIER_ACCOUNT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id BUSINESS_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Business_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id ACCOUNT_BILLING_COMPANY = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id EMPLOYEE = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Employee')
        .getRecordTypeId();
    @TestVisible
    static final Id CERTIFICATE_LIABILITY_INSURANCE = Schema.SObjectType.VRNA__Certificates_Evidence__c.getRecordTypeInfosByDeveloperName()
        .get('Certificate')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_COMMERCIAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_P_C')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_BASIC_BENEFITS_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_Basic_Benefits')
        .getRecordTypeId();
    @TestVisible
    public static final Id POLICY_REMARKET = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Remarket_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id TASK_PAYMENT_COLLECTION_PENDING_RT_ID = Schema.SobjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Payment_Collection_Pending')
        .getRecordTypeId();
    /**
     * JSON Payloads
     */
    @TestVisible
    static final String ERROR_JSON = '{"status":400,"message":"Invalid value","subErrors":[{"fieldName":"carriers","message":"must not be null"}]}';
    @TestVisible
    static final String CHOICE_JSON = '"choices":[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
    static final String PROP_JSON = '{"propagationCondition":{"operator":"EQUAL","constantValue":["SUSPENDED","ACCWITHPEDESTRIAN"]}}';
    static final String VALIDATION_JSON = '"operator":"LESS_THAN","constantValue":"100"';
    static final String PRESENTATION_JSON =
        '"priority":1,"row":1,"column":1,"label":"License Status","inputType":"SEARCHABLE_LIST","validate":false,"mandatory":true,"validationCondition":{' +
        VALIDATION_JSON +
        '},"category":"SAGE_DRIVER"';
    @TestVisible
    static final String QUESTION_PAYLOAD =
        '[{"id":"SAGEPL0040", "category":"SAGE_DRIVER", "acordPath":"driver.firstName", "hasFormQuestions":false, "choiceDetail":{' +
        CHOICE_JSON +
        '},"type":"SIMPLE","elementName":"driverLicense","defaultAnswer":{},"propagation":[' +
        PROP_JSON +
        '],"presentation":{' +
        PRESENTATION_JSON +
        '},"links":[]}]';
    @TestVisible
    static final String CARRIER_JSON = '[{"carrierName":"CARRIER_2","carrierCode":"C2","enabled":true,"jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_1","carrierCode":"C1","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_3","carrierCode":"C3","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"C3_RATER"}]},{"carrierName":"CARRIER_4","carrierCode":"C4","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_5","carrierCode":"C5","enabled":false,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]}]';

    /**
     * @description Creates a System Administrator user with required permission sets
     * @return User The created admin user
     */
    @TestVisible
    static User createAdminUser() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
    @TestVisible
    static Integer counter = 1;
    @TestVisible
    static final String EMAIL_VALUE = 'test@country.com';
    @TestVisible
    static final String PHONE_VALUE = '9999999999';
    @TestVisible
    static final Id INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Individual_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id CARRIER_ACCOUNT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id BUSINESS_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Business_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id ACCOUNT_BILLING_COMPANY = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id EMPLOYEE = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Employee')
        .getRecordTypeId();
    @TestVisible
    static final Id CERTIFICATE_LIABILITY_INSURANCE = Schema.SObjectType.VRNA__Certificates_Evidence__c.getRecordTypeInfosByDeveloperName()
        .get('Certificate')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_COMMERCIAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_P_C')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_BASIC_BENEFITS_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_Basic_Benefits')
        .getRecordTypeId();
    @TestVisible
    public static final Id POLICY_REMARKET = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Remarket_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id TASK_PAYMENT_COLLECTION_PENDING_RT_ID = Schema.SobjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Payment_Collection_Pending')
        .getRecordTypeId();
    /**
     * JSON Payloads
     */
    @TestVisible
    static final String ERROR_JSON = '{"status":400,"message":"Invalid value","subErrors":[{"fieldName":"carriers","message":"must not be null"}]}';
    @TestVisible
    static final String CHOICE_JSON = '"choices":[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
    static final String PROP_JSON = '{"propagationCondition":{"operator":"EQUAL","constantValue":["SUSPENDED","ACCWITHPEDESTRIAN"]}}';
    static final String VALIDATION_JSON = '"operator":"LESS_THAN","constantValue":"100"';
    static final String PRESENTATION_JSON =
        '"priority":1,"row":1,"column":1,"label":"License Status","inputType":"SEARCHABLE_LIST","validate":false,"mandatory":true,"validationCondition":{' +
        VALIDATION_JSON +
        '},"category":"SAGE_DRIVER"';
    @TestVisible
    static final String QUESTION_PAYLOAD =
        '[{"id":"SAGEPL0040", "category":"SAGE_DRIVER", "acordPath":"driver.firstName", "hasFormQuestions":false, "choiceDetail":{' +
        CHOICE_JSON +
        '},"type":"SIMPLE","elementName":"driverLicense","defaultAnswer":{},"propagation":[' +
        PROP_JSON +
        '],"presentation":{' +
        PRESENTATION_JSON +
        '},"links":[]}]';
    @TestVisible
    static final String CARRIER_JSON = '[{"carrierName":"CARRIER_2","carrierCode":"C2","enabled":true,"jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_1","carrierCode":"C1","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_3","carrierCode":"C3","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"C3_RATER"}]},{"carrierName":"CARRIER_4","carrierCode":"C4","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_5","carrierCode":"C5","enabled":false,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]}]';

    /**
     * @description Creates a System Administrator user with required permission sets
     * @return User The created admin user
     */
    @TestVisible
    static User createAdminUser() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
    @TestVisible
    static Integer counter = 1;
    @TestVisible
    static final String EMAIL_VALUE = 'test@country.com';
    @TestVisible
    static final String PHONE_VALUE = '9999999999';
    @TestVisible
    static final Id INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Individual_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id CARRIER_ACCOUNT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id BUSINESS_ACCOUNT_SUSPECT_PROSPECT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Business_Account_Suspect_Prospect')
        .getRecordTypeId();
    @TestVisible
    static final Id ACCOUNT_BILLING_COMPANY = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();
    @TestVisible
    static final Id EMPLOYEE = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Employee')
        .getRecordTypeId();
    @TestVisible
    static final Id CERTIFICATE_LIABILITY_INSURANCE = Schema.SObjectType.VRNA__Certificates_Evidence__c.getRecordTypeInfosByDeveloperName()
        .get('Certificate')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_COMMERCIAL_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_P_C')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_BASIC_BENEFITS_RT_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_Basic_Benefits')
        .getRecordTypeId();
    @TestVisible
    public static final Id POLICY_REMARKET = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Remarket_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();
    @TestVisible
    static final Id TASK_PAYMENT_COLLECTION_PENDING_RT_ID = Schema.SobjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Payment_Collection_Pending')
        .getRecordTypeId();
    /**
     * JSON Payloads
     */
    @TestVisible
    static final String ERROR_JSON = '{"status":400,"message":"Invalid value","subErrors":[{"fieldName":"carriers","message":"must not be null"}]}';
    @TestVisible
    static final String CHOICE_JSON = '"choices":[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
    static final String PROP_JSON = '{"propagationCondition":{"operator":"EQUAL","constantValue":["SUSPENDED","ACCWITHPEDESTRIAN"]}}';
    static final String VALIDATION_JSON = '"operator":"LESS_THAN","constantValue":"100"';
    static final String PRESENTATION_JSON =
        '"priority":1,"row":1,"column":1,"label":"License Status","inputType":"SEARCHABLE_LIST","validate":false,"mandatory":true,"validationCondition":{' +
        VALIDATION_JSON +
        '},"category":"SAGE_DRIVER"';
    @TestVisible
    static final String QUESTION_PAYLOAD =
        '[{"id":"SAGEPL0040", "category":"SAGE_DRIVER", "acordPath":"driver.firstName", "hasFormQuestions":false, "choiceDetail":{' +
        CHOICE_JSON +
        '},"type":"SIMPLE","elementName":"driverLicense","defaultAnswer":{},"propagation":[' +
        PROP_JSON +
        '],"presentation":{' +
        PRESENTATION_JSON +
        '},"links":[]}]';
    @TestVisible
    static final String CARRIER_JSON = '[{"carrierName":"CARRIER_2","carrierCode":"C2","enabled":true,"jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_1","carrierCode":"C1","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_3","carrierCode":"C3","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"C3_RATER"}]},{"carrierName":"CARRIER_4","carrierCode":"C4","enabled":true,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]},{"carrierName":"CARRIER_5","carrierCode":"C5","enabled":false,"lineOfBusiness":"HOME","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"EZLYNX"}]}]';

    /**
     * @description Creates a System Administrator user with required permission sets
     * @return User The created admin user
     */
    @TestVisible
    static User createAdminUser() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;
        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;
        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;
        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;

        User adminUser = new User(
            Username = 'unitTestUser@renegadeinsurance.com',
            Email = 'unitTestUser@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;
        User adminUser = new User(
            Username = 'unitTestUser@renegadeinsurance.com',
            Email = 'unitTestUser@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;
        User adminUser = new User(
            Username = 'unitTestUser@renegadeinsurance.com',
            Email = 'unitTestUser@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;
        User adminUser = new User(
            Username = 'unitTestUser@renegadeinsurance.com',
            Email = 'unitTestUser@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;

        // Query for the required permission sets
        List<PermissionSet> adminPermissionSets = [
            SELECT Id
            FROM PermissionSet
            WHERE Name IN ('RNG_Bypass_Validations', 'RNG_System_Admin_Additional_Permissions')
        ];
        // Query for the required permission sets
        List<PermissionSet> adminPermissionSets = [
            SELECT Id
            FROM PermissionSet
            WHERE Name IN ('RNG_Bypass_Validations', 'RNG_System_Admin_Additional_Permissions')
        ];
        // Query for the required permission sets
        List<PermissionSet> adminPermissionSets = [
            SELECT Id
            FROM PermissionSet
            WHERE Name IN ('RNG_Bypass_Validations', 'RNG_System_Admin_Additional_Permissions')
        ];
        // Query for the required permission sets
        List<PermissionSet> adminPermissionSets = [
            SELECT Id
            FROM PermissionSet
            WHERE Name IN ('RNG_Bypass_Validations', 'RNG_System_Admin_Additional_Permissions')
        ];

        // Initialize the list to hold permission set assignments
        List<PermissionSetAssignment> permissionSetAssignments = new List<PermissionSetAssignment>();
        // Initialize the list to hold permission set assignments
        List<PermissionSetAssignment> permissionSetAssignments = new List<PermissionSetAssignment>();
        // Initialize the list to hold permission set assignments
        List<PermissionSetAssignment> permissionSetAssignments = new List<PermissionSetAssignment>();
        // Initialize the list to hold permission set assignments
        List<PermissionSetAssignment> permissionSetAssignments = new List<PermissionSetAssignment>();

        // Loop through the permission sets and create assignments
        for (PermissionSet ps : adminPermissionSets) {
            permissionSetAssignments.add(
                new PermissionSetAssignment(PermissionSetId = ps.Id, AssigneeId = adminUser.Id)
            );
        }
        // Loop through the permission sets and create assignments
        for (PermissionSet ps : adminPermissionSets) {
            permissionSetAssignments.add(
                new PermissionSetAssignment(PermissionSetId = ps.Id, AssigneeId = adminUser.Id)
            );
        }
        // Loop through the permission sets and create assignments
        for (PermissionSet ps : adminPermissionSets) {
            permissionSetAssignments.add(
                new PermissionSetAssignment(PermissionSetId = ps.Id, AssigneeId = adminUser.Id)
            );
        }
        // Loop through the permission sets and create assignments
        for (PermissionSet ps : adminPermissionSets) {
            permissionSetAssignments.add(
                new PermissionSetAssignment(PermissionSetId = ps.Id, AssigneeId = adminUser.Id)
            );
        }

        // Insert the permission set assignments with partial success allowed
        Database.insert(permissionSetAssignments, false);
        // Insert the permission set assignments with partial success allowed
        Database.insert(permissionSetAssignments, false);
        // Insert the permission set assignments with partial success allowed
        Database.insert(permissionSetAssignments, false);
        // Insert the permission set assignments with partial success allowed
        Database.insert(permissionSetAssignments, false);

        // Return the admin user
        return adminUser;
    }
        // Return the admin user
        return adminUser;
    }

    /**
     * @description Creates a UserMap__c record for testing
     * @return UserMap__c The created user map record
     */
    @TestVisible
    static UserMap__c createUserMap() {
        UserMap__c usrMap = new UserMap__c();
        //usr_map.Id = getFakeId(User.SObjectType);
        //usrMap.New_UserId__c = '005Hn00000IFXBMIA5';
        usrMap.New_Name__c = 'Test Updated User';
        usrMap.Email__c = 'testupdateduser@renegadetest.com';
        usrMap.New_Username__c = 'Test Updated User';
        usrMap.New_IsActive__c = true;
        //usrMap.Old_UserId__c = '0053t00000AbkZJAAZ';
        usrMap.Old_Name__c = 'Test User';
        usrMap.Old_Username__c = 'testupdateduser@renegadetest.com';
        usrMap.Old_IsActive__c = true;
        usrMap.Old_Environment__c = 'SF_PROD';
        usrMap.New_Environment__c = 'VERUNA_QA';
        return usrMap;
    }
        // Return the admin user
        return adminUser;
    }

    /**
     * @description Creates a UserMap__c record for testing
     * @return UserMap__c The created user map record
     */
    @TestVisible
    static UserMap__c createUserMap() {
        UserMap__c usrMap = new UserMap__c();
        //usr_map.Id = getFakeId(User.SObjectType);
        //usrMap.New_UserId__c = '005Hn00000IFXBMIA5';
        usrMap.New_Name__c = 'Test Updated User';
        usrMap.Email__c = 'testupdateduser@renegadetest.com';
        usrMap.New_Username__c = 'Test Updated User';
        usrMap.New_IsActive__c = true;
        //usrMap.Old_UserId__c = '0053t00000AbkZJAAZ';
        usrMap.Old_Name__c = 'Test User';
        usrMap.Old_Username__c = 'testupdateduser@renegadetest.com';
        usrMap.Old_IsActive__c = true;
        usrMap.Old_Environment__c = 'SF_PROD';
        usrMap.New_Environment__c = 'VERUNA_QA';
        return usrMap;
    }
        // Return the admin user
        return adminUser;
    }

    /**
     * @description Creates a UserMap__c record for testing
     * @return UserMap__c The created user map record
     */
    @TestVisible
    static UserMap__c createUserMap() {
        UserMap__c usrMap = new UserMap__c();
        //usr_map.Id = getFakeId(User.SObjectType);
        //usrMap.New_UserId__c = '005Hn00000IFXBMIA5';
        usrMap.New_Name__c = 'Test Updated User';
        usrMap.Email__c = 'testupdateduser@renegadetest.com';
        usrMap.New_Username__c = 'Test Updated User';
        usrMap.New_IsActive__c = true;
        //usrMap.Old_UserId__c = '0053t00000AbkZJAAZ';
        usrMap.Old_Name__c = 'Test User';
        usrMap.Old_Username__c = 'testupdateduser@renegadetest.com';
        usrMap.Old_IsActive__c = true;
        usrMap.Old_Environment__c = 'SF_PROD';
        usrMap.New_Environment__c = 'VERUNA_QA';
        return usrMap;
    }
    /**
     * @description Creates a UserMap__c record for testing
     * @return UserMap__c The created user map record
     */
    @TestVisible
    static UserMap__c createUserMap() {
        UserMap__c usrMap = new UserMap__c();
        //usr_map.Id = getFakeId(User.SObjectType);
        //usrMap.New_UserId__c = '005Hn00000IFXBMIA5';
        usrMap.New_Name__c = 'Test Updated User';
        usrMap.Email__c = 'testupdateduser@renegadetest.com';
        usrMap.New_Username__c = 'Test Updated User';
        usrMap.New_IsActive__c = true;
        //usrMap.Old_UserId__c = '0053t00000AbkZJAAZ';
        usrMap.Old_Name__c = 'Test User';
        usrMap.Old_Username__c = 'testupdateduser@renegadetest.com';
        usrMap.Old_IsActive__c = true;
        usrMap.Old_Environment__c = 'SF_PROD';
        usrMap.New_Environment__c = 'VERUNA_QA';
        return usrMap;
    }

    /**
     * @description Creates a test user with specified parameters
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId) {
        User u = new User();
        u.Id = getFakeId(User.SObjectType);
        u.FirstName = firstName;
        u.LastName = lastName;
        u.email = EMAIL_VALUE + counter;
        u.Username = EMAIL_VALUE + counter;
        u.Alias = u.Username.substring(0, 8);
        u.TimeZoneSidKey = 'America/New_York';
        u.LocaleSidKey = 'en_US';
        u.Alias = 'standt';
        u.EmailEncodingKey = 'UTF-8';
        u.ProfileId = profileId; //Sys Admin
        u.LanguageLocaleKey = 'en_US';
        return u;
    }
    /**
     * @description Creates a test user with specified parameters
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId) {
        User u = new User();
        u.Id = getFakeId(User.SObjectType);
        u.FirstName = firstName;
        u.LastName = lastName;
        u.email = EMAIL_VALUE + counter;
        u.Username = EMAIL_VALUE + counter;
        u.Alias = u.Username.substring(0, 8);
        u.TimeZoneSidKey = 'America/New_York';
        u.LocaleSidKey = 'en_US';
        u.Alias = 'standt';
        u.EmailEncodingKey = 'UTF-8';
        u.ProfileId = profileId; //Sys Admin
        u.LanguageLocaleKey = 'en_US';
        return u;
    }
    /**
     * @description Creates a test user with specified parameters
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId) {
        User u = new User();
        u.Id = getFakeId(User.SObjectType);
        u.FirstName = firstName;
        u.LastName = lastName;
        u.email = EMAIL_VALUE + counter;
        u.Username = EMAIL_VALUE + counter;
        u.Alias = u.Username.substring(0, 8);
        u.TimeZoneSidKey = 'America/New_York';
        u.LocaleSidKey = 'en_US';
        u.Alias = 'standt';
        u.EmailEncodingKey = 'UTF-8';
        u.ProfileId = profileId; //Sys Admin
        u.LanguageLocaleKey = 'en_US';
        return u;
    }
    /**
     * @description Creates a test user with specified parameters
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId) {
        User u = new User();
        u.Id = getFakeId(User.SObjectType);
        u.FirstName = firstName;
        u.LastName = lastName;
        u.email = EMAIL_VALUE + counter;
        u.Username = EMAIL_VALUE + counter;
        u.Alias = u.Username.substring(0, 8);
        u.TimeZoneSidKey = 'America/New_York';
        u.LocaleSidKey = 'en_US';
        u.Alias = 'standt';
        u.EmailEncodingKey = 'UTF-8';
        u.ProfileId = profileId; //Sys Admin
        u.LanguageLocaleKey = 'en_US';
        return u;
    }

    /**
     * @description Creates a test agency record
     * @param agencyName The name of the agency
     * @return Agency__c The created agency record
     */
    @TestVisible
    static Agency__c createAgency(String agencyName) {
        Agency__c a = new Agency__c();
        a.Id = getFakeId(Agency__c.SObjectType);
        a.Name = agencyName;
        a.Agency_Status__c = 'Active';
        a.Agency_Type__c = 'Retail';
        return a;
    }
    /**
     * @description Creates a test agency record
     * @param agencyName The name of the agency
     * @return Agency__c The created agency record
     */
    @TestVisible
    static Agency__c createAgency(String agencyName) {
        Agency__c a = new Agency__c();
        a.Id = getFakeId(Agency__c.SObjectType);
        a.Name = agencyName;
        a.Agency_Status__c = 'Active';
        a.Agency_Type__c = 'Retail';
        return a;
    }
    /**
     * @description Creates a test agency record
     * @param agencyName The name of the agency
     * @return Agency__c The created agency record
     */
    @TestVisible
    static Agency__c createAgency(String agencyName) {
        Agency__c a = new Agency__c();
        a.Id = getFakeId(Agency__c.SObjectType);
        a.Name = agencyName;
        a.Agency_Status__c = 'Active';
        a.Agency_Type__c = 'Retail';
        return a;
    }
    /**
     * @description Creates a test agency record
     * @param agencyName The name of the agency
     * @return Agency__c The created agency record
     */
    @TestVisible
    static Agency__c createAgency(String agencyName) {
        Agency__c a = new Agency__c();
        a.Id = getFakeId(Agency__c.SObjectType);
        a.Name = agencyName;
        a.Agency_Status__c = 'Active';
        a.Agency_Type__c = 'Retail';
        return a;
    }

    /**
     * @description Creates a test agency member record
     * @param agencyId The ID of the agency
     * @param userId The ID of the user
     * @param agencyMemberRole The role of the agency member
     * @return Agency_Member__c The created agency member record
     */
    @TestVisible
    static Agency_Member__c createAgencyMember(Id agencyId, Id userId, String agencyMemberRole) {
        Agency_Member__c am = new Agency_Member__c();
        am.Id = getFakeId(Agency_Member__c.SObjectType);
        am.Agency__c = agencyId;
        am.User__c = userId;
        am.Agency_Member_Role__c = agencyMemberRole != null ? agencyMemberRole : 'Producer';
        return am;
    }
    /**
     * @description Creates a test agency member record
     * @param agencyId The ID of the agency
     * @param userId The ID of the user
     * @param agencyMemberRole The role of the agency member
     * @return Agency_Member__c The created agency member record
     */
    @TestVisible
    static Agency_Member__c createAgencyMember(Id agencyId, Id userId, String agencyMemberRole) {
        Agency_Member__c am = new Agency_Member__c();
        am.Id = getFakeId(Agency_Member__c.SObjectType);
        am.Agency__c = agencyId;
        am.User__c = userId;
        am.Agency_Member_Role__c = agencyMemberRole != null ? agencyMemberRole : 'Producer';
        return am;
    }
    /**
     * @description Creates a test agency member record
     * @param agencyId The ID of the agency
     * @param userId The ID of the user
     * @param agencyMemberRole The role of the agency member
     * @return Agency_Member__c The created agency member record
     */
    @TestVisible
    static Agency_Member__c createAgencyMember(Id agencyId, Id userId, String agencyMemberRole) {
        Agency_Member__c am = new Agency_Member__c();
        am.Id = getFakeId(Agency_Member__c.SObjectType);
        am.Agency__c = agencyId;
        am.User__c = userId;
        am.Agency_Member_Role__c = agencyMemberRole != null ? agencyMemberRole : 'Producer';
        return am;
    }
    /**
     * @description Creates a test agency member record
     * @param agencyId The ID of the agency
     * @param userId The ID of the user
     * @param agencyMemberRole The role of the agency member
     * @return Agency_Member__c The created agency member record
     */
    @TestVisible
    static Agency_Member__c createAgencyMember(Id agencyId, Id userId, String agencyMemberRole) {
        Agency_Member__c am = new Agency_Member__c();
        am.Id = getFakeId(Agency_Member__c.SObjectType);
        am.Agency__c = agencyId;
        am.User__c = userId;
        am.Agency_Member_Role__c = agencyMemberRole != null ? agencyMemberRole : 'Producer';
        return am;
    }

    /**
     * @description Creates a test goal record
     * @param agencyMemberId The ID of the agency member
     * @return Goal__c The created goal record
     */
    @TestVisible
    static Goal__c createGoal(Id agencyMemberId) {
        Goal__c testGoal = new Goal__c();
        testGoal.Agency_Member__c = agencyMemberId;
        testGoal.Close_Rate__c = 0.0;
        testGoal.Goal_Date__c = Date.today();
        return testGoal;
    }
    /**
     * @description Creates a test goal record
     * @param agencyMemberId The ID of the agency member
     * @return Goal__c The created goal record
     */
    @TestVisible
    static Goal__c createGoal(Id agencyMemberId) {
        Goal__c testGoal = new Goal__c();
        testGoal.Agency_Member__c = agencyMemberId;
        testGoal.Close_Rate__c = 0.0;
        testGoal.Goal_Date__c = Date.today();
        return testGoal;
    }
    /**
     * @description Creates a test goal record
     * @param agencyMemberId The ID of the agency member
     * @return Goal__c The created goal record
     */
    @TestVisible
    static Goal__c createGoal(Id agencyMemberId) {
        Goal__c testGoal = new Goal__c();
        testGoal.Agency_Member__c = agencyMemberId;
        testGoal.Close_Rate__c = 0.0;
        testGoal.Goal_Date__c = Date.today();
        return testGoal;
    }
    /**
     * @description Creates a test goal record
     * @param agencyMemberId The ID of the agency member
     * @return Goal__c The created goal record
     */
    @TestVisible
    static Goal__c createGoal(Id agencyMemberId) {
        Goal__c testGoal = new Goal__c();
        testGoal.Agency_Member__c = agencyMemberId;
        testGoal.Close_Rate__c = 0.0;
        testGoal.Goal_Date__c = Date.today();
        return testGoal;
    }

    /**
     * @description Creates a test user with specified parameters and mock option
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @param mock Whether to create a mock user or real user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId, boolean mock) {
        if (mock) {
            return createUser(firstName, lastName, profileId);
        } else {
            User u = new User();
            u.FirstName = firstName;
            u.LastName = lastName;
            u.email = EMAIL_VALUE + counter;
            u.Username = EMAIL_VALUE + counter;
            u.Alias = u.Username.substring(0, 8);
            u.TimeZoneSidKey = 'America/New_York';
            u.LocaleSidKey = 'en_US';
            u.EmailEncodingKey = 'UTF-8';
            u.ProfileId = profileId; //Sys Admin
            u.LanguageLocaleKey = 'en_US';
            return u;
        }
    }
    /**
     * @description Creates a test user with specified parameters and mock option
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @param mock Whether to create a mock user or real user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId, boolean mock) {
        if (mock) {
            return createUser(firstName, lastName, profileId);
        } else {
            User u = new User();
            u.FirstName = firstName;
            u.LastName = lastName;
            u.email = EMAIL_VALUE + counter;
            u.Username = EMAIL_VALUE + counter;
            u.Alias = u.Username.substring(0, 8);
            u.TimeZoneSidKey = 'America/New_York';
            u.LocaleSidKey = 'en_US';
            u.EmailEncodingKey = 'UTF-8';
            u.ProfileId = profileId; //Sys Admin
            u.LanguageLocaleKey = 'en_US';
            return u;
        }
    }
    /**
     * @description Creates a test user with specified parameters and mock option
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @param mock Whether to create a mock user or real user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId, boolean mock) {
        if (mock) {
            return createUser(firstName, lastName, profileId);
        } else {
            User u = new User();
            u.FirstName = firstName;
            u.LastName = lastName;
            u.email = EMAIL_VALUE + counter;
            u.Username = EMAIL_VALUE + counter;
            u.Alias = u.Username.substring(0, 8);
            u.TimeZoneSidKey = 'America/New_York';
            u.LocaleSidKey = 'en_US';
            u.EmailEncodingKey = 'UTF-8';
            u.ProfileId = profileId; //Sys Admin
            u.LanguageLocaleKey = 'en_US';
            return u;
        }
    }
    /**
     * @description Creates a test user with specified parameters and mock option
     * @param firstName The first name of the user
     * @param lastName The last name of the user
     * @param profileId The profile ID to assign to the user
     * @param mock Whether to create a mock user or real user
     * @return User The created user record
     */
    @TestVisible
    static User createUser(String firstName, String lastName, Id profileId, boolean mock) {
        if (mock) {
            return createUser(firstName, lastName, profileId);
        } else {
            User u = new User();
            u.FirstName = firstName;
            u.LastName = lastName;
            u.email = EMAIL_VALUE + counter;
            u.Username = EMAIL_VALUE + counter;
            u.Alias = u.Username.substring(0, 8);
            u.TimeZoneSidKey = 'America/New_York';
            u.LocaleSidKey = 'en_US';
            u.EmailEncodingKey = 'UTF-8';
            u.ProfileId = profileId; //Sys Admin
            u.LanguageLocaleKey = 'en_US';
            return u;
        }
    }

    /**
     * @description Creates a test account record
     * @param name The name of the account
     * @return Account The created account record
     */
    @TestVisible
    static Account createAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates a test account record
     * @param name The name of the account
     * @return Account The created account record
     */
    @TestVisible
    static Account createAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates a test account record
     * @param name The name of the account
     * @return Account The created account record
     */
    @TestVisible
    static Account createAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates a test account record
     * @param name The name of the account
     * @return Account The created account record
     */
    @TestVisible
    static Account createAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }

    /**
     * @description Creates a test request record
     * @param code The code for the request
     * @param codeType The type of code
     * @param state The state for the request
     * @return Request__c The created request record
     */
    @TestVisible
    static Request__c createRequest(String code, String codeType, String state) {
        Account carrierAccount = createAccount('Carrier 123');
        carrierAccount.RecordTypeId = CARRIER_ACCOUNT;
        carrierAccount.VRNA__Billing_Company__c = true;
        insert carrierAccount;
    /**
     * @description Creates a test request record
     * @param code The code for the request
     * @param codeType The type of code
     * @param state The state for the request
     * @return Request__c The created request record
     */
    @TestVisible
    static Request__c createRequest(String code, String codeType, String state) {
        Account carrierAccount = createAccount('Carrier 123');
        carrierAccount.RecordTypeId = CARRIER_ACCOUNT;
        carrierAccount.VRNA__Billing_Company__c = true;
        insert carrierAccount;
    /**
     * @description Creates a test request record
     * @param code The code for the request
     * @param codeType The type of code
     * @param state The state for the request
     * @return Request__c The created request record
     */
    @TestVisible
    static Request__c createRequest(String code, String codeType, String state) {
        Account carrierAccount = createAccount('Carrier 123');
        carrierAccount.RecordTypeId = CARRIER_ACCOUNT;
        carrierAccount.VRNA__Billing_Company__c = true;
        insert carrierAccount;
    /**
     * @description Creates a test request record
     * @param code The code for the request
     * @param codeType The type of code
     * @param state The state for the request
     * @return Request__c The created request record
     */
    @TestVisible
    static Request__c createRequest(String code, String codeType, String state) {
        Account carrierAccount = createAccount('Carrier 123');
        carrierAccount.RecordTypeId = CARRIER_ACCOUNT;
        carrierAccount.VRNA__Billing_Company__c = true;
        insert carrierAccount;

        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;

        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;

        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.Carrier_Code__c = carrierCode.Id;
        request.State_Applied_For__c = state;
        request.Carrier_Name__c = carrierAccount.Id;
        return request;
    }
        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.Carrier_Code__c = carrierCode.Id;
        request.State_Applied_For__c = state;
        request.Carrier_Name__c = carrierAccount.Id;
        return request;
    }
        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.Carrier_Code__c = carrierCode.Id;
        request.State_Applied_For__c = state;
        request.Carrier_Name__c = carrierAccount.Id;
        return request;
    }
        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.Carrier_Code__c = carrierCode.Id;
        request.State_Applied_For__c = state;
        request.Carrier_Name__c = carrierAccount.Id;
        return request;
    }

    /**
     * @description Creates a carrier code record for testing
     * @param carrierAccountId The ID of the carrier account
     * @param agencyId The ID of the agency
     * @return Carrier_Code__c The created carrier code record
     */
    @TestVisible
    static Carrier_Code__c createCarrierCode(Id carrierAccountId, Id agencyId) {
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccountId;
        carrierCode.Name = 'Test carrierCode';
        carrierCode.Code_Type__c = 'Independent Code';
        carrierCode.State__c = 'GA';
        carrierCode.Agency_code__c = agencyId;
        return carrierCode;
    }

    /**
     * @description Creates an appointment record for testing
     * @param code The carrier code
     * @param codeType The type of code
     * @param state The state for the appointment
     * @return Appointment__c The created appointment record
     */
    @TestVisible
    static Appointment__c createAppointment(String code, String codeType, String state) {
        Account carrierAccount = createCarrierAccount('Test Carrier');
        insert carrierAccount;
    /**
     * @description Creates a carrier code record for testing
     * @param carrierAccountId The ID of the carrier account
     * @param agencyId The ID of the agency
     * @return Carrier_Code__c The created carrier code record
     */
    @TestVisible
    static Carrier_Code__c createCarrierCode(Id carrierAccountId, Id agencyId) {
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccountId;
        carrierCode.Name = 'Test carrierCode';
        carrierCode.Code_Type__c = 'Independent Code';
        carrierCode.State__c = 'GA';
        carrierCode.Agency_code__c = agencyId;
        return carrierCode;
    }

    /**
     * @description Creates an appointment record for testing
     * @param code The carrier code
     * @param codeType The type of code
     * @param state The state for the appointment
     * @return Appointment__c The created appointment record
     */
    @TestVisible
    static Appointment__c createAppointment(String code, String codeType, String state) {
        Account carrierAccount = createCarrierAccount('Test Carrier');
        insert carrierAccount;
    /**
     * @description Creates a carrier code record for testing
     * @param carrierAccountId The ID of the carrier account
     * @param agencyId The ID of the agency
     * @return Carrier_Code__c The created carrier code record
     */
    @TestVisible
    static Carrier_Code__c createCarrierCode(Id carrierAccountId, Id agencyId) {
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccountId;
        carrierCode.Name = 'Test carrierCode';
        carrierCode.Code_Type__c = 'Independent Code';
        carrierCode.State__c = 'GA';
        carrierCode.Agency_code__c = agencyId;
        return carrierCode;
    }

    /**
     * @description Creates an appointment record for testing
     * @param code The carrier code
     * @param codeType The type of code
     * @param state The state for the appointment
     * @return Appointment__c The created appointment record
     */
    @TestVisible
    static Appointment__c createAppointment(String code, String codeType, String state) {
        Account carrierAccount = createCarrierAccount('Test Carrier');
        insert carrierAccount;
    /**
     * @description Creates a carrier code record for testing
     * @param carrierAccountId The ID of the carrier account
     * @param agencyId The ID of the agency
     * @return Carrier_Code__c The created carrier code record
     */
    @TestVisible
    static Carrier_Code__c createCarrierCode(Id carrierAccountId, Id agencyId) {
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccountId;
        carrierCode.Name = 'Test carrierCode';
        carrierCode.Code_Type__c = 'Independent Code';
        carrierCode.State__c = 'GA';
        carrierCode.Agency_code__c = agencyId;
        return carrierCode;
    }

    /**
     * @description Creates an appointment record for testing
     * @param code The carrier code
     * @param codeType The type of code
     * @param state The state for the appointment
     * @return Appointment__c The created appointment record
     */
    @TestVisible
    static Appointment__c createAppointment(String code, String codeType, String state) {
        Account carrierAccount = createCarrierAccount('Test Carrier');
        insert carrierAccount;

        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;

        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccount.Id;
        carrierCode.Name = code;
        carrierCode.Code_Type__c = codeType;
        carrierCode.State__c = state;
        carrierCode.Agency_code__c = agency.Id;
        insert carrierCode;

        Appointment__c appointment = new Appointment__c();
        appointment.Carrier_Code__c = carrierCode.Id;
        appointment.State__c = state;
        appointment.Carrier__c = carrierAccount.Id;
        appointment.Carrier_Appointment_Status__c = 'Not Started';
        return appointment;
    }
        Appointment__c appointment = new Appointment__c();
        appointment.Carrier_Code__c = carrierCode.Id;
        appointment.State__c = state;
        appointment.Carrier__c = carrierAccount.Id;
        appointment.Carrier_Appointment_Status__c = 'Not Started';
        return appointment;
    }

    /**
     * @description Creates a commercial account record for testing
     * @param name The name of the account
     * @return Account The created commercial account record
     */
    @TestVisible
    static Account createAccountCL(String name) {
        Account acc = new Account();
        acc.RecordTypeId = BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
        Appointment__c appointment = new Appointment__c();
        appointment.Carrier_Code__c = carrierCode.Id;
        appointment.State__c = state;
        appointment.Carrier__c = carrierAccount.Id;
        appointment.Carrier_Appointment_Status__c = 'Not Started';
        return appointment;
    }

    /**
     * @description Creates a commercial account record for testing
     * @param name The name of the account
     * @return Account The created commercial account record
     */
    @TestVisible
    static Account createAccountCL(String name) {
        Account acc = new Account();
        acc.RecordTypeId = BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
        Appointment__c appointment = new Appointment__c();
        appointment.Carrier_Code__c = carrierCode.Id;
        appointment.State__c = state;
        appointment.Carrier__c = carrierAccount.Id;
        appointment.Carrier_Appointment_Status__c = 'Not Started';
        return appointment;
    }

    /**
     * @description Creates a commercial account record for testing
     * @param name The name of the account
     * @return Account The created commercial account record
     */
    @TestVisible
    static Account createAccountCL(String name) {
        Account acc = new Account();
        acc.RecordTypeId = BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates a commercial account record for testing
     * @param name The name of the account
     * @return Account The created commercial account record
     */
    @TestVisible
    static Account createAccountCL(String name) {
        Account acc = new Account();
        acc.RecordTypeId = BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        return acc;
    }

    /**
     * @description Creates an employee account record for testing
     * @param name The name of the account
     * @param userId The ID of the user
     * @return Account The created employee account record
     */
    @TestVisible
    static Account createEmployeeAccount(String name, Id userId) {
        Account acc = new Account();
        acc.RecordTypeId = EMPLOYEE;
        acc.VRNA__First_Name__c = 'Employee';
        acc.VRNA__Last_Name__c = 'Account';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.VRNA__Active_Employee__c = true;
        acc.VRNA__Producers_User_Record__c = userId;
        return acc;
    }
    /**
     * @description Creates an employee account record for testing
     * @param name The name of the account
     * @param userId The ID of the user
     * @return Account The created employee account record
     */
    @TestVisible
    static Account createEmployeeAccount(String name, Id userId) {
        Account acc = new Account();
        acc.RecordTypeId = EMPLOYEE;
        acc.VRNA__First_Name__c = 'Employee';
        acc.VRNA__Last_Name__c = 'Account';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.VRNA__Active_Employee__c = true;
        acc.VRNA__Producers_User_Record__c = userId;
        return acc;
    }
    /**
     * @description Creates an employee account record for testing
     * @param name The name of the account
     * @param userId The ID of the user
     * @return Account The created employee account record
     */
    @TestVisible
    static Account createEmployeeAccount(String name, Id userId) {
        Account acc = new Account();
        acc.RecordTypeId = EMPLOYEE;
        acc.VRNA__First_Name__c = 'Employee';
        acc.VRNA__Last_Name__c = 'Account';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.VRNA__Active_Employee__c = true;
        acc.VRNA__Producers_User_Record__c = userId;
        return acc;
    }
    /**
     * @description Creates an employee account record for testing
     * @param name The name of the account
     * @param userId The ID of the user
     * @return Account The created employee account record
     */
    @TestVisible
    static Account createEmployeeAccount(String name, Id userId) {
        Account acc = new Account();
        acc.RecordTypeId = EMPLOYEE;
        acc.VRNA__First_Name__c = 'Employee';
        acc.VRNA__Last_Name__c = 'Account';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.VRNA__Active_Employee__c = true;
        acc.VRNA__Producers_User_Record__c = userId;
        return acc;
    }

    /**
     * @description Creates a carrier account record for testing
     * @param name The name of the carrier account
     * @return Account The created carrier account record
     */
    @TestVisible
    static Account createCarrierAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = ACCOUNT_BILLING_COMPANY;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        acc.VRNA__Issuing_Carrier__c = true;
        acc.VRNA__Billing_Company__c = true;
        return acc;
    }
    /**
     * @description Creates a carrier account record for testing
     * @param name The name of the carrier account
     * @return Account The created carrier account record
     */
    @TestVisible
    static Account createCarrierAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = ACCOUNT_BILLING_COMPANY;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        acc.VRNA__Issuing_Carrier__c = true;
        acc.VRNA__Billing_Company__c = true;
        return acc;
    }
    /**
     * @description Creates a carrier account record for testing
     * @param name The name of the carrier account
     * @return Account The created carrier account record
     */
    @TestVisible
    static Account createCarrierAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = ACCOUNT_BILLING_COMPANY;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        acc.VRNA__Issuing_Carrier__c = true;
        acc.VRNA__Billing_Company__c = true;
        return acc;
    }
    /**
     * @description Creates a carrier account record for testing
     * @param name The name of the carrier account
     * @return Account The created carrier account record
     */
    @TestVisible
    static Account createCarrierAccount(String name) {
        Account acc = new Account();
        acc.RecordTypeId = ACCOUNT_BILLING_COMPANY;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.BillingStreet = 'Street1';
        acc.BillingCity = 'Urban';
        acc.BillingState = 'Georgia';
        acc.BillingStateCode = 'GA';
        acc.BillingPostalCode = '10101';
        acc.VRNA__Email__c = EMAIL_VALUE + counter;
        acc.Phone = PHONE_VALUE.replaceFirst('9', counter.format());
        acc.Creation_Source__c = 'Manual';
        acc.VRNA__Issuing_Carrier__c = true;
        acc.VRNA__Billing_Company__c = true;
        return acc;
    }

    /**
     * @description Creates an account record with a partner for testing
     * @param name The name of the account
     * @param partnerId The ID of the partner
     * @return Account The created account record with partner
     */
    @TestVisible
    static Account createAccountWithPartner(String name, Id partnerId) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.Partner__c = partnerId;
        acc.VRNA__Email__c = name + EMAIL_VALUE;
        acc.Phone = PHONE_VALUE;
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates an account record with a partner for testing
     * @param name The name of the account
     * @param partnerId The ID of the partner
     * @return Account The created account record with partner
     */
    @TestVisible
    static Account createAccountWithPartner(String name, Id partnerId) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.Partner__c = partnerId;
        acc.VRNA__Email__c = name + EMAIL_VALUE;
        acc.Phone = PHONE_VALUE;
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates an account record with a partner for testing
     * @param name The name of the account
     * @param partnerId The ID of the partner
     * @return Account The created account record with partner
     */
    @TestVisible
    static Account createAccountWithPartner(String name, Id partnerId) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.Partner__c = partnerId;
        acc.VRNA__Email__c = name + EMAIL_VALUE;
        acc.Phone = PHONE_VALUE;
        acc.Creation_Source__c = 'Manual';
        return acc;
    }
    /**
     * @description Creates an account record with a partner for testing
     * @param name The name of the account
     * @param partnerId The ID of the partner
     * @return Account The created account record with partner
     */
    @TestVisible
    static Account createAccountWithPartner(String name, Id partnerId) {
        Account acc = new Account();
        acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        acc.VRNA__First_Name__c = 'First Name';
        acc.VRNA__Last_Name__c = 'Last Name';
        acc.Name = name;
        acc.Partner__c = partnerId;
        acc.VRNA__Email__c = name + EMAIL_VALUE;
        acc.Phone = PHONE_VALUE;
        acc.Creation_Source__c = 'Manual';
        return acc;
    }

    /**
     * @description Creates a certificate record for testing
     * @param accountId The ID of the account
     * @return VRNA__Certificates_Evidence__c The created certificate record
     */
    @TestVisible
    static VRNA__Certificates_Evidence__c createCertificate(Id accountId) {
        VRNA__Certificates_Evidence__c certificate = new VRNA__Certificates_Evidence__c();
        certificate.Name = 'Test Certificate';
        certificate.RecordTypeId = CERTIFICATE_LIABILITY_INSURANCE;
        certificate.VRNA__Account__c = accountId;
        return certificate;
    }
    /**
     * @description Creates a certificate record for testing
     * @param accountId The ID of the account
     * @return VRNA__Certificates_Evidence__c The created certificate record
     */
    @TestVisible
    static VRNA__Certificates_Evidence__c createCertificate(Id accountId) {
        VRNA__Certificates_Evidence__c certificate = new VRNA__Certificates_Evidence__c();
        certificate.Name = 'Test Certificate';
        certificate.RecordTypeId = CERTIFICATE_LIABILITY_INSURANCE;
        certificate.VRNA__Account__c = accountId;
        return certificate;
    }
    /**
     * @description Creates a certificate record for testing
     * @param accountId The ID of the account
     * @return VRNA__Certificates_Evidence__c The created certificate record
     */
    @TestVisible
    static VRNA__Certificates_Evidence__c createCertificate(Id accountId) {
        VRNA__Certificates_Evidence__c certificate = new VRNA__Certificates_Evidence__c();
        certificate.Name = 'Test Certificate';
        certificate.RecordTypeId = CERTIFICATE_LIABILITY_INSURANCE;
        certificate.VRNA__Account__c = accountId;
        return certificate;
    }
    /**
     * @description Creates a certificate record for testing
     * @param accountId The ID of the account
     * @return VRNA__Certificates_Evidence__c The created certificate record
     */
    @TestVisible
    static VRNA__Certificates_Evidence__c createCertificate(Id accountId) {
        VRNA__Certificates_Evidence__c certificate = new VRNA__Certificates_Evidence__c();
        certificate.Name = 'Test Certificate';
        certificate.RecordTypeId = CERTIFICATE_LIABILITY_INSURANCE;
        certificate.VRNA__Account__c = accountId;
        return certificate;
    }

    /**
     * @description Creates a policy record for testing
     * @param accountId The ID of the account
     * @param status The status of the policy
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicy(Id accountId, String status, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_RT_ID;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy record for testing
     * @param accountId The ID of the account
     * @param status The status of the policy
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicy(Id accountId, String status, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_RT_ID;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy record for testing
     * @param accountId The ID of the account
     * @param status The status of the policy
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicy(Id accountId, String status, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_RT_ID;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy record for testing
     * @param accountId The ID of the account
     * @param status The status of the policy
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicy(Id accountId, String status, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_RT_ID;
        policy.VRNA__Status__c = status;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }

    /**
     * @description Creates a policy market share record for testing
     * @param carrierAccountId The ID of the carrier account
     * @return Policy_Market_Share__c The created policy market share record
     */
    @TestVisible
    static Policy_Market_Share__c createPolicyMarketShare(Id carrierAccountId) {
        Policy_Market_Share__c pms = new Policy_Market_Share__c();
        pms.State__c = 'GA';
        pms.Account__c = carrierAccountId;
        pms.Policy_Type__c = 'Homeowners';
        pms.Market_Share__c = 75.00;
        return pms;
    }

    /**
     * @description Creates a written policy record for testing
     * @param accountId The ID of the account
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created written policy record
     */
    @TestVisible
    static VRNA__Policy__c createWrittenPolicy(Id accountId, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy market share record for testing
     * @param carrierAccountId The ID of the carrier account
     * @return Policy_Market_Share__c The created policy market share record
     */
    @TestVisible
    static Policy_Market_Share__c createPolicyMarketShare(Id carrierAccountId) {
        Policy_Market_Share__c pms = new Policy_Market_Share__c();
        pms.State__c = 'GA';
        pms.Account__c = carrierAccountId;
        pms.Policy_Type__c = 'Homeowners';
        pms.Market_Share__c = 75.00;
        return pms;
    }

    /**
     * @description Creates a written policy record for testing
     * @param accountId The ID of the account
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created written policy record
     */
    @TestVisible
    static VRNA__Policy__c createWrittenPolicy(Id accountId, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy market share record for testing
     * @param carrierAccountId The ID of the carrier account
     * @return Policy_Market_Share__c The created policy market share record
     */
    @TestVisible
    static Policy_Market_Share__c createPolicyMarketShare(Id carrierAccountId) {
        Policy_Market_Share__c pms = new Policy_Market_Share__c();
        pms.State__c = 'GA';
        pms.Account__c = carrierAccountId;
        pms.Policy_Type__c = 'Homeowners';
        pms.Market_Share__c = 75.00;
        return pms;
    }

    /**
     * @description Creates a written policy record for testing
     * @param accountId The ID of the account
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created written policy record
     */
    @TestVisible
    static VRNA__Policy__c createWrittenPolicy(Id accountId, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy market share record for testing
     * @param carrierAccountId The ID of the carrier account
     * @return Policy_Market_Share__c The created policy market share record
     */
    @TestVisible
    static Policy_Market_Share__c createPolicyMarketShare(Id carrierAccountId) {
        Policy_Market_Share__c pms = new Policy_Market_Share__c();
        pms.State__c = 'GA';
        pms.Account__c = carrierAccountId;
        pms.Policy_Type__c = 'Homeowners';
        pms.Market_Share__c = 75.00;
        return pms;
    }

    /**
     * @description Creates a written policy record for testing
     * @param accountId The ID of the account
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created written policy record
     */
    @TestVisible
    static VRNA__Policy__c createWrittenPolicy(Id accountId, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today();
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }

    /**
     * @description Creates a written policy record for testing
     * @param accountId The ID of the account
     * @param policyType The type of policy
     * @param packageType The type of package
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createWrittenPolicyWithType(
        Id accountId,
        String policyType,
        String packageType,
        Boolean setMockId
    ) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today().addMonths(12);
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = policyType;
        policy.VRNA__Package_Type__c = packageType;
        policy.VRNA__Status__c = 'Pre-Qualification';
        return policy;
    }

    /**
     * @description Creates auto coverage options for testing
     * @param policyId The ID of the policy
     * @param biEachPerson Bodily injury each person limit
     * @param biEachAccident Bodily injury each accident limit
     * @param propertyDamage Property damage limit
     * @return VRNA__PL_Coverage_Options__c The created auto coverage options record
     */
    @TestVisible
    static VRNA__PL_Coverage_Options__c createAutoCoverage(
        Id policyId,
        Decimal biEachPerson,
        Decimal biEachAccident,
        Decimal propertyDamage
    ) {
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
        coverage.VRNA__Policy__c = policyId;
        coverage.VRNA__Bodily_Injury_Liability_Each_Person__c = biEachPerson;
        coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c = biEachAccident;
        coverage.VRNA__Property_Damage_Liability__c = propertyDamage;
        return coverage;
    }
    /**
     * @description Creates a written policy record for testing
     * @param accountId The ID of the account
     * @param policyType The type of policy
     * @param packageType The type of package
     * @param setMockId Whether to set a mock ID
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createWrittenPolicyWithType(Id accountId, String policyType, String packageType, Boolean setMockId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (setMockId) {
            policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
        } else {
            policy.VRNA__Account__c = accountId;
        }
        policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        policy.VRNA__Effective_Date__c = System.today();
        policy.VRNA__Expiration_Date__c = System.today().addMonths(12);
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Initial_Premium_Amount__c = 1200;
        policy.VRNA__Policy_Type__c = policyType;
        policy.VRNA__Package_Type__c = packageType;
        policy.VRNA__Status__c = 'Pre-Qualification';
        return policy;
    }

    /**
     * @description Creates auto coverage options for testing
     * @param policyId The ID of the policy
     * @param biEachPerson Bodily injury each person limit
     * @param biEachAccident Bodily injury each accident limit
     * @param propertyDamage Property damage limit
     * @return VRNA__PL_Coverage_Options__c The created auto coverage options record
     */
    @TestVisible
    static VRNA__PL_Coverage_Options__c createAutoCoverage(
        Id policyId,
        Decimal biEachPerson,
        Decimal biEachAccident,
        Decimal propertyDamage
    ) {
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
        coverage.VRNA__Policy__c = policyId;
        coverage.VRNA__Bodily_Injury_Liability_Each_Person__c = biEachPerson;
        coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c = biEachAccident;
        coverage.VRNA__Property_Damage_Liability__c = propertyDamage;
        return coverage;
    }

    /**
     * @description Creates home coverage options for testing
     * @param policyId The ID of the policy
     * @param dwellingLimit The dwelling limit amount
     * @return VRNA__PL_Coverage_Options__c The created home coverage options record
     */
    @TestVisible
    static VRNA__PL_Coverage_Options__c createHomeCoverage(Id policyId, Decimal dwellingLimit) {
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
        coverage.VRNA__Policy__c = policyId;
        coverage.VRNA__Dwelling_LimitAmount__c = dwellingLimit;
        return coverage;
    }
    /**
     * @description Creates home coverage options for testing
     * @param policyId The ID of the policy
     * @param dwellingLimit The dwelling limit amount
     * @return VRNA__PL_Coverage_Options__c The created home coverage options record
     */
    @TestVisible
    static VRNA__PL_Coverage_Options__c createHomeCoverage(Id policyId, Decimal dwellingLimit) {
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
        coverage.VRNA__Policy__c = policyId;
        coverage.VRNA__Dwelling_LimitAmount__c = dwellingLimit;
        return coverage;
    }
    /**
     * @description Creates home coverage options for testing
     * @param policyId The ID of the policy
     * @param dwellingLimit The dwelling limit amount
     * @return VRNA__PL_Coverage_Options__c The created home coverage options record
     */
    @TestVisible
    static VRNA__PL_Coverage_Options__c createHomeCoverage(Id policyId, Decimal dwellingLimit) {
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
        coverage.VRNA__Policy__c = policyId;
        coverage.VRNA__Dwelling_LimitAmount__c = dwellingLimit;
        return coverage;
    }
    /**
     * @description Creates home coverage options for testing
     * @param policyId The ID of the policy
     * @param dwellingLimit The dwelling limit amount
     * @return VRNA__PL_Coverage_Options__c The created home coverage options record
     */
    @TestVisible
    static VRNA__PL_Coverage_Options__c createHomeCoverage(Id policyId, Decimal dwellingLimit) {
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
        coverage.VRNA__Policy__c = policyId;
        coverage.VRNA__Dwelling_LimitAmount__c = dwellingLimit;
        return coverage;
    }

    /**
     * @description Creates a policy record with specified record type for testing
     * @param accountId The ID of the account
     * @param recordTypeId The ID of the record type
     * @param effectiveDate The effective date of the policy
     * @param expirationDate The expiration date of the policy
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicyWithRecordType(
        Id accountId,
        Id recordTypeId,
        Date effectiveDate,
        Date expirationDate
    ) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.RecordTypeId = recordTypeId;
        policy.VRNA__Status__c = 'New';
        policy.VRNA__Effective_Date__c = effectiveDate;
        policy.VRNA__Expiration_Date__c = expirationDate;
        //policy.VRNA__Agency__c = 'Platform';
        //policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy record with specified record type for testing
     * @param accountId The ID of the account
     * @param recordTypeId The ID of the record type
     * @param effectiveDate The effective date of the policy
     * @param expirationDate The expiration date of the policy
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicyWithRecordType(
        Id accountId,
        Id recordTypeId,
        Date effectiveDate,
        Date expirationDate
    ) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.RecordTypeId = recordTypeId;
        policy.VRNA__Status__c = 'New';
        policy.VRNA__Effective_Date__c = effectiveDate;
        policy.VRNA__Expiration_Date__c = expirationDate;
        //policy.VRNA__Agency__c = 'Platform';
        //policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy record with specified record type for testing
     * @param accountId The ID of the account
     * @param recordTypeId The ID of the record type
     * @param effectiveDate The effective date of the policy
     * @param expirationDate The expiration date of the policy
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicyWithRecordType(
        Id accountId,
        Id recordTypeId,
        Date effectiveDate,
        Date expirationDate
    ) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.RecordTypeId = recordTypeId;
        policy.VRNA__Status__c = 'New';
        policy.VRNA__Effective_Date__c = effectiveDate;
        policy.VRNA__Expiration_Date__c = expirationDate;
        //policy.VRNA__Agency__c = 'Platform';
        //policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }
    /**
     * @description Creates a policy record with specified record type for testing
     * @param accountId The ID of the account
     * @param recordTypeId The ID of the record type
     * @param effectiveDate The effective date of the policy
     * @param expirationDate The expiration date of the policy
     * @return VRNA__Policy__c The created policy record
     */
    @TestVisible
    static VRNA__Policy__c createPolicyWithRecordType(
        Id accountId,
        Id recordTypeId,
        Date effectiveDate,
        Date expirationDate
    ) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.RecordTypeId = recordTypeId;
        policy.VRNA__Status__c = 'New';
        policy.VRNA__Effective_Date__c = effectiveDate;
        policy.VRNA__Expiration_Date__c = expirationDate;
        //policy.VRNA__Agency__c = 'Platform';
        //policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Target_Premium__c = 1200;
        policy.VRNA__Annualized_Premium__c = 1200;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        return policy;
    }

    /**
     * @description Creates a task record for testing
     * @param whatId The ID of the related record
     * @return Task The created task record
     */
    @TestVisible
    static Task createTask(Id whatId) {
        Task task = new Task();
        task.WhatId = whatId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        return task;
    }

    /**
     * @description Creates a task record without a related record for testing
     * @return Task The created task record
     */
    @TestVisible
    static Task createTaskWithoutWhatId() {
        Task task = new Task();
        task.Status = 'Not Started';
        task.Subject = 'Test Task';
        task.ActivityDate = System.today();
        task.Priority = 'High';
        return task;
    }
    /**
     * @description Creates a task record for testing
     * @param whatId The ID of the related record
     * @return Task The created task record
     */
    @TestVisible
    static Task createTask(Id whatId) {
        Task task = new Task();
        task.WhatId = whatId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        return task;
    }

    /**
     * @description Creates a task record without a related record for testing
     * @return Task The created task record
     */
    @TestVisible
    static Task createTaskWithoutWhatId() {
        Task task = new Task();
        task.Status = 'Not Started';
        task.Subject = 'Test Task';
        task.ActivityDate = System.today();
        task.Priority = 'High';
        return task;
    }
    /**
     * @description Creates a task record for testing
     * @param whatId The ID of the related record
     * @return Task The created task record
     */
    @TestVisible
    static Task createTask(Id whatId) {
        Task task = new Task();
        task.WhatId = whatId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        return task;
    }

    /**
     * @description Creates a task record without a related record for testing
     * @return Task The created task record
     */
    @TestVisible
    static Task createTaskWithoutWhatId() {
        Task task = new Task();
        task.Status = 'Not Started';
        task.Subject = 'Test Task';
        task.ActivityDate = System.today();
        task.Priority = 'High';
        return task;
    }
    /**
     * @description Creates a task record for testing
     * @param whatId The ID of the related record
     * @return Task The created task record
     */
    @TestVisible
    static Task createTask(Id whatId) {
        Task task = new Task();
        task.WhatId = whatId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        return task;
    }

    /**
     * @description Creates a task record without a related record for testing
     * @return Task The created task record
     */
    @TestVisible
    static Task createTaskWithoutWhatId() {
        Task task = new Task();
        task.Status = 'Not Started';
        task.Subject = 'Test Task';
        task.ActivityDate = System.today();
        task.Priority = 'High';
        return task;
    }

    /**
     * @description Creates an event record for testing
     * @param whatId The ID of the related record
     * @return Event The created event record
     */
    @TestVisible
    static Event createEvent(Id whatId) {
        Event event = new Event();
        event.WhatId = whatId;
        event.Subject = 'Call';
        event.StartDateTime = System.now();
        event.EndDateTime = System.now().addMinutes(30);
        event.Description = 'Call with Client';
        event.Location = 'Manila';
        return event;
    }
    /**
     * @description Creates an event record for testing
     * @param whatId The ID of the related record
     * @return Event The created event record
     */
    @TestVisible
    static Event createEvent(Id whatId) {
        Event event = new Event();
        event.WhatId = whatId;
        event.Subject = 'Call';
        event.StartDateTime = System.now();
        event.EndDateTime = System.now().addMinutes(30);
        event.Description = 'Call with Client';
        event.Location = 'Manila';
        return event;
    }
    /**
     * @description Creates an event record for testing
     * @param whatId The ID of the related record
     * @return Event The created event record
     */
    @TestVisible
    static Event createEvent(Id whatId) {
        Event event = new Event();
        event.WhatId = whatId;
        event.Subject = 'Call';
        event.StartDateTime = System.now();
        event.EndDateTime = System.now().addMinutes(30);
        event.Description = 'Call with Client';
        event.Location = 'Manila';
        return event;
    }
    /**
     * @description Creates an event record for testing
     * @param whatId The ID of the related record
     * @return Event The created event record
     */
    @TestVisible
    static Event createEvent(Id whatId) {
        Event event = new Event();
        event.WhatId = whatId;
        event.Subject = 'Call';
        event.StartDateTime = System.now();
        event.EndDateTime = System.now().addMinutes(30);
        event.Description = 'Call with Client';
        event.Location = 'Manila';
        return event;
    }

    /**
     * @description Creates a call log record for testing
     * @param interactionId The ID of the interaction
     * @return Call_Log__c The created call log record
     */
    @TestVisible
    static Call_Log__c createCallLog(String interactionId) {
        Call_Log__c callLog = new Call_Log__c();
        callLog.Interaction_Creation_Time__c = DateTime.now();
        callLog.Interaction_Finished_Time__c = DateTime.now().addMinutes(5);
        callLog.Interaction_Id__c = interactionId;
        return callLog;
    }

    /**
     * @description Creates a product offering record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param isInsured Whether the product is insured
     * @param needsInstantQuote Whether an instant quote is needed
     * @param followUpDate The follow-up date
     * @return Product_Offering__c The created product offering record
     */
    @TestVisible
    static Product_Offering__c createProductOffering(
        Id accountId,
        Id policyId,
        String isInsured,
        Boolean needsInstantQuote,
        Date followUpDate
    ) {
        return new Product_Offering__c(
            Master_Account__c = accountId,
            Cross_Sell_Policy__c = policyId,
            Is_it_currently_Insured__c = isInsured,
            Info_unavailable_needs_instant_quote__c = needsInstantQuote,
            Policy_Type__c = 'Motorcycle',
            Current_Premium__c = 1000,
            Current_Expiration__c = Date.today().addDays(30),
            Remarks__c = 'Test Remarks',
            Interested__c = 'Yes',
            Follow_Up_Date__c = followUpDate
        );
    }
    /**
     * @description Creates a call log record for testing
     * @param interactionId The ID of the interaction
     * @return Call_Log__c The created call log record
     */
    @TestVisible
    static Call_Log__c createCallLog(String interactionId) {
        Call_Log__c callLog = new Call_Log__c();
        callLog.Interaction_Creation_Time__c = DateTime.now();
        callLog.Interaction_Finished_Time__c = DateTime.now().addMinutes(5);
        callLog.Interaction_Id__c = interactionId;
        return callLog;
    }

    /**
     * @description Creates a product offering record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param isInsured Whether the product is insured
     * @param needsInstantQuote Whether an instant quote is needed
     * @param followUpDate The follow-up date
     * @return Product_Offering__c The created product offering record
     */
    @TestVisible
    static Product_Offering__c createProductOffering(
        Id accountId,
        Id policyId,
        String isInsured,
        Boolean needsInstantQuote,
        Date followUpDate
    ) {
        return new Product_Offering__c(
            Master_Account__c = accountId,
            Cross_Sell_Policy__c = policyId,
            Is_it_currently_Insured__c = isInsured,
            Info_unavailable_needs_instant_quote__c = needsInstantQuote,
            Policy_Type__c = 'Motorcycle',
            Current_Premium__c = 1000,
            Current_Expiration__c = Date.today().addDays(30),
            Remarks__c = 'Test Remarks',
            Interested__c = 'Yes',
            Follow_Up_Date__c = followUpDate
        );
    }
    /**
     * @description Creates a call log record for testing
     * @param interactionId The ID of the interaction
     * @return Call_Log__c The created call log record
     */
    @TestVisible
    static Call_Log__c createCallLog(String interactionId) {
        Call_Log__c callLog = new Call_Log__c();
        callLog.Interaction_Creation_Time__c = DateTime.now();
        callLog.Interaction_Finished_Time__c = DateTime.now().addMinutes(5);
        callLog.Interaction_Id__c = interactionId;
        return callLog;
    }

    /**
     * @description Creates a product offering record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param isInsured Whether the product is insured
     * @param needsInstantQuote Whether an instant quote is needed
     * @param followUpDate The follow-up date
     * @return Product_Offering__c The created product offering record
     */
    @TestVisible
    static Product_Offering__c createProductOffering(
        Id accountId,
        Id policyId,
        String isInsured,
        Boolean needsInstantQuote,
        Date followUpDate
    ) {
        return new Product_Offering__c(
            Master_Account__c = accountId,
            Cross_Sell_Policy__c = policyId,
            Is_it_currently_Insured__c = isInsured,
            Info_unavailable_needs_instant_quote__c = needsInstantQuote,
            Policy_Type__c = 'Motorcycle',
            Current_Premium__c = 1000,
            Current_Expiration__c = Date.today().addDays(30),
            Remarks__c = 'Test Remarks',
            Interested__c = 'Yes',
            Follow_Up_Date__c = followUpDate
        );
    }
    /**
     * @description Creates a call log record for testing
     * @param interactionId The ID of the interaction
     * @return Call_Log__c The created call log record
     */
    @TestVisible
    static Call_Log__c createCallLog(String interactionId) {
        Call_Log__c callLog = new Call_Log__c();
        callLog.Interaction_Creation_Time__c = DateTime.now();
        callLog.Interaction_Finished_Time__c = DateTime.now().addMinutes(5);
        callLog.Interaction_Id__c = interactionId;
        return callLog;
    }

    /**
     * @description Creates a product offering record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param isInsured Whether the product is insured
     * @param needsInstantQuote Whether an instant quote is needed
     * @param followUpDate The follow-up date
     * @return Product_Offering__c The created product offering record
     */
    @TestVisible
    static Product_Offering__c createProductOffering(
        Id accountId,
        Id policyId,
        String isInsured,
        Boolean needsInstantQuote,
        Date followUpDate
    ) {
        return new Product_Offering__c(
            Master_Account__c = accountId,
            Cross_Sell_Policy__c = policyId,
            Is_it_currently_Insured__c = isInsured,
            Info_unavailable_needs_instant_quote__c = needsInstantQuote,
            Policy_Type__c = 'Motorcycle',
            Current_Premium__c = 1000,
            Current_Expiration__c = Date.today().addDays(30),
            Remarks__c = 'Test Remarks',
            Interested__c = 'Yes',
            Follow_Up_Date__c = followUpDate
        );
    }

    /**
     * @description Creates a file record for testing
     * @param linkedEntityId The ID of the entity to link the file to
     * @return ContentDocumentLink The created file record
     */
    @TestVisible
    public static ContentDocumentLink createFile(Id linkedEntityId) {
        // Create the ContentVersion record (this uploads the file)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'test.txt', // Name of the file
            PathOnClient = 'test.txt', // File name as it would appear on the client system
            VersionData = Blob.valueOf('This is the content of the test file.') // File content as Blob
        );
        insert contentVersion;
    /**
     * @description Creates a file record for testing
     * @param linkedEntityId The ID of the entity to link the file to
     * @return ContentDocumentLink The created file record
     */
    @TestVisible
    public static ContentDocumentLink createFile(Id linkedEntityId) {
        // Create the ContentVersion record (this uploads the file)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'test.txt', // Name of the file
            PathOnClient = 'test.txt', // File name as it would appear on the client system
            VersionData = Blob.valueOf('This is the content of the test file.') // File content as Blob
        );
        insert contentVersion;
    /**
     * @description Creates a file record for testing
     * @param linkedEntityId The ID of the entity to link the file to
     * @return ContentDocumentLink The created file record
     */
    @TestVisible
    public static ContentDocumentLink createFile(Id linkedEntityId) {
        // Create the ContentVersion record (this uploads the file)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'test.txt', // Name of the file
            PathOnClient = 'test.txt', // File name as it would appear on the client system
            VersionData = Blob.valueOf('This is the content of the test file.') // File content as Blob
        );
        insert contentVersion;
    /**
     * @description Creates a file record for testing
     * @param linkedEntityId The ID of the entity to link the file to
     * @return ContentDocumentLink The created file record
     */
    @TestVisible
    public static ContentDocumentLink createFile(Id linkedEntityId) {
        // Create the ContentVersion record (this uploads the file)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'test.txt', // Name of the file
            PathOnClient = 'test.txt', // File name as it would appear on the client system
            VersionData = Blob.valueOf('This is the content of the test file.') // File content as Blob
        );
        insert contentVersion;

        // Retrieve the ContentDocumentId from the ContentVersion record
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :contentVersion.Id
            LIMIT 1
        ];
        // Retrieve the ContentDocumentId from the ContentVersion record
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :contentVersion.Id
            LIMIT 1
        ];
        // Retrieve the ContentDocumentId from the ContentVersion record
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :contentVersion.Id
            LIMIT 1
        ];
        // Retrieve the ContentDocumentId from the ContentVersion record
        ContentVersion insertedContentVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :contentVersion.Id
            LIMIT 1
        ];

        // Link the ContentDocument to a record using ContentDocumentLink
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = linkedEntityId, // Record to which the file is linked
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V' // Viewer access
        );
        return contentDocumentLink;
    }
        // Link the ContentDocument to a record using ContentDocumentLink
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = linkedEntityId, // Record to which the file is linked
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V' // Viewer access
        );
        return contentDocumentLink;
    }

    /**
     * @description Creates a payment collection pending task for testing
     * @param policyId The ID of the policy
     * @return Task The created payment collection pending task
     */
    @TestVisible
    static Task createPCPTask(Id policyId) {
        Task task = new Task();
        task.WhatId = policyId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        task.RecordTypeId = TASK_PAYMENT_COLLECTION_PENDING_RT_ID;
        return task;
    }
        // Link the ContentDocument to a record using ContentDocumentLink
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = linkedEntityId, // Record to which the file is linked
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V' // Viewer access
        );
        return contentDocumentLink;
    }

    /**
     * @description Creates a payment collection pending task for testing
     * @param policyId The ID of the policy
     * @return Task The created payment collection pending task
     */
    @TestVisible
    static Task createPCPTask(Id policyId) {
        Task task = new Task();
        task.WhatId = policyId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        task.RecordTypeId = TASK_PAYMENT_COLLECTION_PENDING_RT_ID;
        return task;
    }
        // Link the ContentDocument to a record using ContentDocumentLink
        ContentDocumentLink contentDocumentLink = new ContentDocumentLink(
            LinkedEntityId = linkedEntityId, // Record to which the file is linked
            ContentDocumentId = insertedContentVersion.ContentDocumentId,
            ShareType = 'V' // Viewer access
        );
        return contentDocumentLink;
    }

    /**
     * @description Creates a payment collection pending task for testing
     * @param policyId The ID of the policy
     * @return Task The created payment collection pending task
     */
    @TestVisible
    static Task createPCPTask(Id policyId) {
        Task task = new Task();
        task.WhatId = policyId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        task.RecordTypeId = TASK_PAYMENT_COLLECTION_PENDING_RT_ID;
        return task;
    }
    /**
     * @description Creates a payment collection pending task for testing
     * @param policyId The ID of the policy
     * @return Task The created payment collection pending task
     */
    @TestVisible
    static Task createPCPTask(Id policyId) {
        Task task = new Task();
        task.WhatId = policyId;
        task.Status = 'Not Audited';
        task.Subject = 'Test';
        task.RecordTypeId = TASK_PAYMENT_COLLECTION_PENDING_RT_ID;
        return task;
    }

    /**
     * @description Creates an accounting period record for testing
     * @return AcctSeed__Accounting_Period__c The created accounting period record
     */
    @TestVisible
    static AcctSeed__Accounting_Period__c createAccountingPeriod() {
        AcctSeed__Accounting_Period__c accountingPeriod = new AcctSeed__Accounting_Period__c();
        accountingPeriod.Name = '2024-01';
        accountingPeriod.AcctSeed__Status__c = 'Open';
        accountingPeriod.AcctSeed__Start_Date__c = Date.newInstance(2024, 1, 1);
        accountingPeriod.AcctSeed__End_Date__c = Date.newInstance(2024, 1, 30);
        return accountingPeriod;
    }
    /**
     * @description Creates an accounting period record for testing
     * @return AcctSeed__Accounting_Period__c The created accounting period record
     */
    @TestVisible
    static AcctSeed__Accounting_Period__c createAccountingPeriod() {
        AcctSeed__Accounting_Period__c accountingPeriod = new AcctSeed__Accounting_Period__c();
        accountingPeriod.Name = '2024-01';
        accountingPeriod.AcctSeed__Status__c = 'Open';
        accountingPeriod.AcctSeed__Start_Date__c = Date.newInstance(2024, 1, 1);
        accountingPeriod.AcctSeed__End_Date__c = Date.newInstance(2024, 1, 30);
        return accountingPeriod;
    }
    /**
     * @description Creates an accounting period record for testing
     * @return AcctSeed__Accounting_Period__c The created accounting period record
     */
    @TestVisible
    static AcctSeed__Accounting_Period__c createAccountingPeriod() {
        AcctSeed__Accounting_Period__c accountingPeriod = new AcctSeed__Accounting_Period__c();
        accountingPeriod.Name = '2024-01';
        accountingPeriod.AcctSeed__Status__c = 'Open';
        accountingPeriod.AcctSeed__Start_Date__c = Date.newInstance(2024, 1, 1);
        accountingPeriod.AcctSeed__End_Date__c = Date.newInstance(2024, 1, 30);
        return accountingPeriod;
    }
    /**
     * @description Creates an accounting period record for testing
     * @return AcctSeed__Accounting_Period__c The created accounting period record
     */
    @TestVisible
    static AcctSeed__Accounting_Period__c createAccountingPeriod() {
        AcctSeed__Accounting_Period__c accountingPeriod = new AcctSeed__Accounting_Period__c();
        accountingPeriod.Name = '2024-01';
        accountingPeriod.AcctSeed__Status__c = 'Open';
        accountingPeriod.AcctSeed__Start_Date__c = Date.newInstance(2024, 1, 1);
        accountingPeriod.AcctSeed__End_Date__c = Date.newInstance(2024, 1, 30);
        return accountingPeriod;
    }

    /**
     * @description Creates a billing format record for testing
     * @return AcctSeed__Billing_Format__c The created billing format record
     */
    @TestVisible
    static AcctSeed__Billing_Format__c createBillingFormat() {
        AcctSeed__Billing_Format__c billingFormat = new AcctSeed__Billing_Format__c();
        billingFormat.Name = 'Billing Activity Statement';
        billingFormat.AcctSeed__Default_Email_Template__c = 'Activity_Statement_Email_Template';
        billingFormat.AcctSeed__Visualforce_PDF_Page__c = 'BillingActivityStatementPDF';
        return billingFormat;
    }
    /**
     * @description Creates a billing format record for testing
     * @return AcctSeed__Billing_Format__c The created billing format record
     */
    @TestVisible
    static AcctSeed__Billing_Format__c createBillingFormat() {
        AcctSeed__Billing_Format__c billingFormat = new AcctSeed__Billing_Format__c();
        billingFormat.Name = 'Billing Activity Statement';
        billingFormat.AcctSeed__Default_Email_Template__c = 'Activity_Statement_Email_Template';
        billingFormat.AcctSeed__Visualforce_PDF_Page__c = 'BillingActivityStatementPDF';
        return billingFormat;
    }
    /**
     * @description Creates a billing format record for testing
     * @return AcctSeed__Billing_Format__c The created billing format record
     */
    @TestVisible
    static AcctSeed__Billing_Format__c createBillingFormat() {
        AcctSeed__Billing_Format__c billingFormat = new AcctSeed__Billing_Format__c();
        billingFormat.Name = 'Billing Activity Statement';
        billingFormat.AcctSeed__Default_Email_Template__c = 'Activity_Statement_Email_Template';
        billingFormat.AcctSeed__Visualforce_PDF_Page__c = 'BillingActivityStatementPDF';
        return billingFormat;
    }
    /**
     * @description Creates a billing format record for testing
     * @return AcctSeed__Billing_Format__c The created billing format record
     */
    @TestVisible
    static AcctSeed__Billing_Format__c createBillingFormat() {
        AcctSeed__Billing_Format__c billingFormat = new AcctSeed__Billing_Format__c();
        billingFormat.Name = 'Billing Activity Statement';
        billingFormat.AcctSeed__Default_Email_Template__c = 'Activity_Statement_Email_Template';
        billingFormat.AcctSeed__Visualforce_PDF_Page__c = 'BillingActivityStatementPDF';
        return billingFormat;
    }

    /**
     * @description Creates a bank account record for testing
     * @return AcctSeed__GL_Account__c The created bank account record
     */
    @TestVisible
    static AcctSeed__GL_Account__c createBankAccount() {
        AcctSeed__GL_Account__c bankAccount = new AcctSeed__GL_Account__c();
        bankAccount.Name = 'Test Bank Account1';
        bankAccount.AcctSeed__Type__c = 'Balance Sheet';
        bankAccount.AcctSeed__Sub_Type_1__c = 'Assets';
        bankAccount.AcctSeed__Sub_Type_2__c = 'Cash';
        bankAccount.AcctSeed__Bank__c = true;
        return bankAccount;
    }
    /**
     * @description Creates a bank account record for testing
     * @return AcctSeed__GL_Account__c The created bank account record
     */
    @TestVisible
    static AcctSeed__GL_Account__c createBankAccount() {
        AcctSeed__GL_Account__c bankAccount = new AcctSeed__GL_Account__c();
        bankAccount.Name = 'Test Bank Account1';
        bankAccount.AcctSeed__Type__c = 'Balance Sheet';
        bankAccount.AcctSeed__Sub_Type_1__c = 'Assets';
        bankAccount.AcctSeed__Sub_Type_2__c = 'Cash';
        bankAccount.AcctSeed__Bank__c = true;
        return bankAccount;
    }

    /**
     * @description Creates a ledger record for testing
     * @param billingFormat The ID of the billing format
     * @param bankAccount The ID of the bank account
     * @return AcctSeed__Ledger__c The created ledger record
     */
    @TestVisible
    static AcctSeed__Ledger__c createLedger(Id billingFormat, Id bankAccount) {
        AcctSeed__Ledger__c ledger = new AcctSeed__Ledger__c();
        ledger.Name = 'Test';
        ledger.AcctSeed__Type__c = 'Transactional';
        ledger.AcctSeed__Billing_Activity_Statement_Format__c = billingFormat;
        ledger.AcctSeed__Billing_Outstanding_Statement_Format__c = billingFormat;
        ledger.AcctSeed__Default_Bank_Account__c = bankAccount;
        ledger.AcctSeed__Default_Billing_Format__c = billingFormat;
        return ledger;
    }

    /**
     * @description Creates an accounting variable record for testing
     * @param name The name of the variable
     * @param type The type of the variable
     * @return AcctSeed__Accounting_Variable__c The created accounting variable record
     */
    @TestVisible
    static AcctSeed__Accounting_Variable__c createAccountingVariable(String name, String type) {
        AcctSeed__Accounting_Variable__c av = new AcctSeed__Accounting_Variable__c();
        av.Name = name;
        av.AcctSeed__Active__c = true;
        av.AcctSeed__Type__c = type;
        return av;
    }

    /**
     * @description Creates a billing record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param accountingPeriod The ID of the accounting period
     * @param billingFormat The ID of the billing format
     * @param ledger The ID of the ledger
     * @return AcctSeed__Billing__c The created billing record
     */
    @TestVisible
    static AcctSeed__Billing__c createBilling(
        Id accountId,
        Id policyId,
        Id accountingPeriod,
        Id billingFormat,
        Id ledger
    ) {
        AcctSeed__Billing__c billing = new AcctSeed__Billing__c();
        billing.AcctSeed__Customer__c = accountId;
        billing.VRAS__Policy__c = policyId;
        billing.AcctSeed__Accounting_Period__c = accountingPeriod;
        billing.AcctSeed__Status__c = 'Approved';
        billing.AcctSeed__Billing_Format__c = billingFormat;
        billing.AcctSeed__Ledger__c = ledger;
        return billing;
    }

    /**
     * @description Creates a payable record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param accountingPeriod The ID of the accounting period
     * @param ledger The ID of the ledger
     * @return AcctSeed__Account_Payable__c The created payable record
     */
    @TestVisible
    static AcctSeed__Account_Payable__c createPayable(Id accountId, Id policyId, Id accountingPeriod, Id ledger) {
        AcctSeed__Account_Payable__c payable = new AcctSeed__Account_Payable__c();
        payable.VRAS__Policy__c = policyId;
        payable.AcctSeed__Status__c = 'Approved';
        payable.AcctSeed__Payee_Reference__c = 'Test';
        payable.AcctSeed__Vendor__c = accountId;
        payable.AcctSeed__Accounting_Period__c = accountingPeriod;
        payable.AcctSeed__Ledger__c = ledger;
        return payable;
    }
    /**
     * @description Creates a payable record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param accountingPeriod The ID of the accounting period
     * @param ledger The ID of the ledger
     * @return AcctSeed__Account_Payable__c The created payable record
     */
    @TestVisible
    static AcctSeed__Account_Payable__c createPayable(Id accountId, Id policyId, Id accountingPeriod, Id ledger) {
        AcctSeed__Account_Payable__c payable = new AcctSeed__Account_Payable__c();
        payable.VRAS__Policy__c = policyId;
        payable.AcctSeed__Status__c = 'Approved';
        payable.AcctSeed__Payee_Reference__c = 'Test';
        payable.AcctSeed__Vendor__c = accountId;
        payable.AcctSeed__Accounting_Period__c = accountingPeriod;
        payable.AcctSeed__Ledger__c = ledger;
        return payable;
    }
    /**
     * @description Creates a payable record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param accountingPeriod The ID of the accounting period
     * @param ledger The ID of the ledger
     * @return AcctSeed__Account_Payable__c The created payable record
     */
    @TestVisible
    static AcctSeed__Account_Payable__c createPayable(Id accountId, Id policyId, Id accountingPeriod, Id ledger) {
        AcctSeed__Account_Payable__c payable = new AcctSeed__Account_Payable__c();
        payable.VRAS__Policy__c = policyId;
        payable.AcctSeed__Status__c = 'Approved';
        payable.AcctSeed__Payee_Reference__c = 'Test';
        payable.AcctSeed__Vendor__c = accountId;
        payable.AcctSeed__Accounting_Period__c = accountingPeriod;
        payable.AcctSeed__Ledger__c = ledger;
        return payable;
    }
    /**
     * @description Creates a payable record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @param accountingPeriod The ID of the accounting period
     * @param ledger The ID of the ledger
     * @return AcctSeed__Account_Payable__c The created payable record
     */
    @TestVisible
    static AcctSeed__Account_Payable__c createPayable(Id accountId, Id policyId, Id accountingPeriod, Id ledger) {
        AcctSeed__Account_Payable__c payable = new AcctSeed__Account_Payable__c();
        payable.VRAS__Policy__c = policyId;
        payable.AcctSeed__Status__c = 'Approved';
        payable.AcctSeed__Payee_Reference__c = 'Test';
        payable.AcctSeed__Vendor__c = accountId;
        payable.AcctSeed__Accounting_Period__c = accountingPeriod;
        payable.AcctSeed__Ledger__c = ledger;
        return payable;
    }

    /**
     * @description Creates a proposed carrier record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @return Proposed_Carrier__c The created proposed carrier record
     */
    @TestVisible
    static Proposed_Carrier__c createProposedCarrier(Id accountId, Id policyId) {
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Premium__c = 777;
        proposedCarrier.Policy__c = policyId;
        proposedCarrier.Carrier_Name__c = accountId;
        proposedCarrier.Status__c = 'Received from Carrier';
        return proposedCarrier;
    }
    /**
     * @description Creates a proposed carrier record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @return Proposed_Carrier__c The created proposed carrier record
     */
    @TestVisible
    static Proposed_Carrier__c createProposedCarrier(Id accountId, Id policyId) {
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Premium__c = 777;
        proposedCarrier.Policy__c = policyId;
        proposedCarrier.Carrier_Name__c = accountId;
        proposedCarrier.Status__c = 'Received from Carrier';
        return proposedCarrier;
    }
    /**
     * @description Creates a proposed carrier record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @return Proposed_Carrier__c The created proposed carrier record
     */
    @TestVisible
    static Proposed_Carrier__c createProposedCarrier(Id accountId, Id policyId) {
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Premium__c = 777;
        proposedCarrier.Policy__c = policyId;
        proposedCarrier.Carrier_Name__c = accountId;
        proposedCarrier.Status__c = 'Received from Carrier';
        return proposedCarrier;
    }
    /**
     * @description Creates a proposed carrier record for testing
     * @param accountId The ID of the account
     * @param policyId The ID of the policy
     * @return Proposed_Carrier__c The created proposed carrier record
     */
    @TestVisible
    static Proposed_Carrier__c createProposedCarrier(Id accountId, Id policyId) {
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Premium__c = 777;
        proposedCarrier.Policy__c = policyId;
        proposedCarrier.Carrier_Name__c = accountId;
        proposedCarrier.Status__c = 'Received from Carrier';
        return proposedCarrier;
    }

    /**
     * @description Creates an inbound lead form record for testing
     * @param user The user to assign as owner
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm(User user) {
        Inbound_Lead_Form__c inboundLeadForm = createInboundLeadForm();
        inboundLeadForm.OwnerId = user.Id;
        return inboundLeadForm;
    }
    /**
     * @description Creates an inbound lead form record for testing
     * @param user The user to assign as owner
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm(User user) {
        Inbound_Lead_Form__c inboundLeadForm = createInboundLeadForm();
        inboundLeadForm.OwnerId = user.Id;
        return inboundLeadForm;
    }
    /**
     * @description Creates an inbound lead form record for testing
     * @param user The user to assign as owner
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm(User user) {
        Inbound_Lead_Form__c inboundLeadForm = createInboundLeadForm();
        inboundLeadForm.OwnerId = user.Id;
        return inboundLeadForm;
    }
    /**
     * @description Creates an inbound lead form record for testing
     * @param user The user to assign as owner
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm(User user) {
        Inbound_Lead_Form__c inboundLeadForm = createInboundLeadForm();
        inboundLeadForm.OwnerId = user.Id;
        return inboundLeadForm;
    }

    /**
     * @description Creates an inbound lead form record for testing
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm() {
        Inbound_Lead_Form__c leadForm = new Inbound_Lead_Form__c();
    /**
     * @description Creates an inbound lead form record for testing
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm() {
        Inbound_Lead_Form__c leadForm = new Inbound_Lead_Form__c();
    /**
     * @description Creates an inbound lead form record for testing
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm() {
        Inbound_Lead_Form__c leadForm = new Inbound_Lead_Form__c();
    /**
     * @description Creates an inbound lead form record for testing
     * @return Inbound_Lead_Form__c The created inbound lead form record
     */
    @TestVisible
    static Inbound_Lead_Form__c createInboundLeadForm() {
        Inbound_Lead_Form__c leadForm = new Inbound_Lead_Form__c();

        leadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        leadForm.Active__c = true;
        leadForm.Source__c = 'Personal';
        leadForm.Template__c = 'Home;Auto';
        leadForm.UUID__c = 'External' + String.valueOf(Math.random());
        leadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        leadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        leadForm.Type__c = 'PERSONAL';
        leadForm.OwnerId = UserInfo.getUserId();
        leadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        leadForm.Active__c = true;
        leadForm.Source__c = 'Personal';
        leadForm.Template__c = 'Home;Auto';
        leadForm.UUID__c = 'External' + String.valueOf(Math.random());
        leadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        leadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        leadForm.Type__c = 'PERSONAL';
        leadForm.OwnerId = UserInfo.getUserId();
        leadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        leadForm.Active__c = true;
        leadForm.Source__c = 'Personal';
        leadForm.Template__c = 'Home;Auto';
        leadForm.UUID__c = 'External' + String.valueOf(Math.random());
        leadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        leadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        leadForm.Type__c = 'PERSONAL';
        leadForm.OwnerId = UserInfo.getUserId();
        leadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        leadForm.Active__c = true;
        leadForm.Source__c = 'Personal';
        leadForm.Template__c = 'Home;Auto';
        leadForm.UUID__c = 'External' + String.valueOf(Math.random());
        leadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        leadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        leadForm.Type__c = 'PERSONAL';
        leadForm.OwnerId = UserInfo.getUserId();

        return leadForm;
    }
        return leadForm;
    }

    /**
     * @description Creates a partner record for testing
     * @return Partner__c The created partner record
     */
    @TestVisible
    public static Partner__c createPartner() {
        Partner__c partner = new Partner__c(
            Name = 'UT Partner',
            Email__c = 'unitTestPartner@renegadeinsurance.com',
            Partner_Type__c = 'Contractor',
            Phone__c = '9393939393'
        );
        return partner;
    }
        return leadForm;
    }

    /**
     * @description Creates a partner record for testing
     * @return Partner__c The created partner record
     */
    @TestVisible
    public static Partner__c createPartner() {
        Partner__c partner = new Partner__c(
            Name = 'UT Partner',
            Email__c = 'unitTestPartner@renegadeinsurance.com',
            Partner_Type__c = 'Contractor',
            Phone__c = '9393939393'
        );
        return partner;
    }
        return leadForm;
    }

    /**
     * @description Creates a partner record for testing
     * @return Partner__c The created partner record
     */
    @TestVisible
    public static Partner__c createPartner() {
        Partner__c partner = new Partner__c(
            Name = 'UT Partner',
            Email__c = 'unitTestPartner@renegadeinsurance.com',
            Partner_Type__c = 'Contractor',
            Phone__c = '9393939393'
        );
        return partner;
    }
    /**
     * @description Creates a partner record for testing
     * @return Partner__c The created partner record
     */
    @TestVisible
    public static Partner__c createPartner() {
        Partner__c partner = new Partner__c(
            Name = 'UT Partner',
            Email__c = 'unitTestPartner@renegadeinsurance.com',
            Partner_Type__c = 'Contractor',
            Phone__c = '9393939393'
        );
        return partner;
    }

    /**
     * @description Creates a driver record for testing
     * @param accountId The ID of the account
     * @return Driver__c The created driver record
     */
    @TestVisible
    static Driver__c createDriver(Id accountId) {
        Driver__c driver = new Driver__c(Account__c = accountId, First_Name__c = 'Driver');
        return driver;
    }
    /**
     * @description Creates a driver record for testing
     * @param accountId The ID of the account
     * @return Driver__c The created driver record
     */
    @TestVisible
    static Driver__c createDriver(Id accountId) {
        Driver__c driver = new Driver__c(Account__c = accountId, First_Name__c = 'Driver');
        return driver;
    }
    /**
     * @description Creates a driver record for testing
     * @param accountId The ID of the account
     * @return Driver__c The created driver record
     */
    @TestVisible
    static Driver__c createDriver(Id accountId) {
        Driver__c driver = new Driver__c(Account__c = accountId, First_Name__c = 'Driver');
        return driver;
    }
    /**
     * @description Creates a driver record for testing
     * @param accountId The ID of the account
     * @return Driver__c The created driver record
     */
    @TestVisible
    static Driver__c createDriver(Id accountId) {
        Driver__c driver = new Driver__c(Account__c = accountId, First_Name__c = 'Driver');
        return driver;
    }

    /**
     * @description Creates a PL driver schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL driver schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLDriverSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c driver = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Driver_GivenName__c = 'TestFirstName',
            VRNA__Driver_Surname__c = 'TestLastName',
            PL_Driver_Assets__c = assetsId
        );
        return driver;
    }
    /**
     * @description Creates a PL driver schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL driver schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLDriverSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c driver = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Driver_GivenName__c = 'TestFirstName',
            VRNA__Driver_Surname__c = 'TestLastName',
            PL_Driver_Assets__c = assetsId
        );
        return driver;
    }
    /**
     * @description Creates a PL driver schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL driver schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLDriverSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c driver = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Driver_GivenName__c = 'TestFirstName',
            VRNA__Driver_Surname__c = 'TestLastName',
            PL_Driver_Assets__c = assetsId
        );
        return driver;
    }
    /**
     * @description Creates a PL driver schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL driver schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLDriverSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c driver = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Driver_GivenName__c = 'TestFirstName',
            VRNA__Driver_Surname__c = 'TestLastName',
            PL_Driver_Assets__c = assetsId
        );
        return driver;
    }

    /**
     * @description Creates a vehicle record for testing
     * @param accountId The ID of the account
     * @return Vehicle__c The created vehicle record
     */
    @TestVisible
    static Vehicle__c createVehicle(Id accountId) {
        Vehicle__c vehicle = new Vehicle__c(
            Multi_car_Discount__c = true,
            Year__c = '2000',
            Make__c = 'HONDA',
            Account__c = accountId
        );
        return vehicle;
    }
    /**
     * @description Creates a vehicle record for testing
     * @param accountId The ID of the account
     * @return Vehicle__c The created vehicle record
     */
    @TestVisible
    static Vehicle__c createVehicle(Id accountId) {
        Vehicle__c vehicle = new Vehicle__c(
            Multi_car_Discount__c = true,
            Year__c = '2000',
            Make__c = 'HONDA',
            Account__c = accountId
        );
        return vehicle;
    }
    /**
     * @description Creates a vehicle record for testing
     * @param accountId The ID of the account
     * @return Vehicle__c The created vehicle record
     */
    @TestVisible
    static Vehicle__c createVehicle(Id accountId) {
        Vehicle__c vehicle = new Vehicle__c(
            Multi_car_Discount__c = true,
            Year__c = '2000',
            Make__c = 'HONDA',
            Account__c = accountId
        );
        return vehicle;
    }
    /**
     * @description Creates a vehicle record for testing
     * @param accountId The ID of the account
     * @return Vehicle__c The created vehicle record
     */
    @TestVisible
    static Vehicle__c createVehicle(Id accountId) {
        Vehicle__c vehicle = new Vehicle__c(
            Multi_car_Discount__c = true,
            Year__c = '2000',
            Make__c = 'HONDA',
            Account__c = accountId
        );
        return vehicle;
    }

    /**
     * @description Creates a PL vehicle schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Vehicle__c The created PL vehicle schedule record
     */
    @TestVisible
    static VRNA__PL_Vehicle__c createPLVehicleSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyId,
            VRNA__Vehicle_ModelYear__c = '2000',
            VRNA__Vehicle_ModelName__c = 'CBZ',
            VRNA__Vehicle_ManufacturersName__c = 'HONDA',
            PL_Vehicle_Assets__c = assetsId
        );
        return vehicle;
    }
    /**
     * @description Creates a PL vehicle schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Vehicle__c The created PL vehicle schedule record
     */
    @TestVisible
    static VRNA__PL_Vehicle__c createPLVehicleSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyId,
            VRNA__Vehicle_ModelYear__c = '2000',
            VRNA__Vehicle_ModelName__c = 'CBZ',
            VRNA__Vehicle_ManufacturersName__c = 'HONDA',
            PL_Vehicle_Assets__c = assetsId
        );
        return vehicle;
    }
    /**
     * @description Creates a PL vehicle schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Vehicle__c The created PL vehicle schedule record
     */
    @TestVisible
    static VRNA__PL_Vehicle__c createPLVehicleSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyId,
            VRNA__Vehicle_ModelYear__c = '2000',
            VRNA__Vehicle_ModelName__c = 'CBZ',
            VRNA__Vehicle_ManufacturersName__c = 'HONDA',
            PL_Vehicle_Assets__c = assetsId
        );
        return vehicle;
    }
    /**
     * @description Creates a PL vehicle schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Vehicle__c The created PL vehicle schedule record
     */
    @TestVisible
    static VRNA__PL_Vehicle__c createPLVehicleSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyId,
            VRNA__Vehicle_ModelYear__c = '2000',
            VRNA__Vehicle_ModelName__c = 'CBZ',
            VRNA__Vehicle_ManufacturersName__c = 'HONDA',
            PL_Vehicle_Assets__c = assetsId
        );
        return vehicle;
    }

    /**
     * @description Creates a property record for testing
     * @param accountId The ID of the account
     * @return Property__c The created property record
     */
    @TestVisible
    static Property__c createProperty(Id accountId) {
        Property__c property = new Property__c(Account__c = accountId, Property_State__c = 'GA');
        return property;
    }
    /**
     * @description Creates a property record for testing
     * @param accountId The ID of the account
     * @return Property__c The created property record
     */
    @TestVisible
    static Property__c createProperty(Id accountId) {
        Property__c property = new Property__c(Account__c = accountId, Property_State__c = 'GA');
        return property;
    }
    /**
     * @description Creates a property record for testing
     * @param accountId The ID of the account
     * @return Property__c The created property record
     */
    @TestVisible
    static Property__c createProperty(Id accountId) {
        Property__c property = new Property__c(Account__c = accountId, Property_State__c = 'GA');
        return property;
    }
    /**
     * @description Creates a property record for testing
     * @param accountId The ID of the account
     * @return Property__c The created property record
     */
    @TestVisible
    static Property__c createProperty(Id accountId) {
        Property__c property = new Property__c(Account__c = accountId, Property_State__c = 'GA');
        return property;
    }

    /**
     * @description Creates a PL location schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL location schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLLocationSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c location = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Location_PhysicalAddress_CityName__c = 'Fitzgerald',
            VRNA__Location_PhysicalAddress_LineOne__c = '367 Junkins Avenue',
            VRNA__Location_PhysicalAddress_PostalCode__c = '31750',
            VRNA__Location_PhysicalAddress_StateOrProvince__c = 'GA',
            PL_Property_Assets__c = assetsId
        );
        return location;
    }

    /**
     * @description Creates a PL mortgagee schedule record for testing
     * @param policyId The ID of the policy
     * @param mortgagee Whether it's a mortgagee
     * @param rank The rank of the mortgagee
     * @param name The name of the mortgagee
     * @return VRNA__PL_Schedule__c The created PL mortgagee schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLMortgagee(Id policyId, Boolean mortgagee, Integer rank, String name) {
        return new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            RecordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__PL_Schedule__c', 'PL_Additional_Interest'),
            VRNA__Mortgagee__c = mortgagee,
            VRNA__Rank__c = rank,
            VRNA__Full_Name__c = name,
            VRNA__Address_Line_1__c = '123 Main St',
            VRNA__City__c = 'Austin',
            VRNA__State__c = 'TX',
            VRNA__Zip_Code__c = '73301'
        );
    }

    /**
     * @description Creates a quote LOB mapper record for testing
     * @param policyType The type of policy
     * @return Quote_Lob_Mapper__mdt The created quote LOB mapper record
     */
    /**
     * @description Creates a PL location schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL location schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLLocationSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c location = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Location_PhysicalAddress_CityName__c = 'Fitzgerald',
            VRNA__Location_PhysicalAddress_LineOne__c = '367 Junkins Avenue',
            VRNA__Location_PhysicalAddress_PostalCode__c = '31750',
            VRNA__Location_PhysicalAddress_StateOrProvince__c = 'GA',
            PL_Property_Assets__c = assetsId
        );
        return location;
    }

    /**
     * @description Creates a PL mortgagee schedule record for testing
     * @param policyId The ID of the policy
     * @param mortgagee Whether it's a mortgagee
     * @param rank The rank of the mortgagee
     * @param name The name of the mortgagee
     * @return VRNA__PL_Schedule__c The created PL mortgagee schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLMortgagee(Id policyId, Boolean mortgagee, Integer rank, String name) {
        return new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            RecordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__PL_Schedule__c', 'PL_Additional_Interest'),
            VRNA__Mortgagee__c = mortgagee,
            VRNA__Rank__c = rank,
            VRNA__Full_Name__c = name,
            VRNA__Address_Line_1__c = '123 Main St',
            VRNA__City__c = 'Austin',
            VRNA__State__c = 'TX',
            VRNA__Zip_Code__c = '73301'
        );
    }

    /**
     * @description Creates a quote LOB mapper record for testing
     * @param policyType The type of policy
     * @return Quote_Lob_Mapper__mdt The created quote LOB mapper record
     */
    /**
     * @description Creates a PL location schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL location schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLLocationSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c location = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Location_PhysicalAddress_CityName__c = 'Fitzgerald',
            VRNA__Location_PhysicalAddress_LineOne__c = '367 Junkins Avenue',
            VRNA__Location_PhysicalAddress_PostalCode__c = '31750',
            VRNA__Location_PhysicalAddress_StateOrProvince__c = 'GA',
            PL_Property_Assets__c = assetsId
        );
        return location;
    }

    /**
     * @description Creates a PL mortgagee schedule record for testing
     * @param policyId The ID of the policy
     * @param mortgagee Whether it's a mortgagee
     * @param rank The rank of the mortgagee
     * @param name The name of the mortgagee
     * @return VRNA__PL_Schedule__c The created PL mortgagee schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLMortgagee(Id policyId, Boolean mortgagee, Integer rank, String name) {
        return new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            RecordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__PL_Schedule__c', 'PL_Additional_Interest'),
            VRNA__Mortgagee__c = mortgagee,
            VRNA__Rank__c = rank,
            VRNA__Full_Name__c = name,
            VRNA__Address_Line_1__c = '123 Main St',
            VRNA__City__c = 'Austin',
            VRNA__State__c = 'TX',
            VRNA__Zip_Code__c = '73301'
        );
    }

    /**
     * @description Creates a quote LOB mapper record for testing
     * @param policyType The type of policy
     * @return Quote_Lob_Mapper__mdt The created quote LOB mapper record
     */
    /**
     * @description Creates a PL location schedule record for testing
     * @param policyId The ID of the policy
     * @param assetsId The ID of the assets
     * @return VRNA__PL_Schedule__c The created PL location schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLLocationSchedule(Id policyId, Id assetsId) {
        VRNA__PL_Schedule__c location = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            VRNA__Location_PhysicalAddress_CityName__c = 'Fitzgerald',
            VRNA__Location_PhysicalAddress_LineOne__c = '367 Junkins Avenue',
            VRNA__Location_PhysicalAddress_PostalCode__c = '31750',
            VRNA__Location_PhysicalAddress_StateOrProvince__c = 'GA',
            PL_Property_Assets__c = assetsId
        );
        return location;
    }

    /**
     * @description Creates a PL mortgagee schedule record for testing
     * @param policyId The ID of the policy
     * @param mortgagee Whether it's a mortgagee
     * @param rank The rank of the mortgagee
     * @param name The name of the mortgagee
     * @return VRNA__PL_Schedule__c The created PL mortgagee schedule record
     */
    @TestVisible
    static VRNA__PL_Schedule__c createPLMortgagee(Id policyId, Boolean mortgagee, Integer rank, String name) {
        return new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyId,
            RecordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__PL_Schedule__c', 'PL_Additional_Interest'),
            VRNA__Mortgagee__c = mortgagee,
            VRNA__Rank__c = rank,
            VRNA__Full_Name__c = name,
            VRNA__Address_Line_1__c = '123 Main St',
            VRNA__City__c = 'Austin',
            VRNA__State__c = 'TX',
            VRNA__Zip_Code__c = '73301'
        );
    }

    /**
     * @description Creates a quote LOB mapper record for testing
     * @param policyType The type of policy
     * @return Quote_Lob_Mapper__mdt The created quote LOB mapper record
     */
    @TestVisible
    public static Quote_Lob_Mapper__mdt createQuoteLobMapper(String policyType) {
        Quote_Lob_Mapper__mdt record = new Quote_Lob_Mapper__mdt();
        Map<String, String> lobMapper = new Map<String, String>{
            'Homeowners' => 'HOME',
            'Personal Auto' => 'AUTO',
            'Flood' => 'FLOOD'
        };
        record.DeveloperName = 'TEST_MAPPER';
        record.MasterLabel = 'Test Mapper';
        record.Policy_Type__c = policyType;




        if (lobMapper.containsKey(policyType)) {
            record.Line_of_Business__c = lobMapper.get(policyType);
        }
            record.Line_of_Business__c = lobMapper.get(policyType);
        }
            record.Line_of_Business__c = lobMapper.get(policyType);
        }
            record.Line_of_Business__c = lobMapper.get(policyType);
        }
        return record;
    }

    /**
     * @description Creates a question display screen record for testing
     * @param lob The line of business
     * @return Question_Display_Screen__mdt The created question display screen record
     */
    @TestVisible
    /**
     * @description Creates a question display screen record for testing
     * @param lob The line of business
     * @return Question_Display_Screen__mdt The created question display screen record
     */
    @TestVisible
    /**
     * @description Creates a question display screen record for testing
     * @param lob The line of business
     * @return Question_Display_Screen__mdt The created question display screen record
     */
    @TestVisible
    /**
     * @description Creates a question display screen record for testing
     * @param lob The line of business
     * @return Question_Display_Screen__mdt The created question display screen record
     */
    @TestVisible
    public static Question_Display_Screen__mdt createQuestionDisplayHeader(String lob) {
        Set<String> validLobs = new Set<String>{ 'HOME', 'AUTO', 'FLOOD' };
        if (!validLobs.contains(lob)) {
            return null;
        }

        Question_Display_Screen__mdt record = new Question_Display_Screen__mdt();
        Set<String> validLobs = new Set<String>{ 'HOME', 'AUTO', 'FLOOD' };
        if (!validLobs.contains(lob)) {
            return null;
        }

        Question_Display_Screen__mdt record = new Question_Display_Screen__mdt();
        Set<String> validLobs = new Set<String>{ 'HOME', 'AUTO', 'FLOOD' };
        if (!validLobs.contains(lob)) {
            return null;
        }

        Question_Display_Screen__mdt record = new Question_Display_Screen__mdt();
        Set<String> validLobs = new Set<String>{ 'HOME', 'AUTO', 'FLOOD' };
        if (!validLobs.contains(lob)) {
            return null;
        }

        Question_Display_Screen__mdt record = new Question_Display_Screen__mdt();
        record.DeveloperName = 'TEST_HEADER';
        record.MasterLabel = 'Test Header';
        record.Label = 'Test Header';
        record.Label = 'Test Header';
        record.Label = 'Test Header';
        record.Label = 'Test Header';
        record.API_Name__c = 'FIRST_HEADER';
        record.Priority__c = 1;
        record.LOB__c = lob;
        record.Quick_Quote__c = true;
        record.Priority__c = 1;
        record.LOB__c = lob;
        record.Quick_Quote__c = true;
        record.Priority__c = 1;
        record.LOB__c = lob;
        record.Quick_Quote__c = true;
        record.Priority__c = 1;
        record.LOB__c = lob;
        record.Quick_Quote__c = true;
        return record;
    }

    /**
     * @description Creates a carrier attribute record for testing
     * @param accountId The ID of the account
     * @param quotingCarrierCode The quoting carrier code
     * @param policyType The type of policy
     * @param quotingState The state for quoting
     * @return Carrier_Attribute__c The created carrier attribute record
     */

    /**
     * @description Creates a carrier attribute record for testing
     * @param accountId The ID of the account
     * @param quotingCarrierCode The quoting carrier code
     * @param policyType The type of policy
     * @param quotingState The state for quoting
     * @return Carrier_Attribute__c The created carrier attribute record
     */

    /**
     * @description Creates a carrier attribute record for testing
     * @param accountId The ID of the account
     * @param quotingCarrierCode The quoting carrier code
     * @param policyType The type of policy
     * @param quotingState The state for quoting
     * @return Carrier_Attribute__c The created carrier attribute record
     */

    /**
     * @description Creates a carrier attribute record for testing
     * @param accountId The ID of the account
     * @param quotingCarrierCode The quoting carrier code
     * @param policyType The type of policy
     * @param quotingState The state for quoting
     * @return Carrier_Attribute__c The created carrier attribute record
     */
    @TestVisible
    public static Carrier_Attribute__c createCarrierAttribute(
        Id accountId,
        String quotingCarrierCode,
        String policyType,
        String quotingState
    ) {
    public static Carrier_Attribute__c createCarrierAttribute(
        Id accountId,
        String quotingCarrierCode,
        String policyType,
        String quotingState
    ) {
    public static Carrier_Attribute__c createCarrierAttribute(
        Id accountId,
        String quotingCarrierCode,
        String policyType,
        String quotingState
    ) {
    public static Carrier_Attribute__c createCarrierAttribute(
        Id accountId,
        String quotingCarrierCode,
        String policyType,
        String quotingState
    ) {
        Carrier_Attribute__c carrierAttribute = new Carrier_Attribute__c();
        carrierAttribute.Carrier__c = accountId;
        carrierAttribute.Quoting_Carrier_Code__c = quotingCarrierCode;
        carrierAttribute.Appointed_LOBs__c = policyType;
        carrierAttribute.State__c = quotingState;
        carrierAttribute.Rater_Available__c = true;
        carrierAttribute.Additional_Qualifier_c__c = 'Personal';
        return carrierAttribute;
    }
        carrierAttribute.Quoting_Carrier_Code__c = quotingCarrierCode;
        carrierAttribute.Appointed_LOBs__c = policyType;
        carrierAttribute.State__c = quotingState;
        carrierAttribute.Rater_Available__c = true;
        carrierAttribute.Additional_Qualifier_c__c = 'Personal';
        return carrierAttribute;
    }

    /**
     * @description Creates mock field pairing data for testing
     * @param objectType The type of object
     * @return List<Field_Pairing__mdt> The created field pairing records
     */
    @TestVisible
    public static List<Field_Pairing__mdt> mockFieldPairingData(String objectType) {
        List<Field_Pairing__mdt> mockedData = new List<Field_Pairing__mdt>();
        if (objectType.equals('Driver')) {
            Field_Pairing__mdt driverFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Driver',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'First_Name__c',
                Field_2__c = 'VRNA__Driver_GivenName__c',
                Format__c = 'None'
            );
            mockedData.add(driverFieldPairing);
        } else if (objectType.equals('Vehicle')) {
            Field_Pairing__mdt vehicleFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Vehicle',
                Object_2__c = 'PL_Vehicle',
                Field_1__c = 'Make__c',
                Field_2__c = 'VRNA__Vehicle_ManufacturersName__c',
                Format__c = 'None'
            );
            mockedData.add(vehicleFieldPairing);
        } else if (objectType.equals('Property')) {
            Field_Pairing__mdt propertyFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Property',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'Property_State__c',
                Field_2__c = 'VRNA__Location_PhysicalAddress_StateOrProvince__c',
                Format__c = 'None'
            );
            mockedData.add(propertyFieldPairing);
        }
    }
        carrierAttribute.Quoting_Carrier_Code__c = quotingCarrierCode;
        carrierAttribute.Appointed_LOBs__c = policyType;
        carrierAttribute.State__c = quotingState;
        carrierAttribute.Rater_Available__c = true;
        carrierAttribute.Additional_Qualifier_c__c = 'Personal';
        return carrierAttribute;
    }

    /**
     * @description Creates mock field pairing data for testing
     * @param objectType The type of object
     * @return List<Field_Pairing__mdt> The created field pairing records
     */
    @TestVisible
    public static List<Field_Pairing__mdt> mockFieldPairingData(String objectType) {
        List<Field_Pairing__mdt> mockedData = new List<Field_Pairing__mdt>();
        if (objectType.equals('Driver')) {
            Field_Pairing__mdt driverFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Driver',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'First_Name__c',
                Field_2__c = 'VRNA__Driver_GivenName__c',
                Format__c = 'None'
            );
            mockedData.add(driverFieldPairing);
        } else if (objectType.equals('Vehicle')) {
            Field_Pairing__mdt vehicleFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Vehicle',
                Object_2__c = 'PL_Vehicle',
                Field_1__c = 'Make__c',
                Field_2__c = 'VRNA__Vehicle_ManufacturersName__c',
                Format__c = 'None'
            );
            mockedData.add(vehicleFieldPairing);
        } else if (objectType.equals('Property')) {
            Field_Pairing__mdt propertyFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Property',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'Property_State__c',
                Field_2__c = 'VRNA__Location_PhysicalAddress_StateOrProvince__c',
                Format__c = 'None'
            );
            mockedData.add(propertyFieldPairing);
        }
        carrierAttribute.Quoting_Carrier_Code__c = quotingCarrierCode;
        carrierAttribute.Appointed_LOBs__c = policyType;
        carrierAttribute.State__c = quotingState;
        carrierAttribute.Rater_Available__c = true;
        carrierAttribute.Additional_Qualifier_c__c = 'Personal';
        return carrierAttribute;
    }

    /**
     * @description Creates mock field pairing data for testing
     * @param objectType The type of object
     * @return List<Field_Pairing__mdt> The created field pairing records
     */
    @TestVisible
    public static List<Field_Pairing__mdt> mockFieldPairingData(String objectType) {
        List<Field_Pairing__mdt> mockedData = new List<Field_Pairing__mdt>();
        if (objectType.equals('Driver')) {
            Field_Pairing__mdt driverFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Driver',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'First_Name__c',
                Field_2__c = 'VRNA__Driver_GivenName__c',
                Format__c = 'None'
            );
            mockedData.add(driverFieldPairing);
        } else if (objectType.equals('Vehicle')) {
            Field_Pairing__mdt vehicleFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Vehicle',
                Object_2__c = 'PL_Vehicle',
                Field_1__c = 'Make__c',
                Field_2__c = 'VRNA__Vehicle_ManufacturersName__c',
                Format__c = 'None'
            );
            mockedData.add(vehicleFieldPairing);
        } else if (objectType.equals('Property')) {
            Field_Pairing__mdt propertyFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Property',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'Property_State__c',
                Field_2__c = 'VRNA__Location_PhysicalAddress_StateOrProvince__c',
                Format__c = 'None'
            );
            mockedData.add(propertyFieldPairing);
        }
    /**
     * @description Creates mock field pairing data for testing
     * @param objectType The type of object
     * @return List<Field_Pairing__mdt> The created field pairing records
     */
    @TestVisible
    public static List<Field_Pairing__mdt> mockFieldPairingData(String objectType) {
        List<Field_Pairing__mdt> mockedData = new List<Field_Pairing__mdt>();
        if (objectType.equals('Driver')) {
            Field_Pairing__mdt driverFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Driver',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'First_Name__c',
                Field_2__c = 'VRNA__Driver_GivenName__c',
                Format__c = 'None'
            );
            mockedData.add(driverFieldPairing);
        } else if (objectType.equals('Vehicle')) {
            Field_Pairing__mdt vehicleFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Vehicle',
                Object_2__c = 'PL_Vehicle',
                Field_1__c = 'Make__c',
                Field_2__c = 'VRNA__Vehicle_ManufacturersName__c',
                Format__c = 'None'
            );
            mockedData.add(vehicleFieldPairing);
        } else if (objectType.equals('Property')) {
            Field_Pairing__mdt propertyFieldPairing = new Field_Pairing__mdt(
                Object_1__c = 'Property',
                Object_2__c = 'PL_Schedule',
                Field_1__c = 'Property_State__c',
                Field_2__c = 'VRNA__Location_PhysicalAddress_StateOrProvince__c',
                Format__c = 'None'
            );
            mockedData.add(propertyFieldPairing);
        }

        return mockedData;
    }

    /**
     * @description Creates a document request record for testing
     * @param isFakeId Whether to set a fake ID
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest(Boolean isFakeId) {
        Document_Request__c docRequest = new Document_Request__c();
        if (isFakeId) {
            docRequest.Id = getFakeId(Document_Request__c.SObjectType);
        }
        return docRequest;
    }
        return mockedData;
    }

    /**
     * @description Creates a document request record for testing
     * @param isFakeId Whether to set a fake ID
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest(Boolean isFakeId) {
        Document_Request__c docRequest = new Document_Request__c();
        if (isFakeId) {
            docRequest.Id = getFakeId(Document_Request__c.SObjectType);
        }
        return docRequest;
    }

    /**
     * @description Creates a document request record for testing
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest() {
        Document_Request__c documentRequest = new Document_Request__c();
        documentRequest.Status__c = 'New';
        documentRequest.Type__c = 'Personal';
        documentRequest.Product_Type__c = 'AUTO';
        documentRequest.Document_Types__c = 'DRIVERS_LICENSE;POLICY_DOCUMENT';
        //documentRequest.Other_Documents__c = 'Other Doc, Birth Certificate';
        return documentRequest;
    }
        return mockedData;
    }

    /**
     * @description Creates a document request record for testing
     * @param isFakeId Whether to set a fake ID
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest(Boolean isFakeId) {
        Document_Request__c docRequest = new Document_Request__c();
        if (isFakeId) {
            docRequest.Id = getFakeId(Document_Request__c.SObjectType);
        }
        return docRequest;
    }

    /**
     * @description Creates a document request record for testing
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest() {
        Document_Request__c documentRequest = new Document_Request__c();
        documentRequest.Status__c = 'New';
        documentRequest.Type__c = 'Personal';
        documentRequest.Product_Type__c = 'AUTO';
        documentRequest.Document_Types__c = 'DRIVERS_LICENSE;POLICY_DOCUMENT';
        //documentRequest.Other_Documents__c = 'Other Doc, Birth Certificate';
        return documentRequest;
    }
        return mockedData;
    }

    /**
     * @description Creates a document request record for testing
     * @param isFakeId Whether to set a fake ID
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest(Boolean isFakeId) {
        Document_Request__c docRequest = new Document_Request__c();
        if (isFakeId) {
            docRequest.Id = getFakeId(Document_Request__c.SObjectType);
        }
        return docRequest;
    }

    /**
     * @description Creates a document request record for testing
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest() {
        Document_Request__c documentRequest = new Document_Request__c();
        documentRequest.Status__c = 'New';
        documentRequest.Type__c = 'Personal';
        documentRequest.Product_Type__c = 'AUTO';
        documentRequest.Document_Types__c = 'DRIVERS_LICENSE;POLICY_DOCUMENT';
        //documentRequest.Other_Documents__c = 'Other Doc, Birth Certificate';
        return documentRequest;
    }
    /**
     * @description Creates a document request record for testing
     * @return Document_Request__c The created document request record
     */
    @TestVisible
    static Document_Request__c createDocumentRequest() {
        Document_Request__c documentRequest = new Document_Request__c();
        documentRequest.Status__c = 'New';
        documentRequest.Type__c = 'Personal';
        documentRequest.Product_Type__c = 'AUTO';
        documentRequest.Document_Types__c = 'DRIVERS_LICENSE;POLICY_DOCUMENT';
        //documentRequest.Other_Documents__c = 'Other Doc, Birth Certificate';
        return documentRequest;
    }

    /**
     * @description Creates a content version record for testing
     * @param encImage The encoded image data
     * @param isFakeId Whether to set a fake ID
     * @return ContentVersion The created content version record
     */
    @TestVisible
    static ContentVersion createContentVersion(String encImage, Boolean isFakeId) {
        ContentVersion cVersion = new ContentVersion();
        cVersion.Title = 'Test Attachment';
        cVersion.PathOnClient = 'Test Doc' + '.' + 'PNG';
        cVersion.VersionData = EncodingUtil.base64Decode(encImage);
        if (isFakeId) {
            cVersion.Id = getFakeId(ContentVersion.SObjectType);
        }
        return cVersion;
    }
    /**
     * @description Creates a content version record for testing
     * @param encImage The encoded image data
     * @param isFakeId Whether to set a fake ID
     * @return ContentVersion The created content version record
     */
    @TestVisible
    static ContentVersion createContentVersion(String encImage, Boolean isFakeId) {
        ContentVersion cVersion = new ContentVersion();
        cVersion.Title = 'Test Attachment';
        cVersion.PathOnClient = 'Test Doc' + '.' + 'PNG';
        cVersion.VersionData = EncodingUtil.base64Decode(encImage);
        if (isFakeId) {
            cVersion.Id = getFakeId(ContentVersion.SObjectType);
        }
        return cVersion;
    }
    /**
     * @description Creates a content version record for testing
     * @param encImage The encoded image data
     * @param isFakeId Whether to set a fake ID
     * @return ContentVersion The created content version record
     */
    @TestVisible
    static ContentVersion createContentVersion(String encImage, Boolean isFakeId) {
        ContentVersion cVersion = new ContentVersion();
        cVersion.Title = 'Test Attachment';
        cVersion.PathOnClient = 'Test Doc' + '.' + 'PNG';
        cVersion.VersionData = EncodingUtil.base64Decode(encImage);
        if (isFakeId) {
            cVersion.Id = getFakeId(ContentVersion.SObjectType);
        }
        return cVersion;
    }
    /**
     * @description Creates a content version record for testing
     * @param encImage The encoded image data
     * @param isFakeId Whether to set a fake ID
     * @return ContentVersion The created content version record
     */
    @TestVisible
    static ContentVersion createContentVersion(String encImage, Boolean isFakeId) {
        ContentVersion cVersion = new ContentVersion();
        cVersion.Title = 'Test Attachment';
        cVersion.PathOnClient = 'Test Doc' + '.' + 'PNG';
        cVersion.VersionData = EncodingUtil.base64Decode(encImage);
        if (isFakeId) {
            cVersion.Id = getFakeId(ContentVersion.SObjectType);
        }
        return cVersion;
    }

    /**
     * @description Creates a content document link record for testing
     * @param linkedEntityId The ID of the linked entity
     * @param contentDocumentId The ID of the content document
     * @param isFakeId Whether to set a fake ID
     * @return ContentDocumentLink The created content document link record
     */
    @TestVisible
    static ContentDocumentLink createContentVersionLink(
        String linkedEntityId,
        String contentDocumentId,
        Boolean isFakeId
    ) {
        ContentDocumentLink conDocLink = new ContentDocumentLink();
        conDocLink.LinkedEntityId = linkedEntityId;
        conDocLink.ContentDocumentId = contentDocumentId;
        conDocLink.ShareType = 'V';
        conDocLink.Visibility = 'AllUsers';
        if (isFakeId) {
            conDocLink.id = getFakeId(ContentDocumentLink.SObjectType);
        }
        return conDocLink;
    }
    /**
     * @description Creates a content document link record for testing
     * @param linkedEntityId The ID of the linked entity
     * @param contentDocumentId The ID of the content document
     * @param isFakeId Whether to set a fake ID
     * @return ContentDocumentLink The created content document link record
     */
    @TestVisible
    static ContentDocumentLink createContentVersionLink(
        String linkedEntityId,
        String contentDocumentId,
        Boolean isFakeId
    ) {
        ContentDocumentLink conDocLink = new ContentDocumentLink();
        conDocLink.LinkedEntityId = linkedEntityId;
        conDocLink.ContentDocumentId = contentDocumentId;
        conDocLink.ShareType = 'V';
        conDocLink.Visibility = 'AllUsers';
        if (isFakeId) {
            conDocLink.id = getFakeId(ContentDocumentLink.SObjectType);
        }
        return conDocLink;
    }
    /**
     * @description Creates a content document link record for testing
     * @param linkedEntityId The ID of the linked entity
     * @param contentDocumentId The ID of the content document
     * @param isFakeId Whether to set a fake ID
     * @return ContentDocumentLink The created content document link record
     */
    @TestVisible
    static ContentDocumentLink createContentVersionLink(
        String linkedEntityId,
        String contentDocumentId,
        Boolean isFakeId
    ) {
        ContentDocumentLink conDocLink = new ContentDocumentLink();
        conDocLink.LinkedEntityId = linkedEntityId;
        conDocLink.ContentDocumentId = contentDocumentId;
        conDocLink.ShareType = 'V';
        conDocLink.Visibility = 'AllUsers';
        if (isFakeId) {
            conDocLink.id = getFakeId(ContentDocumentLink.SObjectType);
        }
        return conDocLink;
    }
    /**
     * @description Creates a content document link record for testing
     * @param linkedEntityId The ID of the linked entity
     * @param contentDocumentId The ID of the content document
     * @param isFakeId Whether to set a fake ID
     * @return ContentDocumentLink The created content document link record
     */
    @TestVisible
    static ContentDocumentLink createContentVersionLink(
        String linkedEntityId,
        String contentDocumentId,
        Boolean isFakeId
    ) {
        ContentDocumentLink conDocLink = new ContentDocumentLink();
        conDocLink.LinkedEntityId = linkedEntityId;
        conDocLink.ContentDocumentId = contentDocumentId;
        conDocLink.ShareType = 'V';
        conDocLink.Visibility = 'AllUsers';
        if (isFakeId) {
            conDocLink.id = getFakeId(ContentDocumentLink.SObjectType);
        }
        return conDocLink;
    }

    /**
     * @description Generates a fake ID for testing without eager loading child relationships
     * @param sObjectType The type of SObject
     * @return Id The generated fake ID
     */
    @TestVisible
    static Id getFakeId(Schema.SObjectType sObjectType) {
        String result = String.valueOf(counter++);
        // Get only the key prefix without loading the full describe result
        String keyPrefix = sObjectType.getDescribe().getKeyPrefix();
        return keyPrefix + '0'.repeat(12 - result.length()) + result;
    }
    /**
     * @description Generates a fake ID for testing without eager loading child relationships
     * @param sObjectType The type of SObject
     * @return Id The generated fake ID
     */
    @TestVisible
    static Id getFakeId(Schema.SObjectType sObjectType) {
        String result = String.valueOf(counter++);
        // Get only the key prefix without loading the full describe result
        String keyPrefix = sObjectType.getDescribe().getKeyPrefix();
        return keyPrefix + '0'.repeat(12 - result.length()) + result;
    }
    /**
     * @description Generates a fake ID for testing without eager loading child relationships
     * @param sObjectType The type of SObject
     * @return Id The generated fake ID
     */
    @TestVisible
    static Id getFakeId(Schema.SObjectType sObjectType) {
        String result = String.valueOf(counter++);
        // Get only the key prefix without loading the full describe result
        String keyPrefix = sObjectType.getDescribe().getKeyPrefix();
        return keyPrefix + '0'.repeat(12 - result.length()) + result;
    }
    /**
     * @description Generates a fake ID for testing without eager loading child relationships
     * @param sObjectType The type of SObject
     * @return Id The generated fake ID
     */
    @TestVisible
    static Id getFakeId(Schema.SObjectType sObjectType) {
        String result = String.valueOf(counter++);
        // Get only the key prefix without loading the full describe result
        String keyPrefix = sObjectType.getDescribe().getKeyPrefix();
        return keyPrefix + '0'.repeat(12 - result.length()) + result;
    }

    /**
     * @description Creates a contact record for testing
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContact() {
        Contact contact = new Contact();
        contact.FirstName = 'First';
        contact.LastName = 'Last';
        contact.Phone = '4443332222';
        contact.MailingStreet = '10650 Culebra Rd';
        contact.MailingCity = 'San Antonio';
        contact.MailingStateCode = 'TX';
        contact.MailingPostalCode = '1001';
        contact.MailingCountry = 'United States';
        contact.Email = 'unique@renegadeinsurance.com';
        return contact;
    }
    /**
     * @description Creates a contact record for testing
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContact() {
        Contact contact = new Contact();
        contact.FirstName = 'First';
        contact.LastName = 'Last';
        contact.Phone = '4443332222';
        contact.MailingStreet = '10650 Culebra Rd';
        contact.MailingCity = 'San Antonio';
        contact.MailingStateCode = 'TX';
        contact.MailingPostalCode = '1001';
        contact.MailingCountry = 'United States';
        contact.Email = 'unique@renegadeinsurance.com';
        return contact;
    }
    /**
     * @description Creates a contact record for testing
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContact() {
        Contact contact = new Contact();
        contact.FirstName = 'First';
        contact.LastName = 'Last';
        contact.Phone = '4443332222';
        contact.MailingStreet = '10650 Culebra Rd';
        contact.MailingCity = 'San Antonio';
        contact.MailingStateCode = 'TX';
        contact.MailingPostalCode = '1001';
        contact.MailingCountry = 'United States';
        contact.Email = 'unique@renegadeinsurance.com';
        return contact;
    }
    /**
     * @description Creates a contact record for testing
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContact() {
        Contact contact = new Contact();
        contact.FirstName = 'First';
        contact.LastName = 'Last';
        contact.Phone = '4443332222';
        contact.MailingStreet = '10650 Culebra Rd';
        contact.MailingCity = 'San Antonio';
        contact.MailingStateCode = 'TX';
        contact.MailingPostalCode = '1001';
        contact.MailingCountry = 'United States';
        contact.Email = 'unique@renegadeinsurance.com';
        return contact;
    }

    /**
     * @description Creates a contact record from an account for testing
     * @param account The account to create the contact from
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContactFromAccount(Account account) {
        Contact contact = new Contact();
        contact.AccountId = account.Id;
        contact.FirstName = account.VRNA__First_Name__c;
        contact.MiddleName = account.VRNA__Middle_Name__c;
        contact.LastName = account.VRNA__Last_Name__c;
        contact.Email = account.VRNA__Email__c;
        contact.Phone = account.Phone;
        return contact;
    }
    /**
     * @description Creates a contact record from an account for testing
     * @param account The account to create the contact from
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContactFromAccount(Account account) {
        Contact contact = new Contact();
        contact.AccountId = account.Id;
        contact.FirstName = account.VRNA__First_Name__c;
        contact.MiddleName = account.VRNA__Middle_Name__c;
        contact.LastName = account.VRNA__Last_Name__c;
        contact.Email = account.VRNA__Email__c;
        contact.Phone = account.Phone;
        return contact;
    }
    /**
     * @description Creates a contact record from an account for testing
     * @param account The account to create the contact from
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContactFromAccount(Account account) {
        Contact contact = new Contact();
        contact.AccountId = account.Id;
        contact.FirstName = account.VRNA__First_Name__c;
        contact.MiddleName = account.VRNA__Middle_Name__c;
        contact.LastName = account.VRNA__Last_Name__c;
        contact.Email = account.VRNA__Email__c;
        contact.Phone = account.Phone;
        return contact;
    }
    /**
     * @description Creates a contact record from an account for testing
     * @param account The account to create the contact from
     * @return Contact The created contact record
     */
    @TestVisible
    static Contact createContactFromAccount(Account account) {
        Contact contact = new Contact();
        contact.AccountId = account.Id;
        contact.FirstName = account.VRNA__First_Name__c;
        contact.MiddleName = account.VRNA__Middle_Name__c;
        contact.LastName = account.VRNA__Last_Name__c;
        contact.Email = account.VRNA__Email__c;
        contact.Phone = account.Phone;
        return contact;
    }

    /**
     * @description Creates a product record for testing
     * @param productCode The product code
     * @param productName The name of the product
     * @return Product2 The created product record
     */
    @TestVisible
    static Product2 createProduct(String productCode, String productName) {
        Product2 product = new Product2();
        product.ProductCode = productCode;
        product.Name = productName;
        return product;
    }
    /**
     * @description Creates a product record for testing
     * @param productCode The product code
     * @param productName The name of the product
     * @return Product2 The created product record
     */
    @TestVisible
    static Product2 createProduct(String productCode, String productName) {
        Product2 product = new Product2();
        product.ProductCode = productCode;
        product.Name = productName;
        return product;
    }

    /**
     * @description Creates a quote request record for testing
     * @return Quote_Request__c The created quote request record
     */
    @TestVisible
    static Quote_Request__c createQuoteRequest() {
        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Transaction_Id__c = 'Trans12345';
        return quoteRequest;
    }

    /**
     * @description Creates a carrier attribute DTO for testing
     * @return RI_RNQ_CarrierAttributeDto The created carrier attribute DTO
     */
    @TestVisible
    static RI_RNQ_CarrierAttributeDto createCarrierAttributeDto() {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = 'GA';
        dto.policyType = 'Homeowners';
        dto.policyDepartment = 'Personal';
        dto.raterAvailable = true;
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates a quote request DTO for testing
     * @param policy The policy to create the DTO from
     * @return RI_RNQ_QuoteRequestDto The created quote request DTO
     */
    @TestVisible
    static RI_RNQ_QuoteRequestDto createQuoteRequestDto(VRNA__Policy__c policy) {
        RI_RNQ_QuoteRequestDto dto = new RI_RNQ_QuoteRequestDto();
        dto.department = 'Personal';
        dto.policyId = policy.Id;
        dto.policyType = policy.VRNA__Policy_Type__c;
        dto.quotingState = 'GA';
        dto.quickQuote = true;
        dto.lobType = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policy.VRNA__Policy_Type__c);
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates an appointment request DTO for testing
     * @param carrierName The name of the carrier
     * @return RI_RNQ_RequestObjectDto The created appointment request DTO
     */
    @TestVisible
    static RI_RNQ_RequestObjectDto createAppointmentRequestDto(String carrierName) {
        RI_RNQ_RequestObjectDto dto = new RI_RNQ_RequestObjectDto();
        dto.carrierName = carrierName;
        dto.whyDoYouNeedThisCarrier = 'test';
        dto.typeOfTargetClient = 'test';
        dto.targetingAnySpecificArea = 'test';
        dto.stateAppliedFor = 'GA';
        dto.policyType = 'Homeowners';
        return dto;
    }

    /**
     * @description Creates a carrier appointment request record for testing
     * @param state The state for the request
     * @param policyType The type of policy
     * @param carrierName The name of the carrier
     * @param agent The agent for the request
     * @return Request__c The created carrier appointment request record
     */
    @TestVisible
    static Request__c createCarrierAppointmentRequest(
        String state,
        String policyType,
        String carrierName,
        String agent
    ) {
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;

        Carrier_Code__c carrierCode = createCarrierCode(carrierName, agency.Id);
        insert carrierCode;

        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.State_Applied_For__c = state;
        request.Target_LOB__c = policyType;
        request.Carrier_Name__c = carrierName; // Carrier Account Id
        request.Agent__c = agent; //Employee Acccount Id
        request.Carrier_Appointment_Status__c = 'Not Started';
        request.Carrier_Code__c = carrierCode.Id;
        return request;
    }

    /**
     * @description Creates a permission set assignment record for testing
     * @param assigneeId The ID of the assignee
     * @param permissionSetId The ID of the permission set
     * @return PermissionSetAssignment The created permission set assignment record
     */
    @TestVisible
    static PermissionSetAssignment createPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        PermissionSetAssignment psa = new PermissionSetAssignment();
        psa.AssigneeId = assigneeId;
        psa.PermissionSetId = permissionSetId;
        return psa;
    }

    /**
     * @description Creates a mock Google details response for testing
     * @return RI_GoogleApiResponseClasses.GoogleDetailsResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GoogleDetailsResponse getMockedDetailsResponse() {
        RI_GoogleApiResponseClasses.AddressComponent postalCode = new RI_GoogleApiResponseClasses.AddressComponent();
        postalCode.types = new List<String>{ 'postal_code' };
        postalCode.long_name = '00100';
    /**
     * @description Creates a carrier attribute DTO for testing
     * @return RI_RNQ_CarrierAttributeDto The created carrier attribute DTO
     */
    @TestVisible
    static RI_RNQ_CarrierAttributeDto createCarrierAttributeDto() {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = 'GA';
        dto.policyType = 'Homeowners';
        dto.policyDepartment = 'Personal';
        dto.raterAvailable = true;
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates a quote request DTO for testing
     * @param policy The policy to create the DTO from
     * @return RI_RNQ_QuoteRequestDto The created quote request DTO
     */
    @TestVisible
    static RI_RNQ_QuoteRequestDto createQuoteRequestDto(VRNA__Policy__c policy) {
        RI_RNQ_QuoteRequestDto dto = new RI_RNQ_QuoteRequestDto();
        dto.department = 'Personal';
        dto.policyId = policy.Id;
        dto.policyType = policy.VRNA__Policy_Type__c;
        dto.quotingState = 'GA';
        dto.quickQuote = true;
        dto.lobType = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policy.VRNA__Policy_Type__c);
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates an appointment request DTO for testing
     * @param carrierName The name of the carrier
     * @return RI_RNQ_RequestObjectDto The created appointment request DTO
     */
    @TestVisible
    static RI_RNQ_RequestObjectDto createAppointmentRequestDto(String carrierName) {
        RI_RNQ_RequestObjectDto dto = new RI_RNQ_RequestObjectDto();
        dto.carrierName = carrierName;
        dto.whyDoYouNeedThisCarrier = 'test';
        dto.typeOfTargetClient = 'test';
        dto.targetingAnySpecificArea = 'test';
        dto.stateAppliedFor = 'GA';
        dto.policyType = 'Homeowners';
        return dto;
    }

    /**
     * @description Creates a carrier appointment request record for testing
     * @param state The state for the request
     * @param policyType The type of policy
     * @param carrierName The name of the carrier
     * @param agent The agent for the request
     * @return Request__c The created carrier appointment request record
     */
    @TestVisible
    static Request__c createCarrierAppointmentRequest(
        String state,
        String policyType,
        String carrierName,
        String agent
    ) {
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;

        Carrier_Code__c carrierCode = createCarrierCode(carrierName, agency.Id);
        insert carrierCode;

        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.State_Applied_For__c = state;
        request.Target_LOB__c = policyType;
        request.Carrier_Name__c = carrierName; // Carrier Account Id
        request.Agent__c = agent; //Employee Acccount Id
        request.Carrier_Appointment_Status__c = 'Not Started';
        request.Carrier_Code__c = carrierCode.Id;
        return request;
    }

    /**
     * @description Creates a permission set assignment record for testing
     * @param assigneeId The ID of the assignee
     * @param permissionSetId The ID of the permission set
     * @return PermissionSetAssignment The created permission set assignment record
     */
    @TestVisible
    static PermissionSetAssignment createPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        PermissionSetAssignment psa = new PermissionSetAssignment();
        psa.AssigneeId = assigneeId;
        psa.PermissionSetId = permissionSetId;
        return psa;
    }

    /**
     * @description Creates a mock Google details response for testing
     * @return RI_GoogleApiResponseClasses.GoogleDetailsResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GoogleDetailsResponse getMockedDetailsResponse() {
        RI_GoogleApiResponseClasses.AddressComponent postalCode = new RI_GoogleApiResponseClasses.AddressComponent();
        postalCode.types = new List<String>{ 'postal_code' };
        postalCode.long_name = '00100';
    /**
     * @description Creates a carrier attribute DTO for testing
     * @return RI_RNQ_CarrierAttributeDto The created carrier attribute DTO
     */
    @TestVisible
    static RI_RNQ_CarrierAttributeDto createCarrierAttributeDto() {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = 'GA';
        dto.policyType = 'Homeowners';
        dto.policyDepartment = 'Personal';
        dto.raterAvailable = true;
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates a quote request DTO for testing
     * @param policy The policy to create the DTO from
     * @return RI_RNQ_QuoteRequestDto The created quote request DTO
     */
    @TestVisible
    static RI_RNQ_QuoteRequestDto createQuoteRequestDto(VRNA__Policy__c policy) {
        RI_RNQ_QuoteRequestDto dto = new RI_RNQ_QuoteRequestDto();
        dto.department = 'Personal';
        dto.policyId = policy.Id;
        dto.policyType = policy.VRNA__Policy_Type__c;
        dto.quotingState = 'GA';
        dto.quickQuote = true;
        dto.lobType = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policy.VRNA__Policy_Type__c);
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates an appointment request DTO for testing
     * @param carrierName The name of the carrier
     * @return RI_RNQ_RequestObjectDto The created appointment request DTO
     */
    @TestVisible
    static RI_RNQ_RequestObjectDto createAppointmentRequestDto(String carrierName) {
        RI_RNQ_RequestObjectDto dto = new RI_RNQ_RequestObjectDto();
        dto.carrierName = carrierName;
        dto.whyDoYouNeedThisCarrier = 'test';
        dto.typeOfTargetClient = 'test';
        dto.targetingAnySpecificArea = 'test';
        dto.stateAppliedFor = 'GA';
        dto.policyType = 'Homeowners';
        return dto;
    }

    /**
     * @description Creates a carrier appointment request record for testing
     * @param state The state for the request
     * @param policyType The type of policy
     * @param carrierName The name of the carrier
     * @param agent The agent for the request
     * @return Request__c The created carrier appointment request record
     */
    @TestVisible
    static Request__c createCarrierAppointmentRequest(
        String state,
        String policyType,
        String carrierName,
        String agent
    ) {
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;

        Carrier_Code__c carrierCode = createCarrierCode(carrierName, agency.Id);
        insert carrierCode;

        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.State_Applied_For__c = state;
        request.Target_LOB__c = policyType;
        request.Carrier_Name__c = carrierName; // Carrier Account Id
        request.Agent__c = agent; //Employee Acccount Id
        request.Carrier_Appointment_Status__c = 'Not Started';
        request.Carrier_Code__c = carrierCode.Id;
        return request;
    }

    /**
     * @description Creates a permission set assignment record for testing
     * @param assigneeId The ID of the assignee
     * @param permissionSetId The ID of the permission set
     * @return PermissionSetAssignment The created permission set assignment record
     */
    @TestVisible
    static PermissionSetAssignment createPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        PermissionSetAssignment psa = new PermissionSetAssignment();
        psa.AssigneeId = assigneeId;
        psa.PermissionSetId = permissionSetId;
        return psa;
    }

    /**
     * @description Creates a mock Google details response for testing
     * @return RI_GoogleApiResponseClasses.GoogleDetailsResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GoogleDetailsResponse getMockedDetailsResponse() {
        RI_GoogleApiResponseClasses.AddressComponent postalCode = new RI_GoogleApiResponseClasses.AddressComponent();
        postalCode.types = new List<String>{ 'postal_code' };
        postalCode.long_name = '00100';
    /**
     * @description Creates a carrier attribute DTO for testing
     * @return RI_RNQ_CarrierAttributeDto The created carrier attribute DTO
     */
    @TestVisible
    static RI_RNQ_CarrierAttributeDto createCarrierAttributeDto() {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = 'GA';
        dto.policyType = 'Homeowners';
        dto.policyDepartment = 'Personal';
        dto.raterAvailable = true;
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates a quote request DTO for testing
     * @param policy The policy to create the DTO from
     * @return RI_RNQ_QuoteRequestDto The created quote request DTO
     */
    @TestVisible
    static RI_RNQ_QuoteRequestDto createQuoteRequestDto(VRNA__Policy__c policy) {
        RI_RNQ_QuoteRequestDto dto = new RI_RNQ_QuoteRequestDto();
        dto.department = 'Personal';
        dto.policyId = policy.Id;
        dto.policyType = policy.VRNA__Policy_Type__c;
        dto.quotingState = 'GA';
        dto.quickQuote = true;
        dto.lobType = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policy.VRNA__Policy_Type__c);
        dto.carrierCodes = new List<String>{ 'SAFECO', 'TRAVELERS' };
        return dto;
    }

    /**
     * @description Creates an appointment request DTO for testing
     * @param carrierName The name of the carrier
     * @return RI_RNQ_RequestObjectDto The created appointment request DTO
     */
    @TestVisible
    static RI_RNQ_RequestObjectDto createAppointmentRequestDto(String carrierName) {
        RI_RNQ_RequestObjectDto dto = new RI_RNQ_RequestObjectDto();
        dto.carrierName = carrierName;
        dto.whyDoYouNeedThisCarrier = 'test';
        dto.typeOfTargetClient = 'test';
        dto.targetingAnySpecificArea = 'test';
        dto.stateAppliedFor = 'GA';
        dto.policyType = 'Homeowners';
        return dto;
    }

    /**
     * @description Creates a carrier appointment request record for testing
     * @param state The state for the request
     * @param policyType The type of policy
     * @param carrierName The name of the carrier
     * @param agent The agent for the request
     * @return Request__c The created carrier appointment request record
     */
    @TestVisible
    static Request__c createCarrierAppointmentRequest(
        String state,
        String policyType,
        String carrierName,
        String agent
    ) {
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        insert agency;

        Carrier_Code__c carrierCode = createCarrierCode(carrierName, agency.Id);
        insert carrierCode;

        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.State_Applied_For__c = state;
        request.Target_LOB__c = policyType;
        request.Carrier_Name__c = carrierName; // Carrier Account Id
        request.Agent__c = agent; //Employee Acccount Id
        request.Carrier_Appointment_Status__c = 'Not Started';
        request.Carrier_Code__c = carrierCode.Id;
        return request;
    }

    /**
     * @description Creates a permission set assignment record for testing
     * @param assigneeId The ID of the assignee
     * @param permissionSetId The ID of the permission set
     * @return PermissionSetAssignment The created permission set assignment record
     */
    @TestVisible
    static PermissionSetAssignment createPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        PermissionSetAssignment psa = new PermissionSetAssignment();
        psa.AssigneeId = assigneeId;
        psa.PermissionSetId = permissionSetId;
        return psa;
    }

    /**
     * @description Creates a mock Google details response for testing
     * @return RI_GoogleApiResponseClasses.GoogleDetailsResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GoogleDetailsResponse getMockedDetailsResponse() {
        RI_GoogleApiResponseClasses.AddressComponent postalCode = new RI_GoogleApiResponseClasses.AddressComponent();
        postalCode.types = new List<String>{ 'postal_code' };
        postalCode.long_name = '00100';

        RI_GoogleApiResponseClasses.AddressComponent country = new RI_GoogleApiResponseClasses.AddressComponent();
        country.types = new List<String>{ 'country' };
        country.short_name = 'USA';
        RI_GoogleApiResponseClasses.AddressComponent country = new RI_GoogleApiResponseClasses.AddressComponent();
        country.types = new List<String>{ 'country' };
        country.short_name = 'USA';
        RI_GoogleApiResponseClasses.AddressComponent country = new RI_GoogleApiResponseClasses.AddressComponent();
        country.types = new List<String>{ 'country' };
        country.short_name = 'USA';
        RI_GoogleApiResponseClasses.AddressComponent country = new RI_GoogleApiResponseClasses.AddressComponent();
        country.types = new List<String>{ 'country' };
        country.short_name = 'USA';

        RI_GoogleApiResponseClasses.AddressComponent stateCode = new RI_GoogleApiResponseClasses.AddressComponent();
        stateCode.types = new List<String>{ 'administrative_area_level_1' };
        stateCode.short_name = 'GA';
        RI_GoogleApiResponseClasses.AddressComponent stateCode = new RI_GoogleApiResponseClasses.AddressComponent();
        stateCode.types = new List<String>{ 'administrative_area_level_1' };
        stateCode.short_name = 'GA';
        RI_GoogleApiResponseClasses.AddressComponent stateCode = new RI_GoogleApiResponseClasses.AddressComponent();
        stateCode.types = new List<String>{ 'administrative_area_level_1' };
        stateCode.short_name = 'GA';
        RI_GoogleApiResponseClasses.AddressComponent stateCode = new RI_GoogleApiResponseClasses.AddressComponent();
        stateCode.types = new List<String>{ 'administrative_area_level_1' };
        stateCode.short_name = 'GA';

        RI_GoogleApiResponseClasses.AddressComponent county = new RI_GoogleApiResponseClasses.AddressComponent();
        county.types = new List<String>{ 'administrative_area_level_2' };
        county.long_name = 'DANGEROUS Galli';
        RI_GoogleApiResponseClasses.AddressComponent county = new RI_GoogleApiResponseClasses.AddressComponent();
        county.types = new List<String>{ 'administrative_area_level_2' };
        county.long_name = 'DANGEROUS Galli';
        RI_GoogleApiResponseClasses.AddressComponent county = new RI_GoogleApiResponseClasses.AddressComponent();
        county.types = new List<String>{ 'administrative_area_level_2' };
        county.long_name = 'DANGEROUS Galli';
        RI_GoogleApiResponseClasses.AddressComponent county = new RI_GoogleApiResponseClasses.AddressComponent();
        county.types = new List<String>{ 'administrative_area_level_2' };
        county.long_name = 'DANGEROUS Galli';

        RI_GoogleApiResponseClasses.AddressComponent city = new RI_GoogleApiResponseClasses.AddressComponent();
        city.types = new List<String>{ 'locality' };
        city.long_name = 'Famous';
        RI_GoogleApiResponseClasses.AddressComponent city = new RI_GoogleApiResponseClasses.AddressComponent();
        city.types = new List<String>{ 'locality' };
        city.long_name = 'Famous';
        RI_GoogleApiResponseClasses.AddressComponent city = new RI_GoogleApiResponseClasses.AddressComponent();
        city.types = new List<String>{ 'locality' };
        city.long_name = 'Famous';
        RI_GoogleApiResponseClasses.AddressComponent city = new RI_GoogleApiResponseClasses.AddressComponent();
        city.types = new List<String>{ 'locality' };
        city.long_name = 'Famous';

        RI_GoogleApiResponseClasses.AddressComponent streetNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        streetNumber.types = new List<String>{ 'street_number' };
        streetNumber.long_name = '010';
        RI_GoogleApiResponseClasses.AddressComponent streetNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        streetNumber.types = new List<String>{ 'street_number' };
        streetNumber.long_name = '010';
        RI_GoogleApiResponseClasses.AddressComponent streetNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        streetNumber.types = new List<String>{ 'street_number' };
        streetNumber.long_name = '010';
        RI_GoogleApiResponseClasses.AddressComponent streetNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        streetNumber.types = new List<String>{ 'street_number' };
        streetNumber.long_name = '010';

        RI_GoogleApiResponseClasses.AddressComponent aptNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        aptNumber.types = new List<String>{ 'subpremise' };
        aptNumber.long_name = '420';
        RI_GoogleApiResponseClasses.AddressComponent aptNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        aptNumber.types = new List<String>{ 'subpremise' };
        aptNumber.long_name = '420';
        RI_GoogleApiResponseClasses.AddressComponent aptNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        aptNumber.types = new List<String>{ 'subpremise' };
        aptNumber.long_name = '420';
        RI_GoogleApiResponseClasses.AddressComponent aptNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        aptNumber.types = new List<String>{ 'subpremise' };
        aptNumber.long_name = '420';

        List<RI_GoogleApiResponseClasses.AddressComponent> addressComponents = new List<RI_GoogleApiResponseClasses.AddressComponent>();
        addressComponents.add(postalCode);
        addressComponents.add(country);
        addressComponents.add(stateCode);
        addressComponents.add(county);
        addressComponents.add(city);
        addressComponents.add(streetNumber);
        addressComponents.add(aptNumber);
        List<RI_GoogleApiResponseClasses.AddressComponent> addressComponents = new List<RI_GoogleApiResponseClasses.AddressComponent>();
        addressComponents.add(postalCode);
        addressComponents.add(country);
        addressComponents.add(stateCode);
        addressComponents.add(county);
        addressComponents.add(city);
        addressComponents.add(streetNumber);
        addressComponents.add(aptNumber);
        List<RI_GoogleApiResponseClasses.AddressComponent> addressComponents = new List<RI_GoogleApiResponseClasses.AddressComponent>();
        addressComponents.add(postalCode);
        addressComponents.add(country);
        addressComponents.add(stateCode);
        addressComponents.add(county);
        addressComponents.add(city);
        addressComponents.add(streetNumber);
        addressComponents.add(aptNumber);
        List<RI_GoogleApiResponseClasses.AddressComponent> addressComponents = new List<RI_GoogleApiResponseClasses.AddressComponent>();
        addressComponents.add(postalCode);
        addressComponents.add(country);
        addressComponents.add(stateCode);
        addressComponents.add(county);
        addressComponents.add(city);
        addressComponents.add(streetNumber);
        addressComponents.add(aptNumber);

        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = new RI_GoogleApiResponseClasses.GoogleDetailsResponse();
        response.result = new RI_GoogleApiResponseClasses.ResultObj();
        response.result.address_components = addressComponents;
        response.result.geometry = new RI_GoogleApiResponseClasses.Geometry();
        response.result.geometry.location = new RI_GoogleApiResponseClasses.Location();
        response.result.geometry.location.lat = 0.0;
        response.result.geometry.location.lng = 0.0;
        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = new RI_GoogleApiResponseClasses.GoogleDetailsResponse();
        response.result = new RI_GoogleApiResponseClasses.ResultObj();
        response.result.address_components = addressComponents;
        response.result.geometry = new RI_GoogleApiResponseClasses.Geometry();
        response.result.geometry.location = new RI_GoogleApiResponseClasses.Location();
        response.result.geometry.location.lat = 0.0;
        response.result.geometry.location.lng = 0.0;
        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = new RI_GoogleApiResponseClasses.GoogleDetailsResponse();
        response.result = new RI_GoogleApiResponseClasses.ResultObj();
        response.result.address_components = addressComponents;
        response.result.geometry = new RI_GoogleApiResponseClasses.Geometry();
        response.result.geometry.location = new RI_GoogleApiResponseClasses.Location();
        response.result.geometry.location.lat = 0.0;
        response.result.geometry.location.lng = 0.0;
        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = new RI_GoogleApiResponseClasses.GoogleDetailsResponse();
        response.result = new RI_GoogleApiResponseClasses.ResultObj();
        response.result.address_components = addressComponents;
        response.result.geometry = new RI_GoogleApiResponseClasses.Geometry();
        response.result.geometry.location = new RI_GoogleApiResponseClasses.Location();
        response.result.geometry.location.lat = 0.0;
        response.result.geometry.location.lng = 0.0;

        return response;
    }
        return response;
    }

    /**
     * @description Creates a mock Google places response for testing
     * @return RI_GoogleApiResponseClasses.GooglePlacesResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GooglePlacesResponse getMockedPlacesResponse() {
        RI_GoogleApiResponseClasses.GooglePlacesResponse response = new RI_GoogleApiResponseClasses.GooglePlacesResponse();
        return response;
    }

    /**
     * @description Creates a mock Google places response for testing
     * @return RI_GoogleApiResponseClasses.GooglePlacesResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GooglePlacesResponse getMockedPlacesResponse() {
        RI_GoogleApiResponseClasses.GooglePlacesResponse response = new RI_GoogleApiResponseClasses.GooglePlacesResponse();
        return response;
    }

    /**
     * @description Creates a mock Google places response for testing
     * @return RI_GoogleApiResponseClasses.GooglePlacesResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GooglePlacesResponse getMockedPlacesResponse() {
        RI_GoogleApiResponseClasses.GooglePlacesResponse response = new RI_GoogleApiResponseClasses.GooglePlacesResponse();
    /**
     * @description Creates a mock Google places response for testing
     * @return RI_GoogleApiResponseClasses.GooglePlacesResponse The created mock response
     */
    @TestVisible
    static RI_GoogleApiResponseClasses.GooglePlacesResponse getMockedPlacesResponse() {
        RI_GoogleApiResponseClasses.GooglePlacesResponse response = new RI_GoogleApiResponseClasses.GooglePlacesResponse();

        RI_GoogleApiResponseClasses.Candidate candidate = new RI_GoogleApiResponseClasses.Candidate();
        candidate.formatted_address = 'Atlanta, GA';
        candidate.place_id = 'ChIJjQmTaV0E9YgRC2MLmS_e_mY';
        candidate.name = 'Atlanta';
        RI_GoogleApiResponseClasses.Candidate candidate = new RI_GoogleApiResponseClasses.Candidate();
        candidate.formatted_address = 'Atlanta, GA';
        candidate.place_id = 'ChIJjQmTaV0E9YgRC2MLmS_e_mY';
        candidate.name = 'Atlanta';
        RI_GoogleApiResponseClasses.Candidate candidate = new RI_GoogleApiResponseClasses.Candidate();
        candidate.formatted_address = 'Atlanta, GA';
        candidate.place_id = 'ChIJjQmTaV0E9YgRC2MLmS_e_mY';
        candidate.name = 'Atlanta';
        RI_GoogleApiResponseClasses.Candidate candidate = new RI_GoogleApiResponseClasses.Candidate();
        candidate.formatted_address = 'Atlanta, GA';
        candidate.place_id = 'ChIJjQmTaV0E9YgRC2MLmS_e_mY';
        candidate.name = 'Atlanta';

        response.results = new List<RI_GoogleApiResponseClasses.Candidate>{ candidate };
        response.results = new List<RI_GoogleApiResponseClasses.Candidate>{ candidate };
        response.results = new List<RI_GoogleApiResponseClasses.Candidate>{ candidate };
        response.results = new List<RI_GoogleApiResponseClasses.Candidate>{ candidate };

        response.status = 'OK';
        response.status = 'OK';
        response.status = 'OK';
        response.status = 'OK';

        return response;
    }
        return response;
    }

    /**
     * @description Generates quote field definition objects for testing
     * @param objectType The type of object
     * @return List<Quote_Field_Definition__mdt> The created quote field definition records
     */
    @TestVisible
    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(String objectType) {
        if (objectType.contains('Driver__c')) {
            Quote_Field_Definition__mdt qfd3 = new Quote_Field_Definition__mdt();
            qfd3.Question_Id__c = 'SAGEPL0108';
            qfd3.SF_Field__c = 'Date_of_Birth__c';
            qfd3.sObject_Source__c = 'Driver__c';
            qfd3.Quote_Type__c = 'AUTO';
            qfd3.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd4 = new Quote_Field_Definition__mdt();
            qfd4.Question_Id__c = 'SAGE_PLAUTO_00010';
            qfd4.SF_Field__c = 'First_Name__c';
            qfd4.sObject_Source__c = 'Driver__c';
            qfd4.Quote_Type__c = 'AUTO';
            qfd4.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd5 = new Quote_Field_Definition__mdt();
            qfd5.Question_Id__c = 'SAGEPL0044';
            qfd5.SF_Field__c = 'Good_Driver__c';
            qfd5.sObject_Source__c = 'Driver__c';
            qfd5.Quote_Type__c = 'AUTO';
            qfd5.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd6 = new Quote_Field_Definition__mdt();
            qfd6.Question_Id__c = 'SAGE_PLAUTO_00012';
            qfd6.SF_Field__c = 'Last_Name__c';
            qfd6.sObject_Source__c = 'Driver__c';
            qfd6.Quote_Type__c = 'AUTO';
            qfd6.Category__c = 'Driver';
            return new List<Quote_Field_Definition__mdt>{ qfd3, qfd4, qfd5, qfd6 };
        } else if (objectType.contains('Vehicle__c')) {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'Annual_Mileage__c';
            qfd.sObject_Source__c = 'Vehicle__c';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Vehicle';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'Anti_Lock_Brakes__c';
            qfd2.sObject_Source__c = 'Vehicle__c';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Vehicle';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        } else if (objectType == 'Contact') {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'FirstName';
            qfd.sObject_Source__c = 'Contact';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Parties';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'LastName';
            qfd2.sObject_Source__c = 'Contact';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Parties';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        }
        return new List<Quote_Field_Definition__mdt>();
    }
        return response;
    }

    /**
     * @description Generates quote field definition objects for testing
     * @param objectType The type of object
     * @return List<Quote_Field_Definition__mdt> The created quote field definition records
     */
    @TestVisible
    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(String objectType) {
        if (objectType.contains('Driver__c')) {
            Quote_Field_Definition__mdt qfd3 = new Quote_Field_Definition__mdt();
            qfd3.Question_Id__c = 'SAGEPL0108';
            qfd3.SF_Field__c = 'Date_of_Birth__c';
            qfd3.sObject_Source__c = 'Driver__c';
            qfd3.Quote_Type__c = 'AUTO';
            qfd3.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd4 = new Quote_Field_Definition__mdt();
            qfd4.Question_Id__c = 'SAGE_PLAUTO_00010';
            qfd4.SF_Field__c = 'First_Name__c';
            qfd4.sObject_Source__c = 'Driver__c';
            qfd4.Quote_Type__c = 'AUTO';
            qfd4.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd5 = new Quote_Field_Definition__mdt();
            qfd5.Question_Id__c = 'SAGEPL0044';
            qfd5.SF_Field__c = 'Good_Driver__c';
            qfd5.sObject_Source__c = 'Driver__c';
            qfd5.Quote_Type__c = 'AUTO';
            qfd5.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd6 = new Quote_Field_Definition__mdt();
            qfd6.Question_Id__c = 'SAGE_PLAUTO_00012';
            qfd6.SF_Field__c = 'Last_Name__c';
            qfd6.sObject_Source__c = 'Driver__c';
            qfd6.Quote_Type__c = 'AUTO';
            qfd6.Category__c = 'Driver';
            return new List<Quote_Field_Definition__mdt>{ qfd3, qfd4, qfd5, qfd6 };
        } else if (objectType.contains('Vehicle__c')) {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'Annual_Mileage__c';
            qfd.sObject_Source__c = 'Vehicle__c';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Vehicle';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'Anti_Lock_Brakes__c';
            qfd2.sObject_Source__c = 'Vehicle__c';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Vehicle';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        } else if (objectType == 'Contact') {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'FirstName';
            qfd.sObject_Source__c = 'Contact';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Parties';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'LastName';
            qfd2.sObject_Source__c = 'Contact';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Parties';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        }
        return new List<Quote_Field_Definition__mdt>();
    }
        return response;
    }

    /**
     * @description Generates quote field definition objects for testing
     * @param objectType The type of object
     * @return List<Quote_Field_Definition__mdt> The created quote field definition records
     */
    @TestVisible
    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(String objectType) {
        if (objectType.contains('Driver__c')) {
            Quote_Field_Definition__mdt qfd3 = new Quote_Field_Definition__mdt();
            qfd3.Question_Id__c = 'SAGEPL0108';
            qfd3.SF_Field__c = 'Date_of_Birth__c';
            qfd3.sObject_Source__c = 'Driver__c';
            qfd3.Quote_Type__c = 'AUTO';
            qfd3.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd4 = new Quote_Field_Definition__mdt();
            qfd4.Question_Id__c = 'SAGE_PLAUTO_00010';
            qfd4.SF_Field__c = 'First_Name__c';
            qfd4.sObject_Source__c = 'Driver__c';
            qfd4.Quote_Type__c = 'AUTO';
            qfd4.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd5 = new Quote_Field_Definition__mdt();
            qfd5.Question_Id__c = 'SAGEPL0044';
            qfd5.SF_Field__c = 'Good_Driver__c';
            qfd5.sObject_Source__c = 'Driver__c';
            qfd5.Quote_Type__c = 'AUTO';
            qfd5.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd6 = new Quote_Field_Definition__mdt();
            qfd6.Question_Id__c = 'SAGE_PLAUTO_00012';
            qfd6.SF_Field__c = 'Last_Name__c';
            qfd6.sObject_Source__c = 'Driver__c';
            qfd6.Quote_Type__c = 'AUTO';
            qfd6.Category__c = 'Driver';
            return new List<Quote_Field_Definition__mdt>{ qfd3, qfd4, qfd5, qfd6 };
        } else if (objectType.contains('Vehicle__c')) {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'Annual_Mileage__c';
            qfd.sObject_Source__c = 'Vehicle__c';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Vehicle';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'Anti_Lock_Brakes__c';
            qfd2.sObject_Source__c = 'Vehicle__c';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Vehicle';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        } else if (objectType == 'Contact') {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'FirstName';
            qfd.sObject_Source__c = 'Contact';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Parties';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'LastName';
            qfd2.sObject_Source__c = 'Contact';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Parties';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        }
        return new List<Quote_Field_Definition__mdt>();
    }
    /**
     * @description Generates quote field definition objects for testing
     * @param objectType The type of object
     * @return List<Quote_Field_Definition__mdt> The created quote field definition records
     */
    @TestVisible
    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(String objectType) {
        if (objectType.contains('Driver__c')) {
            Quote_Field_Definition__mdt qfd3 = new Quote_Field_Definition__mdt();
            qfd3.Question_Id__c = 'SAGEPL0108';
            qfd3.SF_Field__c = 'Date_of_Birth__c';
            qfd3.sObject_Source__c = 'Driver__c';
            qfd3.Quote_Type__c = 'AUTO';
            qfd3.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd4 = new Quote_Field_Definition__mdt();
            qfd4.Question_Id__c = 'SAGE_PLAUTO_00010';
            qfd4.SF_Field__c = 'First_Name__c';
            qfd4.sObject_Source__c = 'Driver__c';
            qfd4.Quote_Type__c = 'AUTO';
            qfd4.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd5 = new Quote_Field_Definition__mdt();
            qfd5.Question_Id__c = 'SAGEPL0044';
            qfd5.SF_Field__c = 'Good_Driver__c';
            qfd5.sObject_Source__c = 'Driver__c';
            qfd5.Quote_Type__c = 'AUTO';
            qfd5.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd6 = new Quote_Field_Definition__mdt();
            qfd6.Question_Id__c = 'SAGE_PLAUTO_00012';
            qfd6.SF_Field__c = 'Last_Name__c';
            qfd6.sObject_Source__c = 'Driver__c';
            qfd6.Quote_Type__c = 'AUTO';
            qfd6.Category__c = 'Driver';
            return new List<Quote_Field_Definition__mdt>{ qfd3, qfd4, qfd5, qfd6 };
        } else if (objectType.contains('Vehicle__c')) {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'Annual_Mileage__c';
            qfd.sObject_Source__c = 'Vehicle__c';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Vehicle';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'Anti_Lock_Brakes__c';
            qfd2.sObject_Source__c = 'Vehicle__c';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Vehicle';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        } else if (objectType == 'Contact') {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'FirstName';
            qfd.sObject_Source__c = 'Contact';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Parties';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'LastName';
            qfd2.sObject_Source__c = 'Contact';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Parties';
            return new List<Quote_Field_Definition__mdt>{ qfd, qfd2 };
        }
        return new List<Quote_Field_Definition__mdt>();
    }

    /**
     * @description Gets question wrappers for testing
     * @param objectType The type of object
     * @return List<RI_QuestionWrapper> The created question wrappers
     */
    @TestVisible
    static List<RI_QuestionWrapper> getQuestionWrappers(String objectType) {
        List<RI_QuestionWrapper> questionWrappers = new List<RI_QuestionWrapper>();
        if (objectType.contains('Driver__c') || objectType == 'SAGE_DRIVER') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'date';
            questionWrapper.sfObjectFieldSource = 'Date_of_Birth__c';
            questionWrapper.sourceObjectType = 'Driver__c';
            questionWrapper.questionId = 'SAGEPL0108';
            questionWrapper.acordPath = 'drivers[0].dateOfBirth';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = String.valueOf(Date.today().addDays(-15));
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'text';
            questionWrapper2.sfObjectFieldSource = 'First_Name__c';
            questionWrapper2.sourceObjectType = 'Driver__c';
            questionWrapper2.questionId = 'SAGE_PLAUTO_00010';
            questionWrapper2.acordPath = 'drivers[0].firstName';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'TestFirst';
            questionWrappers.add(questionWrapper2);
            RI_QuestionWrapper questionWrapper3 = new RI_QuestionWrapper();
            questionWrapper3.inputType = 'boolean';
            questionWrapper3.sfObjectFieldSource = 'Good_Driver__c';
            questionWrapper3.sourceObjectType = 'Driver__c';
            questionWrapper3.questionId = 'SAGEPL0044';
            questionWrapper3.acordPath = 'drivers[0].isGoodDriver';
            questionWrapper3.hasFollowUp = true;
            questionWrapper3.answer = 'YES';
            questionWrappers.add(questionWrapper3);
            RI_QuestionWrapper questionWrapper4 = new RI_QuestionWrapper();
            questionWrapper4.inputType = 'text';
            questionWrapper4.sfObjectFieldSource = 'Last_Name__c';
            questionWrapper4.sourceObjectType = 'Driver__c';
            questionWrapper4.questionId = 'SAGE_PLAUTO_00012';
            questionWrapper4.acordPath = 'drivers[0].lastName';
            questionWrapper4.hasFollowUp = false;
            questionWrapper4.answer = 'TestLast';
            questionWrappers.add(questionWrapper4);
        } else if (objectType.contains('Vehicle__c') || objectType == 'SAGE_VEHICLE') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'integer';
            questionWrapper.sfObjectFieldSource = 'Annual_Mileage__c';
            questionWrapper.sourceObjectType = 'Vehicle__c';
            questionWrapper.questionId = 'SAGEPL0040';
            questionWrapper.acordPath = 'vehicles[0].annualMileage';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = 123;
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'boolean';
            questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
            questionWrapper2.sourceObjectType = 'Vehicle__c';
            questionWrapper2.questionId = 'SAGEPL0041';
            questionWrapper2.acordPath = 'vehicles[0].hasAntiLockBrakes';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'NO';
            questionWrappers.add(questionWrapper2);
        }
    /**
     * @description Gets question wrappers for testing
     * @param objectType The type of object
     * @return List<RI_QuestionWrapper> The created question wrappers
     */
    @TestVisible
    static List<RI_QuestionWrapper> getQuestionWrappers(String objectType) {
        List<RI_QuestionWrapper> questionWrappers = new List<RI_QuestionWrapper>();
        if (objectType.contains('Driver__c') || objectType == 'SAGE_DRIVER') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'date';
            questionWrapper.sfObjectFieldSource = 'Date_of_Birth__c';
            questionWrapper.sourceObjectType = 'Driver__c';
            questionWrapper.questionId = 'SAGEPL0108';
            questionWrapper.acordPath = 'drivers[0].dateOfBirth';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = String.valueOf(Date.today().addDays(-15));
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'text';
            questionWrapper2.sfObjectFieldSource = 'First_Name__c';
            questionWrapper2.sourceObjectType = 'Driver__c';
            questionWrapper2.questionId = 'SAGE_PLAUTO_00010';
            questionWrapper2.acordPath = 'drivers[0].firstName';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'TestFirst';
            questionWrappers.add(questionWrapper2);
            RI_QuestionWrapper questionWrapper3 = new RI_QuestionWrapper();
            questionWrapper3.inputType = 'boolean';
            questionWrapper3.sfObjectFieldSource = 'Good_Driver__c';
            questionWrapper3.sourceObjectType = 'Driver__c';
            questionWrapper3.questionId = 'SAGEPL0044';
            questionWrapper3.acordPath = 'drivers[0].isGoodDriver';
            questionWrapper3.hasFollowUp = true;
            questionWrapper3.answer = 'YES';
            questionWrappers.add(questionWrapper3);
            RI_QuestionWrapper questionWrapper4 = new RI_QuestionWrapper();
            questionWrapper4.inputType = 'text';
            questionWrapper4.sfObjectFieldSource = 'Last_Name__c';
            questionWrapper4.sourceObjectType = 'Driver__c';
            questionWrapper4.questionId = 'SAGE_PLAUTO_00012';
            questionWrapper4.acordPath = 'drivers[0].lastName';
            questionWrapper4.hasFollowUp = false;
            questionWrapper4.answer = 'TestLast';
            questionWrappers.add(questionWrapper4);
        } else if (objectType.contains('Vehicle__c') || objectType == 'SAGE_VEHICLE') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'integer';
            questionWrapper.sfObjectFieldSource = 'Annual_Mileage__c';
            questionWrapper.sourceObjectType = 'Vehicle__c';
            questionWrapper.questionId = 'SAGEPL0040';
            questionWrapper.acordPath = 'vehicles[0].annualMileage';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = 123;
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'boolean';
            questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
            questionWrapper2.sourceObjectType = 'Vehicle__c';
            questionWrapper2.questionId = 'SAGEPL0041';
            questionWrapper2.acordPath = 'vehicles[0].hasAntiLockBrakes';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'NO';
            questionWrappers.add(questionWrapper2);
        }
    /**
     * @description Gets question wrappers for testing
     * @param objectType The type of object
     * @return List<RI_QuestionWrapper> The created question wrappers
     */
    @TestVisible
    static List<RI_QuestionWrapper> getQuestionWrappers(String objectType) {
        List<RI_QuestionWrapper> questionWrappers = new List<RI_QuestionWrapper>();
        if (objectType.contains('Driver__c') || objectType == 'SAGE_DRIVER') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'date';
            questionWrapper.sfObjectFieldSource = 'Date_of_Birth__c';
            questionWrapper.sourceObjectType = 'Driver__c';
            questionWrapper.questionId = 'SAGEPL0108';
            questionWrapper.acordPath = 'drivers[0].dateOfBirth';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = String.valueOf(Date.today().addDays(-15));
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'text';
            questionWrapper2.sfObjectFieldSource = 'First_Name__c';
            questionWrapper2.sourceObjectType = 'Driver__c';
            questionWrapper2.questionId = 'SAGE_PLAUTO_00010';
            questionWrapper2.acordPath = 'drivers[0].firstName';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'TestFirst';
            questionWrappers.add(questionWrapper2);
            RI_QuestionWrapper questionWrapper3 = new RI_QuestionWrapper();
            questionWrapper3.inputType = 'boolean';
            questionWrapper3.sfObjectFieldSource = 'Good_Driver__c';
            questionWrapper3.sourceObjectType = 'Driver__c';
            questionWrapper3.questionId = 'SAGEPL0044';
            questionWrapper3.acordPath = 'drivers[0].isGoodDriver';
            questionWrapper3.hasFollowUp = true;
            questionWrapper3.answer = 'YES';
            questionWrappers.add(questionWrapper3);
            RI_QuestionWrapper questionWrapper4 = new RI_QuestionWrapper();
            questionWrapper4.inputType = 'text';
            questionWrapper4.sfObjectFieldSource = 'Last_Name__c';
            questionWrapper4.sourceObjectType = 'Driver__c';
            questionWrapper4.questionId = 'SAGE_PLAUTO_00012';
            questionWrapper4.acordPath = 'drivers[0].lastName';
            questionWrapper4.hasFollowUp = false;
            questionWrapper4.answer = 'TestLast';
            questionWrappers.add(questionWrapper4);
        } else if (objectType.contains('Vehicle__c') || objectType == 'SAGE_VEHICLE') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'integer';
            questionWrapper.sfObjectFieldSource = 'Annual_Mileage__c';
            questionWrapper.sourceObjectType = 'Vehicle__c';
            questionWrapper.questionId = 'SAGEPL0040';
            questionWrapper.acordPath = 'vehicles[0].annualMileage';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = 123;
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'boolean';
            questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
            questionWrapper2.sourceObjectType = 'Vehicle__c';
            questionWrapper2.questionId = 'SAGEPL0041';
            questionWrapper2.acordPath = 'vehicles[0].hasAntiLockBrakes';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'NO';
            questionWrappers.add(questionWrapper2);
        }
    /**
     * @description Gets question wrappers for testing
     * @param objectType The type of object
     * @return List<RI_QuestionWrapper> The created question wrappers
     */
    @TestVisible
    static List<RI_QuestionWrapper> getQuestionWrappers(String objectType) {
        List<RI_QuestionWrapper> questionWrappers = new List<RI_QuestionWrapper>();
        if (objectType.contains('Driver__c') || objectType == 'SAGE_DRIVER') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'date';
            questionWrapper.sfObjectFieldSource = 'Date_of_Birth__c';
            questionWrapper.sourceObjectType = 'Driver__c';
            questionWrapper.questionId = 'SAGEPL0108';
            questionWrapper.acordPath = 'drivers[0].dateOfBirth';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = String.valueOf(Date.today().addDays(-15));
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'text';
            questionWrapper2.sfObjectFieldSource = 'First_Name__c';
            questionWrapper2.sourceObjectType = 'Driver__c';
            questionWrapper2.questionId = 'SAGE_PLAUTO_00010';
            questionWrapper2.acordPath = 'drivers[0].firstName';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'TestFirst';
            questionWrappers.add(questionWrapper2);
            RI_QuestionWrapper questionWrapper3 = new RI_QuestionWrapper();
            questionWrapper3.inputType = 'boolean';
            questionWrapper3.sfObjectFieldSource = 'Good_Driver__c';
            questionWrapper3.sourceObjectType = 'Driver__c';
            questionWrapper3.questionId = 'SAGEPL0044';
            questionWrapper3.acordPath = 'drivers[0].isGoodDriver';
            questionWrapper3.hasFollowUp = true;
            questionWrapper3.answer = 'YES';
            questionWrappers.add(questionWrapper3);
            RI_QuestionWrapper questionWrapper4 = new RI_QuestionWrapper();
            questionWrapper4.inputType = 'text';
            questionWrapper4.sfObjectFieldSource = 'Last_Name__c';
            questionWrapper4.sourceObjectType = 'Driver__c';
            questionWrapper4.questionId = 'SAGE_PLAUTO_00012';
            questionWrapper4.acordPath = 'drivers[0].lastName';
            questionWrapper4.hasFollowUp = false;
            questionWrapper4.answer = 'TestLast';
            questionWrappers.add(questionWrapper4);
        } else if (objectType.contains('Vehicle__c') || objectType == 'SAGE_VEHICLE') {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'integer';
            questionWrapper.sfObjectFieldSource = 'Annual_Mileage__c';
            questionWrapper.sourceObjectType = 'Vehicle__c';
            questionWrapper.questionId = 'SAGEPL0040';
            questionWrapper.acordPath = 'vehicles[0].annualMileage';
            questionWrapper.hasFollowUp = false;
            questionWrapper.answer = 123;
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'boolean';
            questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
            questionWrapper2.sourceObjectType = 'Vehicle__c';
            questionWrapper2.questionId = 'SAGEPL0041';
            questionWrapper2.acordPath = 'vehicles[0].hasAntiLockBrakes';
            questionWrapper2.hasFollowUp = false;
            questionWrapper2.answer = 'NO';
            questionWrappers.add(questionWrapper2);
        }

        return questionWrappers;
    }
        return questionWrappers;
    }

    /**
     * @description Creates a carrier library record for testing
     * @param state The state for the library
     * @param lob The line of business
     * @param carrier The carrier
     * @param doInsert Whether to insert the record
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    public static Carrier_Library__c buildCarrierLibrary(String state, String lob, String carrier, Boolean doInsert) {
        Carrier_Library__c cLib = new Carrier_Library__c(
            State__c = state,
            LOB__c = lob,
            Carrier__c = carrier,
            Renegade_Appointment__c = 'YES',
            Rater_Availability__c = 'Enabled',
            Remarks__c = 'some remarks',
            Link__c = 'some link'
        );
        return questionWrappers;
    }

    /**
     * @description Creates a carrier library record for testing
     * @param state The state for the library
     * @param lob The line of business
     * @param carrier The carrier
     * @param doInsert Whether to insert the record
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    public static Carrier_Library__c buildCarrierLibrary(String state, String lob, String carrier, Boolean doInsert) {
        Carrier_Library__c cLib = new Carrier_Library__c(
            State__c = state,
            LOB__c = lob,
            Carrier__c = carrier,
            Renegade_Appointment__c = 'YES',
            Rater_Availability__c = 'Enabled',
            Remarks__c = 'some remarks',
            Link__c = 'some link'
        );
        return questionWrappers;
    }

    /**
     * @description Creates a carrier library record for testing
     * @param state The state for the library
     * @param lob The line of business
     * @param carrier The carrier
     * @param doInsert Whether to insert the record
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    public static Carrier_Library__c buildCarrierLibrary(String state, String lob, String carrier, Boolean doInsert) {
        Carrier_Library__c cLib = new Carrier_Library__c(
            State__c = state,
            LOB__c = lob,
            Carrier__c = carrier,
            Renegade_Appointment__c = 'YES',
            Rater_Availability__c = 'Enabled',
            Remarks__c = 'some remarks',
            Link__c = 'some link'
        );
    /**
     * @description Creates a carrier library record for testing
     * @param state The state for the library
     * @param lob The line of business
     * @param carrier The carrier
     * @param doInsert Whether to insert the record
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    public static Carrier_Library__c buildCarrierLibrary(String state, String lob, String carrier, Boolean doInsert) {
        Carrier_Library__c cLib = new Carrier_Library__c(
            State__c = state,
            LOB__c = lob,
            Carrier__c = carrier,
            Renegade_Appointment__c = 'YES',
            Rater_Availability__c = 'Enabled',
            Remarks__c = 'some remarks',
            Link__c = 'some link'
        );

        if (doInsert) {
            insert cLib;
        }
        return cLib;
    }
        if (doInsert) {
            insert cLib;
        }
        return cLib;
    }

    /**
     * @description Gets a mock question request wrapper for testing
     * @param quoteRequestId The ID of the quote request
     * @param assetId The ID of the asset
     * @param assetType The type of asset
     * @param category The category
     * @return RI_QuestionRequestWrapper The created question request wrapper
     */
    @TestVisible
    static RI_QuestionRequestWrapper getMockedQuestionRequestWrapper(
        String quoteRequestId,
        String assetId,
        String assetType,
        String category
    ) {
        RI_QuestionRequestWrapper requestWrapper = new RI_QuestionRequestWrapper();
        requestWrapper.quoteRequestId = quoteRequestId;
        requestWrapper.assetType = assetType;
        requestWrapper.questionCategory = category;
        requestWrapper.questions = getQuestionWrappers(category);
        requestWrapper.selectedAssetId = assetId;
        return requestWrapper;
    }
        if (doInsert) {
            insert cLib;
        }
        return cLib;
    }

    /**
     * @description Gets a mock question request wrapper for testing
     * @param quoteRequestId The ID of the quote request
     * @param assetId The ID of the asset
     * @param assetType The type of asset
     * @param category The category
     * @return RI_QuestionRequestWrapper The created question request wrapper
     */
    @TestVisible
    static RI_QuestionRequestWrapper getMockedQuestionRequestWrapper(
        String quoteRequestId,
        String assetId,
        String assetType,
        String category
    ) {
        RI_QuestionRequestWrapper requestWrapper = new RI_QuestionRequestWrapper();
        requestWrapper.quoteRequestId = quoteRequestId;
        requestWrapper.assetType = assetType;
        requestWrapper.questionCategory = category;
        requestWrapper.questions = getQuestionWrappers(category);
        requestWrapper.selectedAssetId = assetId;
        return requestWrapper;
    }
        if (doInsert) {
            insert cLib;
        }
        return cLib;
    }

    /**
     * @description Gets a mock question request wrapper for testing
     * @param quoteRequestId The ID of the quote request
     * @param assetId The ID of the asset
     * @param assetType The type of asset
     * @param category The category
     * @return RI_QuestionRequestWrapper The created question request wrapper
     */
    @TestVisible
    static RI_QuestionRequestWrapper getMockedQuestionRequestWrapper(
        String quoteRequestId,
        String assetId,
        String assetType,
        String category
    ) {
        RI_QuestionRequestWrapper requestWrapper = new RI_QuestionRequestWrapper();
        requestWrapper.quoteRequestId = quoteRequestId;
        requestWrapper.assetType = assetType;
        requestWrapper.questionCategory = category;
        requestWrapper.questions = getQuestionWrappers(category);
        requestWrapper.selectedAssetId = assetId;
        return requestWrapper;
    }
    /**
     * @description Gets a mock question request wrapper for testing
     * @param quoteRequestId The ID of the quote request
     * @param assetId The ID of the asset
     * @param assetType The type of asset
     * @param category The category
     * @return RI_QuestionRequestWrapper The created question request wrapper
     */
    @TestVisible
    static RI_QuestionRequestWrapper getMockedQuestionRequestWrapper(
        String quoteRequestId,
        String assetId,
        String assetType,
        String category
    ) {
        RI_QuestionRequestWrapper requestWrapper = new RI_QuestionRequestWrapper();
        requestWrapper.quoteRequestId = quoteRequestId;
        requestWrapper.assetType = assetType;
        requestWrapper.questionCategory = category;
        requestWrapper.questions = getQuestionWrappers(category);
        requestWrapper.selectedAssetId = assetId;
        return requestWrapper;
    }

    /**
     * @description Creates an outreach record for testing
     * @return Outreach__c The created outreach record
     */
    @TestVisible
    static Outreach__c createOutreach() {
        return new Outreach__c(
            Name = 'Outreach' + String.valueOf(Math.random()),
            Product_Type__c = 'Home;Auto',
            Insurance_Type__c = 'PERSONAL'
        );
    }
    /**
     * @description Creates an outreach record for testing
     * @return Outreach__c The created outreach record
     */
    @TestVisible
    static Outreach__c createOutreach() {
        return new Outreach__c(
            Name = 'Outreach' + String.valueOf(Math.random()),
            Product_Type__c = 'Home;Auto',
            Insurance_Type__c = 'PERSONAL'
        );
    }
    /**
     * @description Creates an outreach record for testing
     * @return Outreach__c The created outreach record
     */
    @TestVisible
    static Outreach__c createOutreach() {
        return new Outreach__c(
            Name = 'Outreach' + String.valueOf(Math.random()),
            Product_Type__c = 'Home;Auto',
            Insurance_Type__c = 'PERSONAL'
        );
    }
    /**
     * @description Creates an outreach record for testing
     * @return Outreach__c The created outreach record
     */
    @TestVisible
    static Outreach__c createOutreach() {
        return new Outreach__c(
            Name = 'Outreach' + String.valueOf(Math.random()),
            Product_Type__c = 'Home;Auto',
            Insurance_Type__c = 'PERSONAL'
        );
    }

    /**
     * @description Creates a carrier library record for testing
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    static Carrier_Library__c createCarrierLibrary() {
        return new Carrier_Library__c(
            Carrier__c = 'Test' + String.valueOf(Math.random()),
            LOB__c = 'AUTO',
            Rater_Availability__c = 'Yes',
            Renegade_Appointment__c = 'Yes',
            State__c = 'GA'
        );
    }
    /**
     * @description Creates a carrier library record for testing
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    static Carrier_Library__c createCarrierLibrary() {
        return new Carrier_Library__c(
            Carrier__c = 'Test' + String.valueOf(Math.random()),
            LOB__c = 'AUTO',
            Rater_Availability__c = 'Yes',
            Renegade_Appointment__c = 'Yes',
            State__c = 'GA'
        );
    }
    /**
     * @description Creates a carrier library record for testing
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    static Carrier_Library__c createCarrierLibrary() {
        return new Carrier_Library__c(
            Carrier__c = 'Test' + String.valueOf(Math.random()),
            LOB__c = 'AUTO',
            Rater_Availability__c = 'Yes',
            Renegade_Appointment__c = 'Yes',
            State__c = 'GA'
        );
    }
    /**
     * @description Creates a carrier library record for testing
     * @return Carrier_Library__c The created carrier library record
     */
    @TestVisible
    static Carrier_Library__c createCarrierLibrary() {
        return new Carrier_Library__c(
            Carrier__c = 'Test' + String.valueOf(Math.random()),
            LOB__c = 'AUTO',
            Rater_Availability__c = 'Yes',
            Renegade_Appointment__c = 'Yes',
            State__c = 'GA'
        );
    }

    /**
     * @description Creates a document mapper record for testing
     * @param label The label for the mapper
     * @param sObjectType The type of SObject
     * @param department The department
     * @param policyType The type of policy
     * @return Document_Mapper__c The created document mapper record
     */
    @TestVisible
    static Document_Mapper__c createDocumentMapper(
        String label,
        String sObjectType,
        String department,
        String policyType
    ) {
        return new Document_Mapper__c(
            Document_Label__c = label,
            VDocs_GenCode__c = label.toUpperCase(),
            Description__c = 'Test Description for ' + label,
            Applicable_sObject_Type__c = sObjectType,
            Applicable_Department_Type__c = department,
            Applicable_Policy_Type__c = policyType,
            Is_Applicable_For_All_Types__c = false
        );
    }
    /**
     * @description Creates a document mapper record for testing
     * @param label The label for the mapper
     * @param sObjectType The type of SObject
     * @param department The department
     * @param policyType The type of policy
     * @return Document_Mapper__c The created document mapper record
     */
    @TestVisible
    static Document_Mapper__c createDocumentMapper(
        String label,
        String sObjectType,
        String department,
        String policyType
    ) {
        return new Document_Mapper__c(
            Document_Label__c = label,
            VDocs_GenCode__c = label.toUpperCase(),
            Description__c = 'Test Description for ' + label,
            Applicable_sObject_Type__c = sObjectType,
            Applicable_Department_Type__c = department,
            Applicable_Policy_Type__c = policyType,
            Is_Applicable_For_All_Types__c = false
        );
    }
    /**
     * @description Creates a document mapper record for testing
     * @param label The label for the mapper
     * @param sObjectType The type of SObject
     * @param department The department
     * @param policyType The type of policy
     * @return Document_Mapper__c The created document mapper record
     */
    @TestVisible
    static Document_Mapper__c createDocumentMapper(
        String label,
        String sObjectType,
        String department,
        String policyType
    ) {
        return new Document_Mapper__c(
            Document_Label__c = label,
            VDocs_GenCode__c = label.toUpperCase(),
            Description__c = 'Test Description for ' + label,
            Applicable_sObject_Type__c = sObjectType,
            Applicable_Department_Type__c = department,
            Applicable_Policy_Type__c = policyType,
            Is_Applicable_For_All_Types__c = false
        );
    }
    /**
     * @description Creates a document mapper record for testing
     * @param label The label for the mapper
     * @param sObjectType The type of SObject
     * @param department The department
     * @param policyType The type of policy
     * @return Document_Mapper__c The created document mapper record
     */
    @TestVisible
    static Document_Mapper__c createDocumentMapper(
        String label,
        String sObjectType,
        String department,
        String policyType
    ) {
        return new Document_Mapper__c(
            Document_Label__c = label,
            VDocs_GenCode__c = label.toUpperCase(),
            Description__c = 'Test Description for ' + label,
            Applicable_sObject_Type__c = sObjectType,
            Applicable_Department_Type__c = department,
            Applicable_Policy_Type__c = policyType,
            Is_Applicable_For_All_Types__c = false
        );
    }

    /**
     * @description Creates log records for testing
     * @param testUser The user to create logs for
     * @return List<RI_Log__c> The created log records
     */
    @TestVisible
    static List<RI_Log__c> createLogs(User testUser) {
        List<RI_Log__c> logs = new List<RI_Log__c>();
    /**
     * @description Creates log records for testing
     * @param testUser The user to create logs for
     * @return List<RI_Log__c> The created log records
     */
    @TestVisible
    static List<RI_Log__c> createLogs(User testUser) {
        List<RI_Log__c> logs = new List<RI_Log__c>();
    /**
     * @description Creates log records for testing
     * @param testUser The user to create logs for
     * @return List<RI_Log__c> The created log records
     */
    @TestVisible
    static List<RI_Log__c> createLogs(User testUser) {
        List<RI_Log__c> logs = new List<RI_Log__c>();
    /**
     * @description Creates log records for testing
     * @param testUser The user to create logs for
     * @return List<RI_Log__c> The created log records
     */
    @TestVisible
    static List<RI_Log__c> createLogs(User testUser) {
        List<RI_Log__c> logs = new List<RI_Log__c>();

        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/test')
                .setStatus('Success')
                .setDescription('Created a new account record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId1')
                .setSObjectType('Account')
                .build()
        );
        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/test')
                .setStatus('Success')
                .setDescription('Created a new account record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId1')
                .setSObjectType('Account')
                .build()
        );
        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/test')
                .setStatus('Success')
                .setDescription('Created a new account record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId1')
                .setSObjectType('Account')
                .build()
        );
        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/test')
                .setStatus('Success')
                .setDescription('Created a new account record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId1')
                .setSObjectType('Account')
                .build()
        );

        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/update')
                .setStatus('Failed')
                .setDescription('Failed to update contact record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId2')
                .setSObjectType('Contact')
                .build()
        );
        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/update')
                .setStatus('Failed')
                .setDescription('Failed to update contact record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId2')
                .setSObjectType('Contact')
                .build()
        );
        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/update')
                .setStatus('Failed')
                .setDescription('Failed to update contact record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId2')
                .setSObjectType('Contact')
                .build()
        );
        logs.add(
            new RI_LoggingBuilder()
                .setAction('Created')
                .setSObjectType('Account')
                .setApiPath('/api/v1/update')
                .setStatus('Failed')
                .setDescription('Failed to update contact record')
                .setNumberOfRecords(1)
                .setOwnerId(testUser.Id)
                .setRecordId('001FakeRecordId2')
                .setSObjectType('Contact')
                .build()
        );

        return logs;
    }
        return logs;
    }
        return logs;
    }
        return logs;
    }

    /**
     * @description Creates a proposed coverage record for testing
     * @param quoteId The ID of the quote
     * @return Proposed_Coverage__c The created proposed coverage record
     */
    @TestVisible
    static Proposed_Coverage__c createProposedCoverage(Id quoteId) {
        Proposed_Coverage__c coverage = new Proposed_Coverage__c(
            Proposed_Carrier__c = quoteId,
            Coverage_Type__c = 'Other',
            Coverage_Value__c = '50000',
            Option__c = 'Coverage'
        );
        insert coverage;
        return coverage;
    }

    /**
     * @description Creates an opportunity record for testing
     * @return Opportunity The created opportunity record
     */
    @TestVisible
    static Opportunity createOpportunity() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;
        return opp;
    }

    /**
     * @description Creates an endorsement record for testing
     * @param policyId The ID of the policy
     * @return VRNA__Change_Request_Endorsement__c The created endorsement record
     */
    @TestVisible
    static VRNA__Change_Request_Endorsement__c createEndorsement(Id policyId) {
        return new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policyId,
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Type__c = 'Cancellation',
            VRNA__Cancellation_Reason__c = 'Non-Payment',
            VRNA__Endorsement_Effective_Date__c = Date.today().addDays(1)
        );
    }

    /**
     * @description Creates PL coverage options for testing
     * @param policyId The ID of the policy
     * @return VRNA__PL_Coverage_Options__c The created PL coverage options record
     */
    @TestVisible
    public static VRNA__PL_Coverage_Options__c createPLCoverageOptions(Id policyId) {
        return new VRNA__PL_Coverage_Options__c(
            VRNA__Policy__c = policyId,
            VRNA__Medical_Expenses_Each_Person__c = 100000,
            VRNA__Bodily_Injury_Liability_Each_Person__c = 100000,
            VRNA__Bodily_Injury_Liability_Each_Accident__c = 100000
        );
    }

    /**
     * @description Create a policy download detail record
     * @param policyId The ID of the policy to create the download detail for
     * @param transactionCode The transaction code to use for the download detail
     * @param status The status to use for the download detail
     * @return VRNA__Policy_Download_Detail__c The created policy download detail record
     */
    @TestVisible
    static VRNA__Policy_Download_Detail__c createPolicyDownloadDetail(Id policyId, String transactionCode, String status) {
        VRNA__Policy_Download_Detail__c downloadDetail = new VRNA__Policy_Download_Detail__c(
            VRNA__System_Policy__c = policyId,
            VRNA__Transaction_Code__c = transactionCode,
            VRNA__Status__c = status
        );
        return downloadDetail;
    }

    @TestVisible
	static SMS_Template__c createSMSTemplate() {
		SMS_Template__c template = new SMS_Template__c(
			Name__c = 'Test Template',
			Body__c = 'Hello, this is a test Template.',
			IsActive__c = true
		);
		insert template;
		return template;
	}
}