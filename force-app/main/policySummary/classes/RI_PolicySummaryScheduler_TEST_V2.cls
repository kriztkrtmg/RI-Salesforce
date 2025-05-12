/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 05-12-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@IsTest
private class RI_PolicySummaryScheduler_TEST_V2 {
    private class CompositeCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            if (req.getEndpoint().contains('/token')) {
                res.setStatusCode(200);
                res.setBody(
                    '{"status":200,"message":"Token generated successfully","timestamp":"2025-05-09T14:46:55.770009Z","data":{"access_token":"dummy_token","token_type":"bearer"}}'
                );
            } else if (req.getEndpoint().contains('/summary')) {
                res.setStatusCode(200);
                res.setBody(
                    '{"status":200,"message":"Summary already exists","timestamp":"2025-05-08T17:21:27.227851Z","data":{"policy_id":"a0WOy000006E6jnMAD","summary_id":"18ea5bfa-82b7-4ca5-a71e-17f94a1983ae","human_summary":"<p>Policy 429268923 (Allstate)</p>"}}'
                );
            } else {
                res.setStatusCode(400);
                res.setBody('{"error":"Unexpected endpoint"}');
            }
            return res;
        }
    }

    @IsTest
    static void testScheduledBatch() {
        // 1. Create all required test data
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        Account issuingCarrier = RI_TestUtility.createCarrierAccount('Allstate');
        insert issuingCarrier;
        Account billingCompany = RI_TestUtility.createCarrierAccount('Test Billing Co');
        insert billingCompany;

        Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User csr = new User(
            LastName = 'Test CSR',
            Email = 'testcsr@example.com',
            Username = 'testcsr' + System.currentTimeMillis() + '@example.com',
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = stdProfile.Id
        );
        insert csr;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        policy.VRNA__Policy_Number__c = '429268923';
        policy.VRNA__Status__c = 'Active';
        policy.VRNA__Effective_Date__c = Date.today();
        policy.VRNA__Expiration_Date__c = Date.today().addYears(1);
        policy.VRNA__Annualized_Premium__c = 1000;
        policy.VRNA__Issuing_Carrier__c = issuingCarrier.Id;
        policy.VRNA__Billing_Company__c = billingCompany.Id;
        policy.Customer_Service_Representative__c = csr.Id;
        policy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByName().get('Personal Auto').getRecordTypeId();
        insert policy;

        VRNA__Change_Request_Endorsement__c policyChange = RI_TestUtility.createEndorsement(policy.Id);
        insert policyChange;

        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Vehicle_VINIdentifier__c = '1HGCM82633A123456',
            VRNA__Vehicle_ModelYear__c = '2023',
            VRNA__Vehicle_ModelName__c = 'Test Model',
            VRNA__Vehicle_ManufacturersName__c = 'Test Manufacturer',
            VRNA__Vehicle_UseCode__c = 'Personal',
            VRNA__Vehicle_PurchaseDate__c = Date.today()
        );
        insert vehicle;
        VRNA__PL_Vehicle_Junction__c vehicleJunction = new VRNA__PL_Vehicle_Junction__c(
            VRNA__Policy__c = policy.Id,
            VRNA__PL_Vehicle__c = vehicle.Id
        );
        insert vehicleJunction;

        VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
        schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName().get('PL Drivers').getRecordTypeId();
        schedule.VRNA__Full_Name__c = 'Test Driver';
        schedule.VRNA__Driver_BirthDate__c = Date.today().addYears(-30);
        schedule.VRNA__Driver_LicenseNumberIdentifier__c = 'DL123456';
        schedule.VRNA__Driver_LicensedStateOrProvinceCode__c = 'TS';
        insert schedule;
        VRNA__Policy_PL_Schedule_Item_Junction__c scheduleJunction = new VRNA__Policy_PL_Schedule_Item_Junction__c(
            VRNA__Policy__c = policy.Id,
            VRNA__PL_Schedule__c = schedule.Id
        );
        insert scheduleJunction;

        VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 75000, 150000, 75000);
        coverage.VRNA__Bodily_Injury_Liability_Each_Person__c = 75000;
        coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c = 150000;
        coverage.VRNA__Property_Damage_Liability__c = 75000;
        insert coverage;

        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );
        insert setting;

        // Register callout mock
        Test.setMock(HttpCalloutMock.class, new CompositeCalloutMock());

        // Schedule the job
        String cronExp = '0 0 0 1 1 ? 2025';
        String jobId = System.schedule('Test Policy Summary Scheduler', cronExp, new RI_PolicySummaryScheduler(new Set<Id>{policy.Id}));

        // Start/stop test context to execute the scheduled job
        Test.startTest();
        Test.stopTest();

        // Assert results
        VRNA__Policy__c updatedPolicy = [SELECT Policy_Summary__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals('<p>Policy 429268923 (Allstate)</p>', updatedPolicy.Policy_Summary__c, 'Policy Summary should be set');
    }
} 