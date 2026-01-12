@isTest
public class RI_Policy_WrittenRestriction_TEST {
    // @TestSetup
    // static void setupTestData() {
    // String billingMessage = RI_Policy_WrittenRestriction.billingMessage;
    // String taskMessage = RI_Policy_WrittenRestriction.taskMessage;
    // }

    @isTest
    public static void testPolicyWrittenRestriction() {
        // Test basic policy written restriction functionality
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = createTestPolicy(account.Id, carrierAccount.Id);
        insert policy;

        Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
        proposedCarrier.Status__c = 'Won';
        insert proposedCarrier;

        // Verify test data was created successfully
        System.assertNotEquals(null, policy.Id, 'Policy should be created successfully');
        System.assertNotEquals(null, proposedCarrier.Id, 'Proposed carrier should be created successfully');
    }

    @isTest
    public static void testPolicyWithoutBilling() {
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = createTestPolicy(account.Id, carrierAccount.Id);
        insert policy;

        // Create old policy map for testing
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy = policy.clone(true, true, true, true);
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy);

        // Call the method directly instead of relying on trigger
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check if the error was added
        // Boolean hasBillingError = false;
        // for (VRNA__Policy__c p : policiesToTest) {
        //     if (p.hasErrors()) {
        //         for (Database.Error error : p.getErrors()) {
        //             if (error.getMessage().contains(RI_Policy_WrittenRestriction.billingMessage)) {
        //                 hasBillingError = true;
        //                 break;
        //             }
        //         }
        //     }
        // }

        // System.assert(hasBillingError, 'Expected billing validation error was not found.');

