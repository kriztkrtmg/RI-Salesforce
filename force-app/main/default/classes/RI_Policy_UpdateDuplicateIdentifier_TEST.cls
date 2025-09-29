@isTest
public class RI_Policy_UpdateDuplicateIdentifier_TEST {
    @isTest
    public static void testUpdateDuplicateIdentifier() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        // Create test data
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__Effective_Date__c = Date.today(); // Add effective date
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = 'TEST123';

        // Insert the test record
        insert policy;

        //1: Verify that Duplicate_Identifier__c is populated and matches with string combination of policy number and effective date
        // Call the method directly instead of relying on trigger
        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>{ policy };
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            policy.VRNA__Policy_Number__c + '_' + String.valueOf(policy.VRNA__Effective_Date__c),
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should contain a string that combines the values of VRNA__Policy_Number__c and VRNA__Effective_Date__c with an underscore in between.'
        );

        //2: Verify that Duplicate_Identifier__c is updated after Effective Date Update
        Date newEffectiveDate = Date.today().addDays(7);
        policy.VRNA__Effective_Date__c = newEffectiveDate;

        // Call the method directly
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            policy.VRNA__Policy_Number__c + '_' + String.valueOf(policy.VRNA__Effective_Date__c),
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should contain a string that combines the values of VRNA__Policy_Number__c and VRNA__Effective_Date__c with an underscore in between.'
        );

        //3: Verify that Duplicate_Identifier__c is null after updating VRNA__Effective_Date__c to null
        policy.VRNA__Effective_Date__c = null;

        // Call the method directly
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            null,
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should be null if VRNA__Effective_Date__c is null'
        );

        //4: Verify that Duplicate_Identifier__c is null if policy is CCV
        policy.VRNA__Effective_Date__c = newEffectiveDate;
        policy.CCV_Policy__c = true;

        // Call the method directly
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            null,
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should be null if Policy is CCV'
        );

        //5: Verify that Duplicate_Identifier__c is null if Policy Number is TBD
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = 'TBD';

        // Call the method directly
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            null,
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should be null if Policy Number is TBD'
        );

        //6: Verify that Duplicate_Identifier__c is null if Policy Number is TBA
        policy.VRNA__Policy_Number__c = 'TBA';

        // Call the method directly
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            null,
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should be null if Policy Number is TBA'
        );
    }

    @isTest
    public static void testUpdateDuplicateIdentifierWithNullPolicyNumber() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        // Create test data with null policy number
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__Effective_Date__c = Date.today();
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = null; // Null policy number

        // Insert the test record
        insert policy;

        // Call the method directly
        List<VRNA__Policy__c> policiesToTest = new List<VRNA__Policy__c>{ policy };
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policiesToTest);

        System.assertEquals(
            null,
            policy.Duplicate_Identifier__c,
            'Duplicate_Identifier__c should be null if Policy Number is null'
        );
    }

    @isTest
    public static void testUpdateDuplicateIdentifierWithMultiplePolicies() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        // Create multiple test policies
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(account.Id, null, false);
        policy1.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy1.VRNA__Effective_Date__c = Date.today();
        policy1.CCV_Policy__c = false;
        policy1.VRNA__Policy_Number__c = 'TEST123';
        policies.add(policy1);

        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(account.Id, null, false);
        policy2.VRNA__Expiration_Date__c = Date.today().addDays(15);
        policy2.VRNA__Effective_Date__c = Date.today().addDays(5);
        policy2.CCV_Policy__c = true; // CCV policy
        policy2.VRNA__Policy_Number__c = 'TEST456';
        policies.add(policy2);

        VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(account.Id, null, false);
        policy3.VRNA__Expiration_Date__c = Date.today().addDays(20);
        policy3.VRNA__Effective_Date__c = Date.today().addDays(10);
        policy3.CCV_Policy__c = false;
        policy3.VRNA__Policy_Number__c = 'TBD'; // TBD policy number
        policies.add(policy3);

        // Insert the test records
        insert policies;

        // Call the method directly with multiple policies
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policies);

        // Verify results for each policy
        System.assertEquals(
            policy1.VRNA__Policy_Number__c + '_' + String.valueOf(policy1.VRNA__Effective_Date__c),
            policy1.Duplicate_Identifier__c,
            'Policy 1 should have Duplicate_Identifier__c populated'
        );

        System.assertEquals(
            null,
            policy2.Duplicate_Identifier__c,
            'Policy 2 (CCV) should have null Duplicate_Identifier__c'
        );

        System.assertEquals(
            null,
            policy3.Duplicate_Identifier__c,
            'Policy 3 (TBD) should have null Duplicate_Identifier__c'
        );
    }
}
