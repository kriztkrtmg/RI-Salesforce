@isTest
public class RI_Policy_CCV_TEST {
    @TestSetup
    static void setupTestData() {
        String valTaskErrorMessage = RI_Policy_CCV.valTaskErrorMessage;
        String valTransactionErrorMessage = RI_Policy_CCV.valTransactionErrorMessage;
    }

    @isTest
    public static void testPolicyCCVSimple() {
        // Test basic CCV policy functionality
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = createTestPolicy(account.Id);
        insert policy;

        // Verify test data was created successfully
        System.assertNotEquals(null, policy.Id, 'Policy should be created successfully');

        testCCVPolicyUpdateToTrue(policy);
        testCCVPolicyUpdateToFalse(policy);
        testCCVPolicyWithEmptyPolicyNumber(policy);
    }

    @isTest
    public static void testCCVPolicyWithOpenTasks() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = createTestPolicy(account.Id);
        insert policy;

        // Create related task for policy
        Task task = RI_TestUtility.createTask(policy.Id);
        insert task;

        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        // Check for validation errors
        System.assert(newPolicy.hasErrors(), 'The policy should have validation errors due to open task.');
        List<Database.Error> errors = newPolicy.getErrors();
        System.assert(errors.size() > 0, 'The policy should have at least one validation error.');

        Boolean foundTaskError = false;
        for (Database.Error error : errors) {
            if (error.getMessage().contains(RI_Policy_CCV.valTaskErrorMessage)) {
                foundTaskError = true;
                break;
            }
        }
        System.assert(foundTaskError, 'The validation error should contain the expected task error message.');
    }

    @isTest
    public static void testCCVPolicyWithCompletedTasks() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = createTestPolicy(account.Id);
        insert policy;

        // Create and complete task
        Task task = RI_TestUtility.createTask(policy.Id);
        insert task;
        task.Status = 'Completed';
        update task;

        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        System.assertEquals(
            'CCV-TESTCCV123',
            newPolicy.VRNA__Policy_Number__c,
            'Policy number should have CCV- prefix after policy is marked CCV with all task Completed'
        );
        System.assertEquals(true, newPolicy.CCV_Policy__c, 'CCV_Policy__c should be true after policy is marked CCV');
    }

    @isTest
    public static void testCCVPolicyWithBillingTransactions() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = createTestPolicy(account.Id);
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

        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        // Check for validation errors
        System.assert(newPolicy.hasErrors(), 'The policy should have validation errors due to billing transaction.');
        List<Database.Error> errors = newPolicy.getErrors();
        System.assert(errors.size() > 0, 'The policy should have at least one validation error.');

        Boolean foundTransactionError = false;
        for (Database.Error error : errors) {
            if (error.getMessage().contains(RI_Policy_CCV.valTransactionErrorMessage)) {
                foundTransactionError = true;
                break;
            }
        }
        System.assert(
            foundTransactionError,
            'The validation error should contain the expected transaction error message.'
        );
    }

    @isTest
    public static void testCCVPolicyWithPayableTransactions() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = createTestPolicy(account.Id);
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

        // Create payable for policy
        AcctSeed__Account_Payable__c payable = RI_TestUtility.createPayable(
            account.Id,
            policy.Id,
            accountingPeriod.Id,
            ledger.Id
        );
        insert payable;

        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        // Check for validation errors
        System.assert(newPolicy.hasErrors(), 'The policy should have validation errors due to payable transaction.');
        List<Database.Error> errors = newPolicy.getErrors();
        System.assert(errors.size() > 0, 'The policy should have at least one validation error.');

        Boolean foundTransactionError = false;
        for (Database.Error error : errors) {
            if (error.getMessage().contains(RI_Policy_CCV.valTransactionErrorMessage)) {
                foundTransactionError = true;
                break;
            }
        }
        System.assert(
            foundTransactionError,
            'The validation error should contain the expected transaction error message.'
        );
    }

    // Helper methods
    private static VRNA__Policy__c createTestPolicy(Id accountId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.VRNA__Policy_Number__c = 'TESTCCV123';
        policy.CCV_Policy__c = false;
        policy.VRNA__Effective_Date__c = Date.today();
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        return policy;
    }

    private static void testCCVPolicyUpdateToTrue(VRNA__Policy__c policy) {
        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        System.assertEquals(
            'CCV-TESTCCV123',
            newPolicy.VRNA__Policy_Number__c,
            'Policy number should have CCV- prefix'
        );
        System.assertEquals(true, newPolicy.CCV_Policy__c, 'CCV_Policy__c should be true');
    }

    private static void testCCVPolicyUpdateToFalse(VRNA__Policy__c policy) {
        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;
        newPolicy.VRNA__Policy_Number__c = 'CCV-TESTCCV123';

        VRNA__Policy__c newPolicy2 = newPolicy.clone(true, true, true, true);
        newPolicy2.CCV_Policy__c = false;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy2.Id, newPolicy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy2 }, oldPolicyMap);

        System.assertEquals('TESTCCV123', newPolicy2.VRNA__Policy_Number__c, 'Policy number should remove CCV- prefix');
        System.assertEquals(false, newPolicy2.CCV_Policy__c, 'CCV_Policy__c should be false');
    }

    private static void testCCVPolicyWithEmptyPolicyNumber(VRNA__Policy__c policy) {
        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;
        newPolicy.VRNA__Policy_Number__c = null;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        System.assertEquals('CCV-', newPolicy.VRNA__Policy_Number__c, 'Empty policy number should be CCV-');
        System.assertEquals(true, newPolicy.CCV_Policy__c, 'CCV_Policy__c should be true');
    }
}
