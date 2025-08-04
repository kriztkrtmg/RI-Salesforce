@isTest
public class RI_Policy_CCV_TEST {
    @isTest
    public static void testPolicyCCVSimple() {
        String valTaskErrorMessage = RI_Policy_CCV.valTaskErrorMessage;
        String valTransactionErrorMessage = RI_Policy_CCV.valTransactionErrorMessage;

        // Use the exact same approach as the debug test
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        // Create test data - using simple policy creation like debug test
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Number__c = 'TESTCCV123';
        policy.CCV_Policy__c = false;
        policy.VRNA__Effective_Date__c = Date.today();
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);

        // Insert the test record
        insert policy;

        //1: Verification of Policy to Update CCV checked to true if there is no related tasks at all.
        // Policy Number should have CCV- prefix because currently there is no CCV- prefix.
        VRNA__Policy__c newPolicy = policy.clone(true, true, true, true);
        newPolicy.CCV_Policy__c = true;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(newPolicy.Id, policy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy }, oldPolicyMap);

        System.assertEquals(
            'CCV-TESTCCV123',
            newPolicy.VRNA__Policy_Number__c,
            'Policy number should have CCV- prefix'
        );
        System.assertEquals(true, newPolicy.CCV_Policy__c, 'CCV_Policy__c should be true');

        //2: Verification of Policy to Update CCV checked to false
        // Policy Number should remove CCV- prefix if CCV- is present in prefix.
        VRNA__Policy__c newPolicy2 = newPolicy.clone(true, true, true, true);
        newPolicy2.CCV_Policy__c = false;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap2 = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap2.put(newPolicy2.Id, newPolicy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy2 }, oldPolicyMap2);

        System.assertEquals('TESTCCV123', newPolicy2.VRNA__Policy_Number__c, 'Policy number should remove CCV- prefix');
        System.assertEquals(false, newPolicy2.CCV_Policy__c, 'CCV_Policy__c should be false');

        //3: Verification of policy to have 'CCV-' if policy number is empty
        VRNA__Policy__c newPolicy3 = policy.clone(true, true, true, true);
        newPolicy3.CCV_Policy__c = true;
        newPolicy3.VRNA__Policy_Number__c = null;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap3 = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap3.put(newPolicy3.Id, policy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy3 }, oldPolicyMap3);

        System.assertEquals('CCV-', newPolicy3.VRNA__Policy_Number__c, 'Empty policy number should be CCV-');
        System.assertEquals(true, newPolicy3.CCV_Policy__c, 'CCV_Policy__c should be true');

        //4: Verification of policy to block CCV marked if any related tasks are in open state.
        // Create related task for policy
        Task task = RI_TestUtility.createTask(policy.Id);
        insert task;

        VRNA__Policy__c newPolicy4 = policy.clone(true, true, true, true);
        newPolicy4.CCV_Policy__c = true;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap4 = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap4.put(newPolicy4.Id, policy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy4 }, oldPolicyMap4);

        // Check for validation errors
        System.assert(newPolicy4.hasErrors(), 'The policy should have validation errors due to open task.');
        List<Database.Error> errors = newPolicy4.getErrors();
        System.assert(errors.size() > 0, 'The policy should have at least one validation error.');

        Boolean foundTaskError = false;
        for (Database.Error error : errors) {
            if (error.getMessage().contains(valTaskErrorMessage)) {
                foundTaskError = true;
                break;
            }
        }
        System.assert(foundTaskError, 'The validation error should contain the expected task error message.');

        //5: Verification of policy to allow CCV marked if related tasks are complete state.
        task.Status = 'Completed';
        update task;

        VRNA__Policy__c newPolicy5 = policy.clone(true, true, true, true);
        newPolicy5.CCV_Policy__c = true;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap5 = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap5.put(newPolicy5.Id, policy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy5 }, oldPolicyMap5);

        System.assertEquals(
            'CCV-TESTCCV123',
            newPolicy5.VRNA__Policy_Number__c,
            'Policy number should have CCV- prefix after policy is marked CCV with all task Completed'
        );
        System.assertEquals(true, newPolicy5.CCV_Policy__c, 'CCV_Policy__c should be true after policy is marked CCV');

        //6: Verification of policy to block CCV if billing transactions are present.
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

        VRNA__Policy__c newPolicy6 = policy.clone(true, true, true, true);
        newPolicy6.CCV_Policy__c = true;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap6 = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap6.put(newPolicy6.Id, policy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy6 }, oldPolicyMap6);

        // Check for validation errors
        System.assert(newPolicy6.hasErrors(), 'The policy should have validation errors due to billing transaction.');
        errors = newPolicy6.getErrors();
        System.assert(errors.size() > 0, 'The policy should have at least one validation error.');

        Boolean foundTransactionError = false;
        for (Database.Error error : errors) {
            if (error.getMessage().contains(valTransactionErrorMessage)) {
                foundTransactionError = true;
                break;
            }
        }
        System.assert(
            foundTransactionError,
            'The validation error should contain the expected transaction error message.'
        );

        //7: Verification of policy to block CCV if payable transactions are present.
        delete billing;

        // Create payable for policy
        AcctSeed__Account_Payable__c payable = RI_TestUtility.createPayable(
            account.Id,
            policy.Id,
            accountingPeriod.Id,
            ledger.Id
        );
        insert payable;

        VRNA__Policy__c newPolicy7 = policy.clone(true, true, true, true);
        newPolicy7.CCV_Policy__c = true;

        // Create old policy map
        Map<Id, VRNA__Policy__c> oldPolicyMap7 = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap7.put(newPolicy7.Id, policy);

        // Call the method directly
        RI_Policy_CCV.handleCCVPolicy(new List<VRNA__Policy__c>{ newPolicy7 }, oldPolicyMap7);

        // Check for validation errors
        System.assert(newPolicy7.hasErrors(), 'The policy should have validation errors due to payable transaction.');
        errors = newPolicy7.getErrors();
        System.assert(errors.size() > 0, 'The policy should have at least one validation error.');

        foundTransactionError = false;
        for (Database.Error error : errors) {
            if (error.getMessage().contains(valTransactionErrorMessage)) {
                foundTransactionError = true;
                break;
            }
        }
        System.assert(
            foundTransactionError,
            'The validation error should contain the expected transaction error message.'
        );
    }
}