        // Check if the status was changed to Pending (instead of error)
        System.assertEquals(
            'Pending',
            policiesToTest[0].VRNA__Status__c,
            'Policy status should be changed to Pending when billing is missing.'
        );
    }

    @isTest
    public static void testPolicyWithBillingButNoTask() {
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = createTestPolicy(account.Id, carrierAccount.Id);
        insert policy;

        // Create billing infrastructure
        AcctSeed__Accounting_Period__c accountingPeriod = RI_TestUtility.createAccountingPeriod();
        insert accountingPeriod;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        insert ledger;

        // Create billing for policy
        AcctSeed__Billing__c billing = RI_TestUtility.createBilling(
            account.Id,
            policy.Id,
            accountingPeriod.Id,
            billingFormat.Id,
            ledger.Id
        );
        insert billing;

        // Update old policy map to include billing
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy = policy.clone(true, true, true, true);
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy);

        // Call the method directly
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check if the task error was added
        // Boolean hasTaskError = false;
        // for (VRNA__Policy__c p : policiesToTest) {
        //     if (p.hasErrors()) {
        //         for (Database.Error error : p.getErrors()) {
        //             if (error.getMessage().contains(RI_Policy_WrittenRestriction.taskMessage)) {
        //                 hasTaskError = true;
        //                 break;
        //             }
        //         }
        //     }
        // }
        // System.assert(hasTaskError, 'Expected task validation error was not found.');

        // Check if the status was changed to Pending (instead of error)
        System.assertEquals(
            'Pending',
            policiesToTest[0].VRNA__Status__c,
            'Policy status should be changed to Pending when task is missing.'
        );
    }

    @isTest
    public static void testPolicyWithIncompleteTask() {
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = createTestPolicy(account.Id, carrierAccount.Id);
        insert policy;

        // Create billing infrastructure
        AcctSeed__Accounting_Period__c accountingPeriod = RI_TestUtility.createAccountingPeriod();
        insert accountingPeriod;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        insert ledger;

        // Create billing for policy
        AcctSeed__Billing__c billing = RI_TestUtility.createBilling(
            account.Id,
            policy.Id,
            accountingPeriod.Id,
            billingFormat.Id,
            ledger.Id
        );
        insert billing;

        // Create Payment_Collection_Pending task
        Task pcpTask = RI_TestUtility.createPCPTask(policy.Id);
        insert pcpTask;

        // Update old policy map to include billing
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy = policy.clone(true, true, true, true);
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy);

        // Call the method directly
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check if the task error was added (task exists but not completed)
        // Boolean hasIncompleteTaskError = false;
        // for (VRNA__Policy__c p : policiesToTest) {
        //     if (p.hasErrors()) {
        //         for (Database.Error error : p.getErrors()) {
        //             if (error.getMessage().contains(RI_Policy_WrittenRestriction.taskMessage)) {
        //                 hasIncompleteTaskError = true;
        //                 break;
        //             }
        //         }
        //     }
        // }
        // System.assert(hasIncompleteTaskError, 'Expected incomplete task validation error was not found.');

        // Check if the status was changed to Pending (task exists but not completed)
        System.assertEquals(
            'Pending',
            policiesToTest[0].VRNA__Status__c,
            'Policy status should be changed to Pending when task is incomplete.'
        );
    }

    @isTest
    public static void testPolicyWithCompletedTask() {
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = createTestPolicy(account.Id, carrierAccount.Id);
        insert policy;

        // Create billing infrastructure
        AcctSeed__Accounting_Period__c accountingPeriod = RI_TestUtility.createAccountingPeriod();
        insert accountingPeriod;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        insert ledger;

        // Create billing for policy
        AcctSeed__Billing__c billing = RI_TestUtility.createBilling(
            account.Id,
            policy.Id,
            accountingPeriod.Id,
            billingFormat.Id,
            ledger.Id
        );
        insert billing;

        // Create and complete Payment_Collection_Pending task
        Task pcpTask = RI_TestUtility.createPCPTask(policy.Id);
        pcpTask.Payment_Method__c = 'Cash';
        pcpTask.Pay_Mode__c = 'Manual';
        pcpTask.Initial_Amount_Collected__c = 100;
        insert pcpTask;
        pcpTask.Status = 'Completed';
        update pcpTask;

        // Update old policy map to include billing
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy = policy.clone(true, true, true, true);
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy);

        // Call the method directly - should not add any errors
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check that no errors were added (validation should pass)
        Boolean hasNoErrors = true;
        for (VRNA__Policy__c p : policiesToTest) {
            if (p.hasErrors()) {
                hasNoErrors = false;
                break;
            }
        }
        System.assert(hasNoErrors, 'No validation errors should be present when all conditions are met.');
    }

    @isTest
    public static void testPolicyWrittenRestrictionWithNonAgencyBilling() {
        // Test that the restriction doesn't apply to non-agency billing policies
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(account.Id, false);
        policy.VRNA__Billing_Frequency__c = 'Annual';
        policy.VRNA__Billing_Type__c = 'Carrier'; // Non-agency billing
        policy.VRNA__Status__c = 'Pending';
        insert policy;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy = policy.clone(true, true, true, true);
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy);

        // Call the method directly - should not add any errors for non-agency billing
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check that no errors were added
        Boolean hasNoErrors = true;
        for (VRNA__Policy__c p : policiesToTest) {
            if (p.hasErrors()) {
                hasNoErrors = false;
                break;
            }
        }
        System.assert(hasNoErrors, 'No validation errors should be present for non-agency billing policies.');
    }

    @isTest
    public static void testPolicyWrittenRestrictionWithNonAnnualBilling() {
        // Test that the restriction doesn't apply to non-annual billing policies
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(account.Id, false);
        policy.VRNA__Billing_Frequency__c = 'Monthly'; // Non-annual billing
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.VRNA__Status__c = 'Pending';
        insert policy;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy = policy.clone(true, true, true, true);
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy);

        // Call the method directly - should not add any errors for non-annual billing
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check that no errors were added
        Boolean hasNoErrors = true;
        for (VRNA__Policy__c p : policiesToTest) {
            if (p.hasErrors()) {
                hasNoErrors = false;
                break;
            }
        }
        System.assert(hasNoErrors, 'No validation errors should be present for non-annual billing policies.');
    }

    // Helper method
    private static VRNA__Policy__c createTestPolicy(Id accountId, Id carrierAccountId) {
        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(accountId, false);
        policy.VRNA__House__c = true;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.Offered_300K_Personal_Liability_limit__c = 'Yes';
        policy.VRNA__Billing_Company__c = carrierAccountId;
        policy.VRNA__Policy_Number__c = 'TEST123';
        policy.Initial_Amount_Collected__c = 100;
        policy.VRNA__Agency_Code__c = '123123';
        policy.Payment_Type__c = 'Cash';
        policy.Pay_Mode__c = 'Manual';
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        policy.VRNA__Billing_Frequency__c = 'Annual';
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.VRNA__Status__c = 'Pending';
        return policy;
    }
}
