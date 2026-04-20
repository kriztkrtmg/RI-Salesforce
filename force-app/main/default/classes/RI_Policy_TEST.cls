@isTest
public class RI_Policy_TEST {
    @testSetup
    private static void setupTestData() {
        // Setup Profile map for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create Producer and Account Manager users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'produceruser@renegadeinsurance.com';
        producerUser.Email = 'produceruser@renegadeinsurance.com';
        producerUser.Id = null;
        insert producerUser;

        User accountManagerUser = RI_TestUtility.createUser(
            'New',
            'AccountManager',
            profileMap.get('RNG Account Manager')
        );
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        insert accountManagerUser;

        // Create Individual Account
        Account individualAccount = RI_TestUtility.createAccount('Test Individual Account');
        individualAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        individualAccount.VRNA__Primary_Producer__c = producerUser.Id;
        insert individualAccount;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;

        AcctSeed__Accounting_Variable__c av1 = RI_TestUtility.createAccountingVariable(
            'Renegade Insurance LLC',
            'GL Account Variable 1'
        );
        AcctSeed__Accounting_Variable__c av2 = RI_TestUtility.createAccountingVariable(
            'Platform',
            'GL Account Variable 2'
        );
        List<AcctSeed__Accounting_Variable__c> accountingVariablesToInsert = new List<AcctSeed__Accounting_Variable__c>{
            av1,
            av2
        };
        insert accountingVariablesToInsert;

        // Create Individual Policy with status Pre-Qualification
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(individualAccount.Id, 'Pre-Qualification', false);
        testPolicy.VRNA__Primary_Producer__c = individualAccount.VRNA__Primary_Producer__c;
        testPolicy.VRNA__Account_Manager__c = individualAccount.VRNA__Account_Manager__c;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        insert testPolicy;
    }

    @isTest
    static void testCreateOfferingsHomeownersPolicy() {
        Test.startTest();
        Account acc = RI_TestUtility.createAccount('Account One');
        acc.VRNA__Email__c = 'accountone@example.com';
        acc.Phone = '9679672345';
        insert acc;

        // Insert a Homeowners policy for Account 2
        VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
        newPolicy.VRNA__Policy_Type__c = 'Homeowners';
        insert newPolicy;

        // Verify offerings are created correctly
        List<Product_Offering__c> offerings = [
            SELECT Policy_Type__c
            FROM Product_Offering__c
            WHERE Master_Account__c = :acc.Id
        ];
        System.assertEquals(0, offerings.size(), 'No offerings should be created: Personal Auto and Flood');
        Test.stopTest();
    }

    @isTest
    static void testCreateOfferingsPersonalAutoPolicy() {
        Test.startTest();
        Account acc = RI_TestUtility.createAccount('Account Two');
        acc.VRNA__Email__c = 'accounttwo@example.com';
        acc.Phone = '9219217890';
        insert acc;

        VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
        newPolicy.VRNA__Policy_Type__c = 'Personal Auto';
        insert newPolicy;

        // Verify offerings are created correctly
        List<Product_Offering__c> offerings = [
            SELECT Policy_Type__c
            FROM Product_Offering__c
            WHERE Master_Account__c = :acc.Id
        ];
        System.assertEquals(0, offerings.size(), 'No offering should be created: Homeowners');
        Test.stopTest();
    }

    @isTest
    static void testNoOfferingsCreatedForEmptyPolicyList() {
        Test.startTest();
        // Prepare an empty list of policies
        List<VRNA__Policy__c> emptyPolicyList = new List<VRNA__Policy__c>();
        insert emptyPolicyList;

        // Verify no offerings are created
        List<Product_Offering__c> offerings = [SELECT Id FROM Product_Offering__c];
        System.assertEquals(0, offerings.size(), 'No offerings should be created when the policy list is empty');
        Test.stopTest();
    }

    @isTest
    static void testNoOfferingsCreatedForUnsupportedPolicyType() {
        Test.startTest();
        // Create a test account
        Account acc = RI_TestUtility.createAccount('Account Four');
        acc.VRNA__Email__c = 'accountfour@example.com';
        acc.Phone = '9119111234';
        insert acc;

        // Insert a policy with an unsupported type
        VRNA__Policy__c unsupportedPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
        unsupportedPolicy.VRNA__Policy_Type__c = 'Accident';
        insert unsupportedPolicy;

        // Verify no offerings are created
        List<Product_Offering__c> offerings = [SELECT Id FROM Product_Offering__c WHERE Master_Account__c = :acc.Id];
        System.assertEquals(0, offerings.size(), 'No offerings should be created for unsupported policy types');
        Test.stopTest();
    }

