@isTest
private class RI_QuickSubmissionService_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @TestSetup
    static void setupTestData() {
        User user = RI_TestUtility.createUser('Jing', 'Pinbei', profileId);
        user.Username = 'renegade.test@yopmail.com';
        user.Email = 'renegade.test@yopmail.com';
        user.Id = null;
        insert user;
    }

    @isTest
    static void testSubmitCAODetailsPersonal() {
        User testUser = getTestUser();
        RI_QuickSubmissionCAOPayload payload = getPersonalCAOPayload(testUser);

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
        System.assertEquals('8455625236', account.Phone, 'Mobile phone should be set');
        System.assertEquals('19523426215', account.Home_Phone_Number__c, 'Home phone should be set');
        System.assertEquals('john.doe@test.com', account.VRNA__Email__c, 'Email should be set');
        System.assertEquals('Others', account.VRNA__Referral_Source__c, 'Lead source should be set');
        System.assertEquals('United States', account.ShippingCountry, 'Country should be set');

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
                VRNA__Policy_Number__c,
                Date_Bound__c,
                Policy_Term__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :account.Id
            LIMIT 1
        ];
        System.assertEquals('Flood', policy.VRNA__Policy_Type__c, 'Policy type should match');
        System.assertEquals('POL-12345678', policy.VRNA__Policy_Number__c, 'Policy number should match');
        System.assertEquals('Proposal', policy.VRNA__Status__c, 'Policy status should be Won');
        System.assertEquals(Date.valueOf('2025-08-01'), policy.VRNA__Effective_Date__c, 'Effective date should match');
        System.assertEquals(
            Date.valueOf('2027-01-01'),
            policy.VRNA__Expiration_Date__c,
            'Expiration date should match'
        );
        System.assertEquals(Date.valueOf('2025-07-15'), policy.Date_Bound__c, 'Policy bound date should match');
    }

    @isTest
    static void testSubmitCAODetailsCommercial() {
        User testUser = getTestUser();
        RI_QuickSubmissionCAOPayload payload = getCommercialCAOPayload(testUser);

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
                VRNA__D_B_A__c,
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
        System.assertEquals('Test DBA Inc', accounts[0].VRNA__D_B_A__c, 'DBA name should match');
        System.assertEquals('5551112222', accounts[0].Phone, 'Business phone should be set');
        System.assertEquals('jane.smith@testcompany.com', accounts[0].VRNA__Email__c, 'Email should be set');
        System.assertEquals('Events', accounts[0].VRNA__Referral_Source__c, 'Lead source should be set');
        System.assertEquals('456 Business Ave', accounts[0].ShippingStreet, 'Street should be set');
        System.assertEquals('Business City', accounts[0].ShippingCity, 'City should be set');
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
                Date_Bound__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__c,
                VRNA__Policy_Number__c,
                Policy_Term__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accounts[0].Id
        ];
        System.assertEquals(1, policies.size(), 'One policy should be created');
        System.assertEquals('General Liability', policies[0].VRNA__Policy_Type__c, 'Policy type should match');
        System.assertEquals('POL-87654321', policies[0].VRNA__Policy_Number__c, 'Policy number should match');
        System.assertEquals('Proposal', policies[0].VRNA__Status__c, 'Policy status should be Won');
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
        System.assertEquals(Date.valueOf('2024-01-15'), policies[0].Date_Bound__c, 'Policy bound date should match');
        System.assertEquals(5000, policies[0].VRNA__Initial_Premium_Amount__c, 'Premium should match');
    }

    @isTest
    static void testForExistingAccount() {
        User testUser = getTestUser();

        Account account = RI_TestUtility.createAccount('Test Account');
        account.VRNA__First_Name__c = 'Test';
        account.VRNA__Last_Name__c = 'Account';
        account.VRNA__Email__c = 'test.account@test.com';
        account.Phone = '8455625236';
        account.Home_Phone_Number__c = '19523426215';
        account.VRNA__Referral_Source__c = 'Others';
        account.OwnerId = testUser.Id;
        account.ShippingCountry = 'United States';
        account.ShippingStateCode = 'CA';
        account.ShippingCity = 'San Francisco';
        account.ShippingStreet = '1234 Market Street';
        account.ShippingPostalCode = '94102';
        insert account;

        RI_QuickSubmissionCAOPayload.PolicyDetails payload = getPolicyDetails(testUser);

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.submitPolicyDetails(payload, account.Id, 'Commercial');
            Test.stopTest();
        }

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
                VRNA__Policy_Number__c,
                Policy_Term__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :account.Id
        ];
        System.assertEquals(1, policies.size(), 'One policy should be created');
        System.assertEquals('Accident', policies[0].VRNA__Policy_Type__c, 'Policy type should match');
        System.assertEquals('POL-11223344', policies[0].VRNA__Policy_Number__c, 'Policy number should match');
        System.assertEquals('Proposal', policies[0].VRNA__Status__c, 'Policy status should be Won');
        System.assertEquals(
            Date.valueOf('2025-08-01'),
            policies[0].VRNA__Effective_Date__c,
            'Effective date should match'
        );
        System.assertEquals(
            Date.valueOf('2027-01-01'),
            policies[0].VRNA__Expiration_Date__c,
            'Expiration date should match'
        );
        System.assertEquals(2000, policies[0].VRNA__Initial_Premium_Amount__c, 'Premium should match');
    }

    static User getTestUser() {
        User testUser = [SELECT Id FROM User WHERE Username = 'renegade.test@yopmail.com' LIMIT 1];
        return testUser;
    }

    private static RI_QuickSubmissionCAOPayload getPersonalCAOPayload(User testUser) {
        RI_QuickSubmissionCAOPayload.AccountDetails accountDetails = new RI_QuickSubmissionCAOPayload.AccountDetails();
        accountDetails.firstName = 'John';
        accountDetails.lastName = 'Doe';
        accountDetails.email = 'john.doe@test.com';
        accountDetails.mobilePhone = '8455625236';
        accountDetails.homePhone = '19523426215';
        accountDetails.leadSource = 'Others';
        RI_QuickSubmissionCAOPayload.AddressDetails address = new RI_QuickSubmissionCAOPayload.AddressDetails();
        address.street = '1234 Market Street';
        address.city = 'San Francisco';
        address.state = 'CA';
        address.postalCode = '94102';
        address.country = 'United States';
        accountDetails.address = address;

        Account carrierAcc = RI_TestUtility.createCarrierAccount('Progressive Carrier');
        carrierAcc.OwnerId = testUser.Id;
        insert carrierAcc;

        RI_QuickSubmissionCAOPayload.PolicyDetails policyDetails = new RI_QuickSubmissionCAOPayload.PolicyDetails();
        policyDetails.policyCoverageType = 'Flood';
        policyDetails.policyNumber = 'POL-12345678';
        policyDetails.carrier = carrierAcc.Id;
        policyDetails.effectiveDate = '2025-08-01';
        policyDetails.expirationDate = '2027-01-01';
        policyDetails.policyBoundDate = '2025-07-15';
        policyDetails.premium = '1200';
        policyDetails.wonQuoteOtherDetails = 'Test details';

        RI_QuickSubmissionCAOPayload payload = new RI_QuickSubmissionCAOPayload();
        payload.accountDetails = accountDetails;
        payload.policyDetails = policyDetails;
        payload.lob = 'Personal';
        payload.department = 'Personal';

        return payload;
    }

    private static RI_QuickSubmissionCAOPayload getCommercialCAOPayload(User testUser) {
        Account carrierAcc = RI_TestUtility.createCarrierAccount('Test Commercial Carrier');
        carrierAcc.OwnerId = testUser.Id;
        insert carrierAcc;

        RI_QuickSubmissionCAOPayload.AccountDetails accountDetails = new RI_QuickSubmissionCAOPayload.AccountDetails();
        accountDetails.firstName = 'Jane';
        accountDetails.lastName = 'Smith';
        accountDetails.email = 'jane.smith@testcompany.com';
        accountDetails.businessPhone = '5551112222';
        accountDetails.mobilePhone = '5553334444';
        accountDetails.leadSource = 'Events';
        accountDetails.companyName = 'Test Company Inc';
        accountDetails.dbaName = 'Test DBA Inc';
        accountDetails.dateBusinessStarted = '2020-01-01';

        RI_QuickSubmissionCAOPayload.AddressDetails address = new RI_QuickSubmissionCAOPayload.AddressDetails();
        address.street = '456 Business Ave';
        address.city = 'Business City';
        address.state = 'NY';
        address.postalCode = '10001';
        address.country = 'United States';
        accountDetails.address = address;

        RI_QuickSubmissionCAOPayload.PolicyDetails policyDetails = new RI_QuickSubmissionCAOPayload.PolicyDetails();
        policyDetails.policyCoverageType = 'General Liability';
        policyDetails.policyNumber = 'POL-87654321';
        policyDetails.effectiveDate = '2024-02-01';
        policyDetails.expirationDate = '2025-02-01';
        policyDetails.policyBoundDate = '2024-01-15';
        policyDetails.premium = '5000';
        policyDetails.wonQuoteOtherDetails = 'Commercial policy details';
        policyDetails.carrier = carrierAcc.Id;

        RI_QuickSubmissionCAOPayload payload = new RI_QuickSubmissionCAOPayload();
        payload.accountDetails = accountDetails;
        payload.policyDetails = policyDetails;
        payload.lob = 'Commercial';
        payload.department = 'Commercial';

        return payload;
    }

    private static RI_QuickSubmissionCAOPayload.PolicyDetails getPolicyDetails(User testUser) {
        Account carrierAcc = RI_TestUtility.createCarrierAccount('ExistingAccount Carrier');
        carrierAcc.OwnerId = testUser.Id;
        insert carrierAcc;

        RI_QuickSubmissionCAOPayload.PolicyDetails policyDetails = new RI_QuickSubmissionCAOPayload.PolicyDetails();
        policyDetails.policyCoverageType = 'Accident';
        policyDetails.policyNumber = 'POL-11223344';
        policyDetails.carrier = carrierAcc.Id;
        policyDetails.effectiveDate = '2025-08-01';
        policyDetails.expirationDate = '2027-01-01';
        policyDetails.policyBoundDate = '2025-07-15';
        policyDetails.premium = '2000';
        policyDetails.wonQuoteOtherDetails = 'Existing Account Policy Details';

        return policyDetails;
    }
}
