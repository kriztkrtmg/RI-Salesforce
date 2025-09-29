@isTest
@SuppressWarnings('PMD.ExcessiveParameterList')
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
        System.assertEquals('9523426215', account.Phone, 'Mobile phone should be set');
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
        accountDetails.homePhone = '9523426215';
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

        return policyDetails;
    }

    @isTest
    static void testCheckDuplicateAccountPersonalNotFound() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickSubmissionService.checkDuplicateAccount(
                'Jane',
                'Smith',
                '',
                'jane.smith@test.com',
                '5559876543',
                'Personal'
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should not find duplicate account');
            System.assertEquals(null, result.duplicateAccount, 'Duplicate account should be null');
            System.assertEquals(null, result.policies, 'Policies should be null');
        }
    }

    @isTest
    static void testCheckDuplicateAccountCommercialNotFound() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickSubmissionService.checkDuplicateAccount(
                '',
                '',
                'New Company Inc',
                'new@company.com',
                '5559876543',
                'Commercial'
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should not find duplicate account');
            System.assertEquals(null, result.duplicateAccount, 'Duplicate account should be null');
            System.assertEquals(null, result.policies, 'Policies should be null');
        }
    }

    @isTest
    static void testCheckDuplicateAccountPersonalPhoneOnly() {
        User testUser = getTestUser();

        // Create existing personal account with phone only
        Account existingAccount = createPersonalAccount('John', 'Doe', '', '5551234567', testUser);

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickSubmissionService.checkDuplicateAccount(
                'John',
                'Doe',
                '',
                '',
                '5551234567',
                'Personal'
            );
            Test.stopTest();

            System.assertEquals(true, result.hasDuplicate, 'Should find duplicate account with phone only');
            System.assertEquals(
                existingAccount.Id,
                result.duplicateAccount.Id,
                'Should return the correct duplicate account'
            );
        }
    }

    @isTest
    static void testCheckDuplicateAccountPersonalEmailOnly() {
        User testUser = getTestUser();

        // Create existing personal account with email only
        Account existingAccount = createPersonalAccount('John', 'Doe', 'john.doe@test.com', '', testUser);

        System.runAs(testUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickSubmissionService.checkDuplicateAccount(
                'John',
                'Doe',
                '',
                'john.doe@test.com',
                '',
                'Personal'
            );
            Test.stopTest();

            System.assertEquals(true, result.hasDuplicate, 'Should find duplicate account with email only');
            System.assertEquals(
                existingAccount.Id,
                result.duplicateAccount.Id,
                'Should return the correct duplicate account'
            );
        }
    }

    @isTest
    static void testCheckDuplicateAccountInvalidInputs() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();

            // Test with missing required fields for Personal
            RI_QuickSubmissionService.DuplicateAccountResult result1 = RI_QuickSubmissionService.checkDuplicateAccount(
                '',
                'Doe',
                '',
                'john.doe@test.com',
                '5551234567',
                'Personal'
            );
            System.assertEquals(false, result1.hasDuplicate, 'Should not find duplicate with missing first name');

            // Test with missing required fields for Commercial
            RI_QuickSubmissionService.DuplicateAccountResult result2 = RI_QuickSubmissionService.checkDuplicateAccount(
                '',
                '',
                '',
                'test@company.com',
                '5551234567',
                'Commercial'
            );
            System.assertEquals(false, result2.hasDuplicate, 'Should not find duplicate with missing company name');

            // Test with invalid department
            RI_QuickSubmissionService.DuplicateAccountResult result3 = RI_QuickSubmissionService.checkDuplicateAccount(
                'John',
                'Doe',
                '',
                'john.doe@test.com',
                '5551234567',
                'Invalid'
            );
            System.assertEquals(false, result3.hasDuplicate, 'Should not find duplicate with invalid department');

            Test.stopTest();
        }
    }

    @isTest
    static void testCheckDuplicateAccountRecordTypeFiltering() {
        User testUser = getTestUser();

        // Create personal account
        Account personalAccount = createPersonalAccount('John', 'Doe', 'john.doe@test.com', '5551234567', testUser);

        // Create commercial account with same name but different record type
        Account commercialAccount = createCommercialAccount('John Doe', 'john.doe@test.com', '5551234567', testUser);

        System.runAs(testUser) {
            Test.startTest();

            // Search for personal account - should only find personal
            RI_QuickSubmissionService.DuplicateAccountResult personalResult = RI_QuickSubmissionService.checkDuplicateAccount(
                'John',
                'Doe',
                '',
                'john.doe@test.com',
                '5551234567',
                'Personal'
            );
            System.assertEquals(true, personalResult.hasDuplicate, 'Should find personal duplicate');
            System.assertEquals(
                personalAccount.Id,
                personalResult.duplicateAccount.Id,
                'Should return personal account'
            );

            // Search for commercial account - should only find commercial
            RI_QuickSubmissionService.DuplicateAccountResult commercialResult = RI_QuickSubmissionService.checkDuplicateAccount(
                '',
                '',
                'John Doe',
                'john.doe@test.com',
                '5551234567',
                'Commercial'
            );
            System.assertEquals(true, commercialResult.hasDuplicate, 'Should find commercial duplicate');
            System.assertEquals(
                commercialAccount.Id,
                commercialResult.duplicateAccount.Id,
                'Should return commercial account'
            );

            Test.stopTest();
        }
    }

    // ========== HELPER METHODS FOR DUPLICATE TESTS ==========

    private static Account createPersonalAccount(
        String firstName,
        String lastName,
        String email,
        String phone,
        User owner
    ) {
        Account account = new Account();
        account.Name = firstName + ' ' + lastName;
        account.VRNA__First_Name__c = firstName;
        account.VRNA__Last_Name__c = lastName;
        account.VRNA__Email__c = email;
        account.Phone = phone;
        account.Normalized_Phone__c = phone;

        // Get Personal/Individual record type
        List<RecordType> personalRecordTypes = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account' AND DeveloperName LIKE '%Individual%'
            LIMIT 1
        ];
        if (!personalRecordTypes.isEmpty()) {
            account.RecordTypeId = personalRecordTypes[0].Id;
        }

        account.OwnerId = owner.Id;
        account.ShippingCountry = 'United States';
        account.ShippingStateCode = 'CA';
        account.ShippingCity = 'San Francisco';
        account.ShippingStreet = '123 Test Street';
        account.ShippingPostalCode = '94102';
        insert account;
        return account;
    }

    private static Account createCommercialAccount(String companyName, String email, String phone, User owner) {
        Account account = new Account();
        account.Name = companyName;
        account.VRNA__Email__c = email;
        account.Phone = phone;
        account.Normalized_Phone__c = phone;

        // Get Business/Commercial record type
        List<RecordType> businessRecordTypes = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account' AND DeveloperName LIKE '%Business%'
            LIMIT 1
        ];
        if (!businessRecordTypes.isEmpty()) {
            account.RecordTypeId = businessRecordTypes[0].Id;
        }

        account.OwnerId = owner.Id;
        account.ShippingCountry = 'United States';
        account.ShippingStateCode = 'CA';
        account.ShippingCity = 'San Francisco';
        account.ShippingStreet = '123 Business Street';
        account.ShippingPostalCode = '94102';
        insert account;
        return account;
    }

    private static VRNA__Policy__c createPolicy(Id accountId, String policyType, User owner) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.VRNA__Policy_Type__c = policyType;
        policy.VRNA__Policy_Number__c = 'POL-' + String.valueOf(Math.random()).substring(2, 10);
        policy.VRNA__Status__c = 'Active';
        policy.VRNA__Effective_Date__c = Date.today();
        policy.VRNA__Expiration_Date__c = Date.today().addYears(1);
        policy.VRNA__Initial_Premium_Amount__c = 1000;
        policy.VRNA__Primary_Producer__c = owner.Id;

        // Get Policy record type - try Personal Lines first, then Commercial
        List<RecordType> policyRecordTypes = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName LIKE '%Prospective_PL%'
            LIMIT 1
        ];
        if (policyRecordTypes.isEmpty()) {
            policyRecordTypes = [
                SELECT Id
                FROM RecordType
                WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName LIKE '%Prospective%'
                LIMIT 1
            ];
        }
        if (!policyRecordTypes.isEmpty()) {
            policy.RecordTypeId = policyRecordTypes[0].Id;
        }

        insert policy;
        return policy;
    }

    @IsTest
    static void testCheckDuplicatePolicyDuplicateFound() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');

        // Create test carrier
        Account testCarrier = RI_TestUtility.createCarrierAccount('Test Carrier');
        insert testCarrier;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-12345678',
            VRNA__Issuing_Carrier__c = testCarrier.Id,
            VRNA__Policy_Type__c = 'Personal Auto',
            VRNA__Effective_Date__c = Date.today(),
            VRNA__Expiration_Date__c = Date.today().addDays(365),
            RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Written_PL')
                .getRecordTypeId()
        );
        insert testPolicy;

        // Call the method to populate Duplicate_Identifier__c
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(new List<VRNA__Policy__c>{ testPolicy });
        update testPolicy;

        Test.startTest();
        RI_QuickSubmissionService.DuplicatePolicyResult result = RI_QuickSubmissionService.checkDuplicatePolicy(
            'POL-12345678',
            String.valueOf(Date.today()),
            testCarrier.Id,
            'Personal Auto'
        );
        Test.stopTest();

        System.assertEquals(true, result.hasDuplicate, 'Should find duplicate policy');
        System.assertNotEquals(null, result.duplicatePolicy, 'Duplicate policy should not be null');
        System.assertEquals(
            testPolicy.VRNA__Policy_Number__c,
            result.duplicatePolicy.VRNA__Policy_Number__c,
            'Policy numbers should match'
        );
    }

    @IsTest
    static void testCheckDuplicatePolicyNoDuplicate() {
        // Create test carrier
        Account testCarrier = RI_TestUtility.createCarrierAccount('Test Carrier');
        insert testCarrier;

        Test.startTest();
        RI_QuickSubmissionService.DuplicatePolicyResult result = RI_QuickSubmissionService.checkDuplicatePolicy(
            'POL-NOTEXIST',
            String.valueOf(Date.today()),
            testCarrier.Id,
            'Personal Auto'
        );
        Test.stopTest();

        System.assertEquals(false, result.hasDuplicate, 'Should not find duplicate policy');
        System.assertEquals(null, result.duplicatePolicy, 'Duplicate policy should be null');
    }
}
