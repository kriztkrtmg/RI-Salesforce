@isTest
public class RI_Policy_CCV_TEST {
    @isTest
    public static void testPolicyCCV() {
        String valErrorMessage = RI_Policy_CCV.valErrorMessage;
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
        
        
        //3: Verification of policy to block CCV marked if any related tasks are in open state.
        // Create related task for policy
        Task task = RI_TestUtility.createTask(policy.Id);
        
        // Insert related task
        insert task;
        
        try {
            policy.CCV_Policy__c = true;
            update policy;
            Assert.fail('The policy update did not throw an exception as expected.');
        } catch (Exception e){
            Assert.isTrue(e.getMessage().contains(valErrorMessage), 'The exception message does not contain the expected validation error message.');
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
        
        //4: Verification of policy to allow CCV marked if related tasks are complete state.
        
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
    }
}