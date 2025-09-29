@isTest
@SuppressWarnings('PMD.NcssMethodCount')
public class RI_CustomerSegmentationScheduler_TEST {
    static User producerUser;
    static User accountManagerUser;
    static Account carrierAccount;
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();

    @testSetup
    static void setupData() {
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        // Create Users
        createUsers();

        // Create Accounts ac
        policies = createAccountsAndPolicies();

        // Create Proposed Carriers
        createProposedCarriers(policies);
    }

    // Helper methods
    static void createUsers() {
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create users
        producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'producerUser@renegadeinsurance.com';
        producerUser.Email = 'producerUser@renegadeinsurance.com';
        producerUser.Id = null;
        producerUser.VRNA__Producer__c = true;
        insert producerUser;

        accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        insert accountManagerUser;
    }

    static List<VRNA__Policy__c> createAccountsAndPolicies() {
        List<Account> accounts = addAccounts();
        carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        accounts.add(carrierAccount);

        String randomSuffix = String.valueOf(Crypto.getRandomInteger()).replace('-', '').substring(0, 6);

        Account accountWithoutPolicy = RI_TestUtility.createAccount('Account Without Policy');
        accountWithoutPolicy.VRNA__Email__c = '1user' + randomSuffix + '@test1mail.com';
        accountWithoutPolicy.Phone = '+1-666-' + String.valueOf(Math.mod(Crypto.getRandomInteger(), 9000) + 1000);
        accounts.add(accountWithoutPolicy);

        insert accounts;

        List<Decimal> premiums = new List<Decimal>{
            800,
            1200,
            950,
            1500,
            2200,
            1100,
            3000,
            2750,
            1800,
            1250,
            1600,
            1900,
            1050,
            2400,
            1350
        };

        // Step 3: Define 15 specific sets of dates
        List<Date> effectiveDates = new List<Date>{
            Date.today().addYears(-1),
            Date.today().addYears(-3),
            Date.today().addYears(-5),
            Date.today().addYears(-1),
            Date.today().addYears(-2),
            Date.today().addYears(-5),
            Date.today().addYears(-2),
            Date.today().addYears(-4),
            Date.today().addYears(-3),
            Date.today().addYears(-1),
            Date.today().addYears(-3),
            Date.today().addYears(-4),
            Date.today().addYears(-3),
            Date.today().addYears(-2),
            Date.today().addYears(-5)
        };

        List<Date> expirationDates = new List<Date>{
            Date.today().addYears(2),
            Date.today().addYears(1),
            Date.today().addYears(5),
            Date.today().addYears(3),
            Date.today().addYears(2),
            Date.today().addYears(3),
            Date.today().addYears(2),
            Date.today().addYears(4),
            Date.today().addYears(2),
            Date.today().addYears(1),
            Date.today().addYears(3),
            Date.today().addYears(1),
            Date.today().addYears(4),
            Date.today().addYears(2),
            Date.today().addYears(3)
        };

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        for (Integer i = 0; i < 10; i++) {
            Account acc = accounts[i];
            String randomSuffix2 = String.valueOf(Crypto.getRandomInteger()).replace('-', '').substring(0, 6);
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
            policy.VRNA__Policy_Number__c = 'POL-' + String.valueOf(10034 + randomSuffix2);
            policy.VRNA__Effective_Date__c = effectiveDates[i];
            policy.VRNA__Expiration_Date__c = expirationDates[i];
            policy.VRNA__Date_First_Written__c = effectiveDates[i].addDays(13);
            policy.Date_Bound__c = effectiveDates[i].addDays(13);
            policy.VRNA__Initial_Premium_Amount__c = premiums[i];
            policy.VRNA__Account_Manager__c = accountManagerUser.Id;
            policy.VRNA__Department__c = 'Personal';
            policy.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy.VRNA__Branch__c = 'Platform';
            policy.VRNA__House__c = true;
            policy.Approval_Status__c = 'Submitted';
            policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy.VRNA__Agency_Code__c = 'test';
            policy.VRNA__Billing_Company__c = carrierAccount.Id;
            policy.VRNA__Billing_Type__c = 'Direct';
            policy.Payment_Type__c = 'Cash';
            policy.VRNA__Status__c = 'Pre-Qualification';

            if (i == 4 || i == 7 || i == 9) {
                policy.Cross_Sell__c = true;
            }
            if (i == 3 || i == 6 || i == 9) {
                for (Integer j = 0; j < 3; j++) {
                    VRNA__Policy__c extraPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
                    extraPolicy.VRNA__Effective_Date__c = effectiveDates[i].addYears(j);
                    extraPolicy.VRNA__Expiration_Date__c = expirationDates[i].addYears(j);
                    extraPolicy.VRNA__Date_First_Written__c = effectiveDates[i].addYears(j).addDays(13);
                    policies.add(createExtraPolicy(extraPolicy, effectiveDates[i], premiums[i]));
                }
            }

            policies.add(policy);
            acc.VRNA__Total_In_Force_PL_Policies__c++;
        }

        update accounts;
        insert policies;

        return policies;
    }

