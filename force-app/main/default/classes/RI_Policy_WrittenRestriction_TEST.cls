@isTest
public class RI_Policy_WrittenRestriction_TEST {
    @isTest
    public static void testPolicyWrittenRestriction() {
        String billingMessage = RI_Policy_WrittenRestriction.billingMessage;
        String taskMessage = RI_Policy_WrittenRestriction.taskMessage;
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccount };
        insert accountsToInsert;

        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(account.Id, false);
        policy.VRNA__House__c = true;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.Offered_300K_Personal_Liability_limit__c = 'Yes';
        policy.VRNA__Billing_Company__c = carrierAccount.Id;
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
        insert policy;

        Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
        proposedCarrier.Status__c = 'Won';
        insert proposedCarrier;

        // Create old policy map for testing
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        /* 1: Verification of blocking policy status updates to "Written (Sold)"" stage if
         	there is no Billing record.
         */
        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy1 = policy.clone(true, true, true, true);
        testPolicy1.VRNA__Status__c = 'Written (Sold)';
        policiesToTest.add(testPolicy1);

        // Call the method directly instead of relying on trigger
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest, oldPolicyMap);

        // Check if the error was added
        Boolean hasBillingError = false;
        for (VRNA__Policy__c p : policiesToTest) {
            if (p.hasErrors()) {
                for (Database.Error error : p.getErrors()) {
                    if (error.getMessage().contains(billingMessage)) {
                        hasBillingError = true;
                        break;
                    }
                }
            }
        }
        Assert.isTrue(hasBillingError, 'Expected billing validation error was not found.');

        /* 2: Verification of blocking policy status updates to "Written (Sold)"" stage if
         	there is Billing record but not Payment_Collection_Pending task.
         */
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
        oldPolicyMap.clear();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        List<VRNA__Policy__c> policiesToTest2 = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy2 = policy.clone(true, true, true, true);
        testPolicy2.VRNA__Status__c = 'Written (Sold)';
        policiesToTest2.add(testPolicy2);

        // Call the method directly
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest2, oldPolicyMap);

        // Check if the task error was added
        Boolean hasTaskError = false;
        for (VRNA__Policy__c p : policiesToTest2) {
            if (p.hasErrors()) {
                for (Database.Error error : p.getErrors()) {
                    if (error.getMessage().contains(taskMessage)) {
                        hasTaskError = true;
                        break;
                    }
                }
            }
        }
        Assert.isTrue(hasTaskError, 'Expected task validation error was not found.');

        /* 3: Verification of blocking policy status updates to "Written (Sold)"" stage if
         	there is Billing record but Payment_Collection_Pending task is not completed.
         */

        //Create Payment_Collection_Pending task
        Task pcpTask = RI_TestUtility.createPCPTask(policy.Id);
        insert pcpTask;

        List<VRNA__Policy__c> policiesToTest3 = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy3 = policy.clone(true, true, true, true);
        testPolicy3.VRNA__Status__c = 'Written (Sold)';
        policiesToTest3.add(testPolicy3);

        // Call the method directly
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest3, oldPolicyMap);

        // Check if the task error was added (task exists but not completed)
        Boolean hasIncompleteTaskError = false;
        for (VRNA__Policy__c p : policiesToTest3) {
            if (p.hasErrors()) {
                for (Database.Error error : p.getErrors()) {
                    if (error.getMessage().contains(taskMessage)) {
                        hasIncompleteTaskError = true;
                        break;
                    }
                }
            }
        }
        Assert.isTrue(hasIncompleteTaskError, 'Expected incomplete task validation error was not found.');

        /* 4: Verification of allow policy status updates to "Written (Sold)"" stage if
         	there is Billing record and Closed Payment_Collection_Pending task.
         */

        pcpTask.Status = 'Completed';
        update pcpTask;

        List<VRNA__Policy__c> policiesToTest4 = new List<VRNA__Policy__c>();
        VRNA__Policy__c testPolicy4 = policy.clone(true, true, true, true);
        testPolicy4.VRNA__Status__c = 'Written (Sold)';
        policiesToTest4.add(testPolicy4);

        // Call the method directly - should not add any errors
        RI_Policy_WrittenRestriction.handlePolicy(policiesToTest4, oldPolicyMap);

        // Check that no errors were added (validation should pass)
        Boolean hasNoErrors = true;
        for (VRNA__Policy__c p : policiesToTest4) {
            if (p.hasErrors()) {
                hasNoErrors = false;
                break;
            }
        }
        Assert.isTrue(hasNoErrors, 'No validation errors should be present when all conditions are met.');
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
        Assert.isTrue(hasNoErrors, 'No validation errors should be present for non-agency billing policies.');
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
        Assert.isTrue(hasNoErrors, 'No validation errors should be present for non-annual billing policies.');
    }
}
