@isTest
private class RI_QuickSubmissionService_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @TestSetup
    static void setupTestData() {
        User user = RI_TestUtility.createUser('Test', 'User', profileId);
        user.Username = 'test.user@yopmail.com';
        user.Email = 'test.user@yopmail.com';
        user.Id = null;

        insert user;
    }

    @isTest
    static void testSubmitCAODetailsPersonal() {
        User testUser = getTestUser();

        RI_QuickSubmissionCAOPayload.AccountDetails accountDetails = new RI_QuickSubmissionCAOPayload.AccountDetails();
        accountDetails.firstName = 'John';
        accountDetails.lastName = 'Doe';
        accountDetails.email = 'john.doe@test.com';
        accountDetails.mobilePhone = '555-987-6543';
        accountDetails.homePhone = '555-123-4567';
        accountDetails.leadSource = 'Referral';
        RI_QuickSubmissionCAOPayload.AddressDetails address = new RI_QuickSubmissionCAOPayload.AddressDetails();
        address.street = '123 Main St';
        address.city = 'Anytown';
        address.state = 'CA';
        address.postalCode = '90210';
        address.country = 'United States';
        accountDetails.address = address;

        RI_QuickSubmissionCAOPayload.PolicyDetails policyDetails = new RI_QuickSubmissionCAOPayload.PolicyDetails();
        policyDetails.policyCoverageType = 'Auto';
        policyDetails.carrier = 'Test Carrier';
        policyDetails.effectiveDate = '2024-01-01';
        policyDetails.expirationDate = '2025-01-01';
        policyDetails.premium = '1200.00';
        policyDetails.wonQuoteOtherDetails = 'Test details';
        policyDetails.policyTerm = '6';

        RI_QuickSubmissionCAOPayload payload = new RI_QuickSubmissionCAOPayload();
        payload.accountDetails = accountDetails;
        payload.policyDetails = policyDetails;
        payload.lob = 'Personal';
        payload.department = 'Personal';

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.submitCAODetails(payload);
            Test.stopTest();
        }

        Account account = [
            SELECT
                Id,
                Name,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                Home_Phone_Number__c,
                VRNA__Referral_Source__c,
                ShippingStreet,
                ShippingCity,
                ShippingState,
                ShippingPostalCode,
                ShippingCountry
            FROM Account
            WHERE VRNA__First_Name__c = 'John' AND VRNA__Last_Name__c = 'Doe'
            LIMIT 1
        ];

        System.assertEquals('John Doe', account.Name, 'Account name should be John Doe');
        System.assertEquals('555-987-6543', account.Phone, 'Mobile phone should be set');
        System.assertEquals('555-123-4567', account.Home_Phone_Number__c, 'Home phone should be set');
        System.assertEquals('john.doe@test.com', account.VRNA__Email__c, 'Email should be set');
        System.assertEquals('Referral', account.VRNA__Referral_Source__c, 'Lead source should be set');
        System.assertEquals('123 Main St', account.ShippingStreet, 'Street should be set');
        System.assertEquals('Anytown', account.ShippingCity, 'City should be set');
        System.assertEquals('CA', account.ShippingState, 'State should be set');
        System.assertEquals('90210', account.ShippingPostalCode, 'Postal code should be set');
        System.assertEquals('United States', account.ShippingCountry, 'Country should be set');

        // Validate Policy
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Policy_Type__c,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__c,
                Policy_Term__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :account.Id
            LIMIT 1
        ];
        System.assertEquals('Auto', policy.VRNA__Policy_Type__c, 'Policy type should match');
        System.assertEquals('Won', policy.VRNA__Status__c, 'Policy status should be Won');
        System.assertEquals(Date.valueOf('2024-01-01'), policy.VRNA__Effective_Date__c, 'Effective date should match');
        System.assertEquals(
            Date.valueOf('2025-01-01'),
            policy.VRNA__Expiration_Date__c,
            'Expiration date should match'
        );
        System.assertEquals(1200.00, policy.VRNA__Initial_Premium_Amount__c, 'Premium should match');
        System.assertEquals('Test Carrier', policy.VRNA__Issuing_Carrier__c, 'Carrier should match');
        System.assertEquals('6', policy.Policy_Term__c, 'Policy Term should match');
    }

    @isTest
    static void testSubmitCAODetailsCommercial() {
        User testUser = getTestUser();
        RI_QuickSubmissionCAOPayload.AccountDetails accountDetails = new RI_QuickSubmissionCAOPayload.AccountDetails();
        accountDetails.firstName = 'Jane';
        accountDetails.lastName = 'Smith';
        accountDetails.email = 'jane.smith@testcompany.com';
        accountDetails.businessPhone = '555-111-2222';
        accountDetails.mobilePhone = '555-333-4444';
        accountDetails.leadSource = 'Web';
        accountDetails.companyName = 'Test Company Inc';
        accountDetails.dateBusinessStarted = '2020-01-01';

        RI_QuickSubmissionCAOPayload.NaicsDetails naics = new RI_QuickSubmissionCAOPayload.NaicsDetails();
        naics.naicsCode = '541511';
        naics.description = 'Custom Computer Programming Services';
        naics.sicCode = '5415';
        naics.nationalIndustryTitle = 'Custom Computer Programming Services';
        accountDetails.naics = naics;

        RI_QuickSubmissionCAOPayload.AddressDetails address = new RI_QuickSubmissionCAOPayload.AddressDetails();
        address.street = '456 Business Ave';
        address.city = 'Business City';
        address.state = 'NY';
        address.postalCode = '10001';
        address.country = 'United States';
        accountDetails.address = address;

        RI_QuickSubmissionCAOPayload.PolicyDetails policyDetails = new RI_QuickSubmissionCAOPayload.PolicyDetails();
        policyDetails.policyCoverageType = 'General Liability';
        policyDetails.carrier = 'Commercial Carrier';
        policyDetails.effectiveDate = '2024-02-01';
        policyDetails.expirationDate = '2025-02-01';
        policyDetails.premium = '5000.00';
        policyDetails.wonQuoteOtherDetails = 'Commercial policy details';
        policyDetails.policyTerm = 'Annual';

        RI_QuickSubmissionCAOPayload payload = new RI_QuickSubmissionCAOPayload();
        payload.accountDetails = accountDetails;
        payload.policyDetails = policyDetails;
        payload.lob = 'Commercial';
        payload.department = 'Commercial';

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.submitCAODetails(payload);
            Test.stopTest();
        }

        // Validate Account
        List<Account> accounts = [
            SELECT
                Id,
                Name,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                Company__c,
                VRNA__Date_Business_Started__c,
                VRNA__Referral_Source__c,
                ShippingStreet,
                ShippingCity,
                ShippingState,
                ShippingPostalCode,
                ShippingCountry
            FROM Account
            WHERE Name = 'Test Company Inc'
        ];
        System.assertEquals(1, accounts.size(), 'One account should be created');
        System.assertEquals('Test Company Inc', accounts[0].Name, 'Account name should match');
        System.assertEquals('555-111-2222', accounts[0].Phone, 'Business phone should be set');
        System.assertEquals('jane.smith@testcompany.com', accounts[0].VRNA__Email__c, 'Email should be set');
        System.assertEquals('Web', accounts[0].VRNA__Referral_Source__c, 'Lead source should be set');
        System.assertEquals('456 Business Ave', accounts[0].ShippingStreet, 'Street should be set');
        System.assertEquals('Business City', accounts[0].ShippingCity, 'City should be set');
        System.assertEquals('NY', accounts[0].ShippingState, 'State should be set');
        System.assertEquals('10001', accounts[0].ShippingPostalCode, 'Postal code should be set');
        System.assertEquals('United States', accounts[0].ShippingCountry, 'Country should be set');
        System.assertEquals(
            Date.valueOf('2020-01-01'),
            accounts[0].VRNA__Date_Business_Started__c,
            'Date business started should match'
        );

        // Validate Policy
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Policy_Type__c,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__c,
                Policy_Term__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accounts[0].Id
        ];
        System.assertEquals(1, policies.size(), 'One policy should be created');
        System.assertEquals('General Liability', policies[0].VRNA__Policy_Type__c, 'Policy type should match');
        System.assertEquals('Won', policies[0].VRNA__Status__c, 'Policy status should be Won');
        System.assertEquals(
            Date.valueOf('2024-02-01'),
            policies[0].VRNA__Effective_Date__c,
            'Effective date should match'
        );
        System.assertEquals(
            Date.valueOf('2025-02-01'),
            policies[0].VRNA__Expiration_Date__c,
            'Expiration date should match'
        );
        System.assertEquals(5000.00, policies[0].VRNA__Initial_Premium_Amount__c, 'Premium should match');
        System.assertEquals('Commercial Carrier', policies[0].VRNA__Issuing_Carrier__c, 'Carrier should match');
        System.assertEquals('Annual', policies[0].Policy_Term__c, 'Policy Term should match');
    }
    static User getTestUser() {
        User testUser = [SELECT Id FROM User WHERE Username = 'test.user@yopmail.com' LIMIT 1];
        return testUser;
    }
}