    static List<Account> addAccounts() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 10; i++) {
            String randomSuffix = String.valueOf(Crypto.getRandomInteger()).replace('-', '').substring(0, 6);
            Account acc = RI_TestUtility.createAccount('Test Account ' + i);
            acc.VRNA__Email__c = 'user' + randomSuffix + '@testmail.com';
            acc.VRNA__Total_In_Force_PL_Policies__c = 0; // can be updated later
            acc.Phone = '+1-555-' + String.valueOf(Math.mod(Crypto.getRandomInteger(), 9000) + 1000);

            accounts.add(acc);
        }
        return accounts;
    }

    static void createProposedCarriers(List<VRNA__Policy__c> policies) {
        List<Proposed_Carrier__c> proposedCarriers = new List<Proposed_Carrier__c>();
        for (VRNA__Policy__c policy : policies) {
            Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(
                policy.VRNA__Account__c,
                policy.Id
            );
            proposedCarrier.Status__c = 'Won';
            proposedCarrier.Carrier_Name__c = carrierAccount.Id;
            proposedCarriers.add(proposedCarrier);
            policy.VRNA__Status__c = 'New';
            policy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        }

        insert proposedCarriers;
        update policies;
    }

    static VRNA__Policy__c createExtraPolicy(VRNA__Policy__c policy, Date effectiveDate, Decimal premium) {
        String randomSuffix = String.valueOf(Crypto.getRandomInteger()).replace('-', '').substring(0, 6);
        policy.VRNA__Policy_Number__c = 'EXTRA-POL-' + String.valueOf(10001 + randomSuffix);
        policy.Date_Bound__c = effectiveDate.addYears(1).addDays(13);
        policy.VRNA__Initial_Premium_Amount__c = premium + 200;
        policy.VRNA__Account_Manager__c = accountManagerUser.Id;
        policy.VRNA__Department__c = 'Personal';
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__House__c = true;
        policy.Approval_Status__c = 'Submitted';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Agency_Code__c = 'test';
        policy.VRNA__Billing_Company__c = carrierAccount.Id;
        policy.VRNA__Billing_Type__c = 'Direct';
        policy.Payment_Type__c = 'Cash';
        policy.VRNA__Status__c = 'Pre-Qualification';
        policy.Cross_Sell__c = true;

        return policy;
    }

    @isTest
    static void testBatchExecution() {
        Test.startTest();
        RI_CustomerSegmentationScheduler scheduler = new RI_CustomerSegmentationScheduler(false, new List<Id>());
        Database.executeBatch(scheduler);
        Test.stopTest();

        Account sampleAcc = [
            SELECT
                Customer_Segmentation_Life_Time_Value__c,
                Customer_Segmentation_Policy_Density__c,
                Customer_Segmentation_PolicyDensity_Cate__c,
                Customer_Segmentation_Cross_Sell_Count__c,
                Customer_Segmentation_Crosssell_Category__c,
                Customer_Segmentation_Annual_Premium__c
            FROM Account
            WHERE Name = 'Test Account 0'
            LIMIT 1
        ];

        VRNA__Policy__c policyRecord = [
            SELECT VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Cross_Sell__c = TRUE
            LIMIT 1
        ];

        if (policyRecord != null && policyRecord.VRNA__Account__c != null) {
            Account sampleAcc2 = [
                SELECT Customer_Segmentation_Cross_Sell_Count__c, Customer_Segmentation_Crosssell_Category__c
                FROM Account
                WHERE Id = :policyRecord.VRNA__Account__c
                LIMIT 1
            ];

            System.assertNotEquals(
                null,
                sampleAcc2.Customer_Segmentation_Crosssell_Category__c,
                'Crosssell Category should be calculated'
            );
            System.assertNotEquals(
                null,
                sampleAcc2.Customer_Segmentation_Cross_Sell_Count__c,
                'Crosssell Count should be calculated'
            );
        }

        Account sampleAcc3 = [
            SELECT
                Customer_Segmentation_Life_Time_Value__c,
                Customer_Segmentation_Policy_Density__c,
                Customer_Segmentation_Annual_Premium__c
            FROM Account
            WHERE Name = 'Account Without Policy'
            LIMIT 1
        ];

        System.assertNotEquals(null, sampleAcc.Customer_Segmentation_Annual_Premium__c, 'Premium should be calculated');
        System.assertNotEquals(null, sampleAcc.Customer_Segmentation_Life_Time_Value__c, 'LTV should be calculated');
        System.assertNotEquals(null, sampleAcc.Customer_Segmentation_Policy_Density__c, 'Policy density should be set');
        System.assertNotEquals(
            null,
            sampleAcc.Customer_Segmentation_PolicyDensity_Cate__c,
            'Policy density category should be set'
        );
        System.assertNotEquals(
            null,
            sampleAcc.Customer_Segmentation_Crosssell_Category__c,
            'Policy cross sell category should be set'
        );

        System.assertEquals(
            null,
            sampleAcc3.Customer_Segmentation_Annual_Premium__c,
            'Premium should not be calculated'
        );
        System.assertEquals(null, sampleAcc3.Customer_Segmentation_Life_Time_Value__c, 'LTV should not be calculated');
        System.assertEquals(
            null,
            sampleAcc3.Customer_Segmentation_Policy_Density__c,
            'Policy density should not be set'
        );
    }
}
