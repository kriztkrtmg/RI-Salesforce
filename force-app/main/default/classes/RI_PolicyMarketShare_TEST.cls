@isTest
public class RI_PolicyMarketShare_TEST {
    private static Id getProfileId(String name) {
        Profile profile = [SELECT Id, Name FROM Profile WHERE Name = :name LIMIT 1];
        return profile.Id;
    }

    /**
     * @description Helper method to set up all required fields for test policies
     * @param policy The policy record to set up
     * @param carrierId The carrier account Id
     * @param accountManagerId The account manager user Id
     * @return VRNA__Policy__c The configured policy record
     */
    private static VRNA__Policy__c setupPolicyFields(VRNA__Policy__c policy, Id carrierId, Id accountManagerId) {
        policy.VRNA__Effective_Date__c = Date.today().addDays(-10);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Account_Manager__c = accountManagerId;
        policy.VRNA__Billing_Frequency__c = 'Annual';
        policy.VRNA__Billing_Company__c = carrierId;
        policy.VRNA__Issuing_Carrier__c = carrierId;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        policy.VRNA__Address_1__c = 'Test Address';
        policy.VRNA__Package_Type__c = 'Monoline';
        policy.Initial_Amount_Collected__c = 100;
        policy.VRNA__Billing_Type__c = 'Direct';
        policy.VRNA__Department__c = 'Personal';
        policy.VRNA__Agency_Code__c = '123123';
        policy.VRNA__Postal_Code__c = '12345';
        policy.Approval_Status__c = 'Draft';
        policy.Date_Bound__c = Date.today();
        policy.VRNA__City__c = 'Test City';
        policy.VRNA__State_txt__c = 'GA';
        policy.Payment_Type__c = 'Cash';
        policy.VRNA__Status__c = 'New';
        policy.Pay_Mode__c = 'Manual';
        policy.VRNA__House__c = true;
        policy.CCV_Policy__c = false;

        policy.Risk_Address__Street__s = '123 Main St';
        policy.Risk_Address__City__s = 'Atlanta';
        policy.Risk_Address__PostalCode__s = '30301';
        policy.Risk_Address__StateCode__s = 'GA';

        return policy;
    }

    @TestSetup
    static void setupData() {
        Id amProfileId = getProfileId('RNG Account Manager');

        User amUser = RI_TestUtility.createUser('New', 'AccountManager', amProfileId);
        amUser.Username = 'amUser@renegadeinsurance.com';
        amUser.Email = 'amUser@renegadeinsurance.com';
        amUser.Id = null;
        amUser.VRNA__Account_Manager__c = true;
        insert amUser;

        Account acct = RI_TestUtility.createAccount('Test Account1');
        Account carrierAcct1 = RI_TestUtility.createCarrierAccount('Carrier Account1');
        Account carrierAcct2 = RI_TestUtility.createCarrierAccount('Carrier Account2');
        List<Account> accounts = new List<Account>{ acct, carrierAcct1, carrierAcct2 };
        insert accounts;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        for (Integer i = 1; i <= 4; i++) {
            VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(acct.Id, false);
            policy.VRNA__Policy_Number__c = 'TEST PN ' + i;
            policies.add(policy);
        }
        policies[0] = setupPolicyFields(policies[0], carrierAcct1.Id, amUser.Id);
        policies[1] = setupPolicyFields(policies[1], carrierAcct1.Id, amUser.Id);
        policies[2] = setupPolicyFields(policies[2], carrierAcct1.Id, amUser.Id);
        policies[3] = setupPolicyFields(policies[3], carrierAcct2.Id, amUser.Id);

        insert policies;

        // Inserted for code coverage of record deletion method.
        Policy_Market_Share__c pms = RI_TestUtility.createPolicyMarketShare(carrierAcct2.Id);
        insert pms;
    }

    @isTest
    static void testPolicyMarketShareInitial() {
        Test.startTest();

        // Run the batch job
        RI_PolicyMarketShare batchJob = new RI_PolicyMarketShare();
        Database.executeBatch(batchJob);

        Test.stopTest();

        // After the batch job completes, query the results
        List<Policy_Market_Share__c> marketShares = [
            SELECT Account__c, Policy_Type__c, State__c, Market_Share__c, Account__r.Name
            FROM Policy_Market_Share__c
            ORDER BY Market_Share__c DESC
        ];

        // There should be market share records
        System.assertNotEquals(0, marketShares.size(), 'Market share records should be created');

        // Get carrier account IDs for verification
        Map<Id, Account> carriers = new Map<Id, Account>([SELECT Id, Name FROM Account WHERE Name LIKE 'Carrier%']);

        // Verify carriers exist
        System.assertEquals(2, carriers.size(), 'Should have 2 carrier accounts');

        // Get carrier IDs by name for easier assertions
        Id carrier1Id = null;
        Id carrier2Id = null;
        for (Account acc : carriers.values()) {
            if (acc.Name == 'Carrier Account1') {
                carrier1Id = acc.Id;
            }
            if (acc.Name == 'Carrier Account2') {
                carrier2Id = acc.Id;
            }
        }

        // Find market share records for each carrier
        Policy_Market_Share__c carrier1Share = null;
        Policy_Market_Share__c carrier2Share = null;

        for (Policy_Market_Share__c share : marketShares) {
            if (share.Account__c == carrier1Id) {
                carrier1Share = share;
            }
            if (share.Account__c == carrier2Id) {
                carrier2Share = share;
            }
        }

        // Verify both carriers have market share records
        System.assertNotEquals(null, carrier1Share, 'Carrier1 should have a market share record');
        System.assertNotEquals(null, carrier2Share, 'Carrier2 should have a market share record');

        // Verify correct market share percentages (3 policies for carrier1, 1 policy for carrier2)
        System.assertEquals(75.00, carrier1Share.Market_Share__c, 'Carrier1 should have 75% market share');
        System.assertEquals(25.00, carrier2Share.Market_Share__c, 'Carrier2 should have 25% market share');
    }
}
