@isTest
public class RI_Policy_CCV_TEST {
    @isTest
    public static void testPolicyCCV() {
        String valTaskErrorMessage = RI_Policy_CCV.valTaskErrorMessage;
        String valTransactionErrorMessage = RI_Policy_CCV.valTransactionErrorMessage;
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        // Create test data
        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(account.Id, false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = 'TESTCCV123';
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        
        // Insert the test record
        insert policy;
        
        //1: Verification of Policy to Update CCV checked to true if there is no related tasks at all.
        // Policy Number should have CCV- prefix because currently there is no CCV- prefix.
        policy.CCV_Policy__c = true;
        update policy;
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            'CCV-TESTCCV123',
        	policy.VRNA__Policy_Number__c,
            'VRNA_Policy_Number__c should have CCV- prefix after policy is marked CCV'
        );
        System.assertEquals(
            true,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be true after policy is marked CCV'
        );
        
        //2: Verification of Policy to Update CCV checked to false
        // Policy Number should remove CCV- prefix if CCV- is present in prefix.
        policy.CCV_Policy__c = false;
        update policy;
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            'TESTCCV123',
        	policy.VRNA__Policy_Number__c,
            'VRNA_Policy_Number__c should remove CCV- prefix (if present) after policy is unmarked CCV'
        );
        System.assertEquals(
            false,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be false after policy is CCV unmarked'
        );
        
        //3: Verification of policy to have 'CCV-' if policy number is empty
        policy.CCV_Policy__c = true;
        policy.VRNA__Policy_Number__c = null;
        update policy;
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            'CCV-',
        	policy.VRNA__Policy_Number__c,
            'Empty VRNA_Policy_Number__c should be CCV- after policy is marked CCV'
        );
        System.assertEquals(
            true,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be true after policy is CCV marked'
        );

        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = 'TESTCCV123';
        update policy;
        
        //4: Verification of policy to block CCV marked if any related tasks are in open state.
        // Create related task for policy
        Task task = RI_TestUtility.createTask(policy.Id);
        
        // Insert related task
        insert task;
        
        try {
            policy.CCV_Policy__c = true;
            update policy;
            Assert.fail('The policy update did not throw an exception as expected.');
        } catch (Exception e){
            Assert.isTrue(e.getMessage().contains(valTaskErrorMessage), 'The exception message does not contain the expected validation error message.');
        }
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        
        System.assertEquals(
            false,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be false because update failed by validation.'
        );
        
        System.assertEquals(
            'TESTCCV123',
            policy.VRNA__Policy_Number__c,
            'Policy number should not have CCV- prefix because update failed by validation.'
        );
        
        //5: Verification of policy to allow CCV marked if related tasks are complete state.
        
        task.Status = 'Completed';
        update task;
        
        policy.CCV_Policy__c = true;
        update policy;
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            'CCV-TESTCCV123',
            policy.VRNA__Policy_Number__c,
            'VRNA_Policy_Number__c should have CCV- prefix after policy is marked CCV with all task Completed'
        );
        System.assertEquals(
            true,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be true after policy is marked CCV'
        );
        
        //6: Verification of policy to block CCV if billing transactions are present.
        policy.CCV_Policy__c = false;
        update policy;
        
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
            account.Id, policy.Id, accountingPeriod.Id, billingFormat.Id, ledger.Id);
        insert billing;
        
        try {
            policy.CCV_Policy__c = true;
            update policy;
            Assert.fail('The policy update did not throw an exception as expected.');
        } catch (Exception e){
            Assert.isTrue(e.getMessage().contains(valTransactionErrorMessage), 'The exception message does not contain the expected validation error message.');
        }
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        
        System.assertEquals(
            false,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be false because billing transaction is present.'
        );
        
        System.assertEquals(
            'TESTCCV123',
            policy.VRNA__Policy_Number__c,
            'Policy number should not have CCV- prefix because update failed by validation.'
        );
        
        // For some policy, billing transaction is absent but payables are present. So we need to handle that as well.
        delete billing;
        
        // Create payable for policy
        AcctSeed__Account_Payable__c payable = RI_TestUtility.createPayable(
            account.Id, policy.Id, accountingPeriod.Id, ledger.Id);
        insert payable;
        
        try {
            policy.CCV_Policy__c = true;
            update policy;
            Assert.fail('The policy update did not throw an exception as expected.');
        } catch (Exception e){
            Assert.isTrue(e.getMessage().contains(valTransactionErrorMessage), 'The exception message does not contain the expected validation error message.');
        }
        
        policy = [
            SELECT Id, CCV_Policy__c, VRNA__Policy_Number__c 
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        
        System.assertEquals(
            false,
            policy.CCV_Policy__c,
            'CCV_Policy__c should be false because payable transaction is present.'
        );
        
        System.assertEquals(
            'TESTCCV123',
            policy.VRNA__Policy_Number__c,
            'Policy number should not have CCV- prefix because update failed by validation.'
        );
    }
}