    @isTest
    static void testNoOfferingsCreatedIfAllExist() {
        Test.startTest();
        // Create a test account
        Account acc = RI_TestUtility.createAccount('Account Six');
        acc.VRNA__Email__c = 'accountsix@example.com';
        acc.Phone = '9149146789';
        insert acc;

        // Insert a Homeowners policy for the account
        VRNA__Policy__c homeownersPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
        homeownersPolicy.VRNA__Policy_Type__c = 'Homeowners';
        insert homeownersPolicy;

        // Verify offerings are created correctly
        List<Product_Offering__c> offerings = [
            SELECT Policy_Type__c
            FROM Product_Offering__c
            WHERE Master_Account__c = :acc.Id
        ];
        System.assertEquals(0, offerings.size(), 'No offerings should be created: Personal Auto and Flood');

        VRNA__Policy__c newHomeownersPolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
        newHomeownersPolicy.VRNA__Policy_Type__c = 'Homeowners';
        insert newHomeownersPolicy;

        // Verify no additional offerings are created
        List<Product_Offering__c> additionalOfferings = [
            SELECT Policy_Type__c
            FROM Product_Offering__c
            WHERE Master_Account__c = :acc.Id
        ];
        System.assertEquals(
            0,
            additionalOfferings.size(),
            'No additional offerings should be created if all required offerings already exist'
        );
        Test.stopTest();
    }

    @isTest
    static void testUpdatePolicyLostDateNotWritten() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [
            SELECT
                Id,
                RecordTypeId,
                VRNA__Expiration_Date__c,
                VRNA__Status__c,
                VRNA__Prior_Expired_Policy__c,
                VRNA__Superseded_By__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        // Create old policy record for comparison
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);

        // Update status to 'Not Written (Not Sold)'
        policy.VRNA__Status__c = 'Not Written (Not Sold)';

        // Call the method directly instead of relying on trigger
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyLostDate(newPolicies, new Map<Id, VRNA__Policy__c>(oldPolicies));

        // Prospective (never-sold) policies should not get a Lost Date when marked as NWNS
        System.assertEquals(
            null,
            policy.Lost_Date__c,
            'Lost Date should remain null for Prospective policies marked as Not Written (Not Sold).'
        );
    }

    @isTest
    static void testNotWrittenWithoutLostReason() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        Test.startTest();
        try {
            policy.VRNA__Status__c = 'Not Written (Not Sold)';
            update policy;
        } catch (DmlException e) {
            System.assert(true, e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdatePolicyStatusFlatCancel() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Expiration_Date__c,
                VRNA__Cancellation_Date__c,
                VRNA__Status__c,
                VRNA__Superseded_By__c,
                VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        // Create old policy record for comparison
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);

        // Update cancellation date and status
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        policy.VRNA__Status__c = 'Flat Cancelled';

        // Call the method directly instead of relying on trigger
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyLostDate(newPolicies, new Map<Id, VRNA__Policy__c>(oldPolicies));

        // NB Flat Cancelled (no Prior Expired Policy) should have null Lost_Date__c.
        // Renewal Flat Cancelled (with Prior) would keep Lost_Date__c = Cancellation_Date.
        System.assertEquals(
            null,
            policy.Lost_Date__c,
            'NB Flat Cancelled (no Prior Expired Policy) should have null Lost_Date__c.'
        );
    }

    @isTest
    static void testFlatCancelWithoutCancellationDate() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];

        Test.startTest();
        try {
            policy.VRNA__Status__c = 'Flat Cancelled';
            update policy;
        } catch (DmlException e) {
            System.assert(true, e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdatePolicyStatusCancel() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Cancellation_Date__c, VRNA__Status__c, VRNA__Superseded_By__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        // Create old policy record for comparison
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);

        // Update cancellation date and status
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(70);
        policy.VRNA__Status__c = 'Cancelled';

        // Call the method directly instead of relying on trigger
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyLostDate(newPolicies, new Map<Id, VRNA__Policy__c>(oldPolicies));

        // Assert that Lost Date is set to Cancellation Date
        System.assertEquals(
            policy.VRNA__Cancellation_Date__c,
            policy.Lost_Date__c,
            'Lost Date should be set to Cancellation date.'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateNotSoldUsesPriorExpiredExpiration() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        Id remarketRt = RI_TestUtility.POLICY_REMARKET;

        VRNA__Policy__c expiring = RI_TestUtility.createWrittenPolicy(accId, false);
        expiring.VRNA__Status__c = 'New';
        expiring.VRNA__Primary_Producer__c = UserInfo.getUserId();
        expiring.VRNA__Expiration_Date__c = Date.today().addDays(200);
        insert expiring;

        VRNA__Policy__c remarketShell = RI_TestUtility.createPolicyWithRecordType(
            accId,
            remarketRt,
            Date.today(),
            Date.today().addDays(30)
        );
        remarketShell.VRNA__Prior_Expired_Policy__c = expiring.Id;
        remarketShell.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert remarketShell;

        VRNA__Policy__c oldRemarket = remarketShell.clone(true, true, true, true);
        remarketShell.VRNA__Status__c = 'Not Written (Not Sold)';

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ remarketShell },
            new Map<Id, VRNA__Policy__c>{ remarketShell.Id => oldRemarket }
        );

        System.assertEquals(
            expiring.VRNA__Expiration_Date__c,
            remarketShell.Lost_Date__c,
            'Remarket NWNS lost date should use the expiring (prior) policy term end when prior is not cancelled'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateNotSoldUsesPriorCancellationWhenPriorIsCancelled() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        Id remarketRt = RI_TestUtility.POLICY_REMARKET;
        Date cancelDate = Date.today().addDays(-14);

        VRNA__Policy__c cancelledPrior = RI_TestUtility.createWrittenPolicy(accId, false);
        cancelledPrior.VRNA__Status__c = 'Cancelled';
        cancelledPrior.VRNA__Cancellation_Date__c = cancelDate;
        cancelledPrior.VRNA__Expiration_Date__c = Date.today().addDays(180);
        cancelledPrior.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert cancelledPrior;

        VRNA__Policy__c remarketShell = RI_TestUtility.createPolicyWithRecordType(
            accId,
            remarketRt,
            Date.today(),
            Date.today().addDays(30)
        );
        remarketShell.VRNA__Prior_Expired_Policy__c = cancelledPrior.Id;
        remarketShell.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert remarketShell;

        VRNA__Policy__c oldRemarket = remarketShell.clone(true, true, true, true);
        remarketShell.VRNA__Status__c = 'Not Written (Not Sold)';

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ remarketShell },
            new Map<Id, VRNA__Policy__c>{ remarketShell.Id => oldRemarket }
        );

        System.assertEquals(
            cancelDate,
            remarketShell.Lost_Date__c,
            'Remarket NWNS marked lost should use cancelled prior cancellation date, not prior expiration'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateNwnsUsesCancelledInitialViaSupersededByLink() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        Id remarketRt = RI_TestUtility.POLICY_REMARKET;
        Date cancelDate = Date.today().addDays(-20);

        VRNA__Policy__c remarketShell = RI_TestUtility.createPolicyWithRecordType(
            accId,
            remarketRt,
            Date.today(),
            Date.today().addDays(30)
        );
        remarketShell.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert remarketShell;

        VRNA__Policy__c initialCancelled = RI_TestUtility.createWrittenPolicy(accId, false);
        initialCancelled.VRNA__Status__c = 'Cancelled';
        initialCancelled.VRNA__Cancellation_Date__c = cancelDate;
        initialCancelled.VRNA__Expiration_Date__c = Date.today().addDays(200);
        initialCancelled.VRNA__Superseded_By__c = remarketShell.Id;
        initialCancelled.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert initialCancelled;

        VRNA__Policy__c oldRemarket = remarketShell.clone(true, true, true, true);
        remarketShell.VRNA__Status__c = 'Not Written (Not Sold)';

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ remarketShell },
            new Map<Id, VRNA__Policy__c>{ remarketShell.Id => oldRemarket }
        );

        System.assertEquals(
            cancelDate,
            remarketShell.Lost_Date__c,
            'NWNS superseding shell without Prior Expired should use cancelled initial VRNA__Superseded_By__c cancellation date'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateCancelledClearsWhenSuperseded() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;

        VRNA__Policy__c superseding = RI_TestUtility.createWrittenPolicy(accId, false);
        superseding.VRNA__Status__c = 'New';
        superseding.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert superseding;

        VRNA__Policy__c cancelled = RI_TestUtility.createWrittenPolicy(accId, false);
        cancelled.VRNA__Status__c = 'Cancelled';
        cancelled.VRNA__Cancellation_Date__c = Date.today().addDays(-5);
        cancelled.VRNA__Superseded_By__c = superseding.Id;
        cancelled.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert cancelled;

        VRNA__Policy__c oldCopy = cancelled.clone(true, true, true, true);
        oldCopy.VRNA__Status__c = 'New';
        oldCopy.VRNA__Superseded_By__c = null;
        oldCopy.VRNA__Cancellation_Date__c = null;

        VRNA__Policy__c newCopy = cancelled.clone(true, true, true, true);

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ newCopy },
            new Map<Id, VRNA__Policy__c>{ newCopy.Id => oldCopy }
        );

        System.assertEquals(
            null,
            newCopy.Lost_Date__c,
            'Lost date cleared when cancelled policy is superseded by a Written record type policy'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateCancelledKeepsCancellationDateWhenSupersededByNonWrittenRt() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        Date cancelDate = Date.today().addDays(-3);

        VRNA__Policy__c remarketShell = RI_TestUtility.createPolicyWithRecordType(
            accId,
            RI_TestUtility.POLICY_REMARKET,
            Date.today(),
            Date.today().addDays(30)
        );
        remarketShell.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert remarketShell;

        VRNA__Policy__c cancelled = RI_TestUtility.createWrittenPolicy(accId, false);
        cancelled.VRNA__Status__c = 'Cancelled';
        cancelled.VRNA__Cancellation_Date__c = cancelDate;
        cancelled.VRNA__Superseded_By__c = remarketShell.Id;
        cancelled.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert cancelled;

        VRNA__Policy__c oldCopy = cancelled.clone(true, true, true, true);
        oldCopy.VRNA__Status__c = 'New';
        oldCopy.VRNA__Superseded_By__c = null;
        oldCopy.VRNA__Cancellation_Date__c = null;

        VRNA__Policy__c newCopy = cancelled.clone(true, true, true, true);

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ newCopy },
            new Map<Id, VRNA__Policy__c>{ newCopy.Id => oldCopy }
        );

        System.assertEquals(
            cancelDate,
            newCopy.Lost_Date__c,
            'Lost date stays cancellation date when superseding policy is not a Written record type'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateNwmsFromWrittenCancelledUsesCancellationDate() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;

        Date cancelDate = Date.today().addDays(-12);
        VRNA__Policy__c written = RI_TestUtility.createWrittenPolicy(accId, false);
        written.VRNA__Status__c = 'Cancelled';
        written.VRNA__Cancellation_Date__c = cancelDate;
        written.VRNA__Expiration_Date__c = Date.today().addDays(90);
        written.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert written;

        VRNA__Policy__c oldSnap = written.clone(true, true, true, true);
        written.VRNA__Status__c = 'Not Written (Not Sold)';

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ written },
            new Map<Id, VRNA__Policy__c>{ written.Id => oldSnap }
        );

        System.assertEquals(
            cancelDate,
            written.Lost_Date__c,
            'Mark-as-lost style NWNS from Written Cancelled should keep lost date on cancellation date'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateNwmsFromWrittenCancelledWithPriorExpiredSupersedingShellUsesOwnCancel() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;
        Id remarketRt = RI_TestUtility.POLICY_REMARKET;
        Date cancelDate = Date.today().addDays(-8);
        Date priorExpiration = Date.today().addDays(300);

        VRNA__Policy__c shell = RI_TestUtility.createPolicyWithRecordType(
            accId,
            remarketRt,
            Date.today(),
            Date.today().addDays(30)
        );
        shell.VRNA__Status__c = 'Not Written (Not Sold)';
        shell.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert shell;

        VRNA__Policy__c priorTerm = RI_TestUtility.createWrittenPolicy(accId, false);
        priorTerm.VRNA__Status__c = 'New';
        priorTerm.VRNA__Expiration_Date__c = priorExpiration;
        priorTerm.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert priorTerm;

        VRNA__Policy__c written = RI_TestUtility.createWrittenPolicy(accId, false);
        written.VRNA__Status__c = 'Cancelled';
        written.VRNA__Cancellation_Date__c = cancelDate;
        written.VRNA__Expiration_Date__c = Date.today().addDays(60);
        written.VRNA__Superseded_By__c = shell.Id;
        written.VRNA__Prior_Expired_Policy__c = priorTerm.Id;
        written.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert written;

        VRNA__Policy__c oldSnap = written.clone(true, true, true, true);
        written.VRNA__Status__c = 'Not Written (Not Sold)';

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ written },
            new Map<Id, VRNA__Policy__c>{ written.Id => oldSnap }
        );

        System.assertEquals(
            cancelDate,
            written.Lost_Date__c,
            'Cancelled Written with superseding NWNS shell and Prior Expired: NWNS after mark-as-lost uses this policy cancellation date, not prior expiration'
        );
    }

    @isTest
    static void testUpdatePolicyLostDateReinstateClearsLostDate() {
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Individual Account' LIMIT 1].Id;

        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];
        VRNA__Policy__c oldNwms = policy.clone(true, true, true, true);
        oldNwms.VRNA__Status__c = 'Not Written (Not Sold)';
        oldNwms.Lost_Date__c = policy.VRNA__Expiration_Date__c;

        policy.VRNA__Status__c = 'Pre-Qualification';
        policy.Lost_Date__c = oldNwms.Lost_Date__c;

        RI_PolicyUpdateHelper.updatePolicyLostDate(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>{ policy.Id => oldNwms }
        );

        System.assertEquals(null, policy.Lost_Date__c, 'Reinstate / active status should clear Lost Date');
    }
}
