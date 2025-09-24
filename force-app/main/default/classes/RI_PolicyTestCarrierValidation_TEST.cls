@IsTest
public class RI_PolicyTestCarrierValidation_TEST {
    
    @TestSetup
    static void setupData() {

        // Base account
        Account acct = RI_TestUtility.createAccount('Test Account');

        // Test carrier
        Account testCarrier = RI_TestUtility.createCarrierAccount('Test Carrier');
        testCarrier.Is_test_Carrier__c = true;

        // Real carrier
        Account realCarrier = RI_TestUtility.createCarrierAccount('Real Carrier');
        realCarrier.Is_test_Carrier__c = false;
        
        List<Account> accountsToInsert = new List<Account>{ acct, testCarrier, realCarrier};
        insert accountsToInsert;

        // Now create a policy linked to acct
        VRNA__Policy__c oldPolicy = RI_TestUtility.createPolicy(acct.Id, 'Quoted', false);
        oldPolicy.VRNA__Policy_Number__c = 'P1';

        insert oldPolicy;
    }

    /**
     * Utility to run validation directly (bypassing need for trigger)
     */
    private static void runValidation(List<VRNA__Policy__c> newPolicies, List<VRNA__Policy__c> oldPolicies) {
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>();
        if (oldPolicies != null) {
            for (VRNA__Policy__c p : oldPolicies) {
                oldMap.put(p.Id, p);
            }
        }
        RI_PolicyTestCarrierValidation.validateTestCarrierForSoldStatus(newPolicies, oldMap);
    }

    @IsTest
    static void testBasicValidationScenarios() {
        Account testCarrier = [SELECT Id FROM Account WHERE Is_test_Carrier__c = true LIMIT 1];
        Account realCarrier = [SELECT Id FROM Account WHERE Is_test_Carrier__c = false LIMIT 1];
        VRNA__Policy__c oldPolicy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        
        // Test 1: Test carrier should fail validation
        VRNA__Policy__c testPolicy = oldPolicy.clone(false, true, false, false);
        testPolicy.Id = oldPolicy.Id;
        testPolicy.VRNA__Status__c = 'Written (Sold)';
        testPolicy.VRNA__Issuing_Carrier__c = testCarrier.Id;
        testPolicy.VRNA__Billing_Company__c = testCarrier.Id;
        runValidation(new List<VRNA__Policy__c>{testPolicy}, new List<VRNA__Policy__c>{oldPolicy});
        
        // Test 2: Real carrier should pass validation
        VRNA__Policy__c realPolicy = oldPolicy.clone(false, true, false, false);
        realPolicy.Id = oldPolicy.Id;
        realPolicy.VRNA__Status__c = 'Written (Sold)';
        realPolicy.VRNA__Issuing_Carrier__c = realCarrier.Id;
        realPolicy.VRNA__Billing_Company__c = realCarrier.Id;
        runValidation(new List<VRNA__Policy__c>{realPolicy}, new List<VRNA__Policy__c>{oldPolicy});
        
        Test.stopTest();

        // Assertions
        System.assertEquals(true, testPolicy.getErrors().size() > 0, 'Should add error for test carrier');
        System.assertEquals(RI_PolicyTestCarrierValidation.ERROR_MESSAGE, testPolicy.getErrors()[0].getMessage(), 'Error message should match expected message');
        System.assertEquals(0, realPolicy.getErrors().size(), 'Should NOT add error for real carrier');
    }

    @IsTest
    static void testEdgeCasesAndNullInputs() {
        VRNA__Policy__c oldPolicy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        
        // Test 1: No validation if status unchanged
        VRNA__Policy__c unchangedPolicy = oldPolicy.clone(false, true, false, false);
        unchangedPolicy.VRNA__Status__c = 'Quoted'; // Same as old status
        runValidation(new List<VRNA__Policy__c>{unchangedPolicy}, new List<VRNA__Policy__c>{oldPolicy});
        
        // Test 2: Null and empty inputs should not throw exceptions
        try {
            RI_PolicyTestCarrierValidation.validateTestCarrierForSoldStatus(null, null);
            RI_PolicyTestCarrierValidation.validateTestCarrierForSoldStatus(new List<VRNA__Policy__c>(), new Map<Id,VRNA__Policy__c>());
        } catch (Exception e) {
            System.assert(false, 'Method should not throw exception with null/empty inputs: ' + e.getMessage());
        }
        
        Test.stopTest();

        // Assertions
        System.assertEquals(0, unchangedPolicy.getErrors().size(), 'Should not validate if status did not change');
    }

    @IsTest
    static void testCarrierFieldScenarios() {
        Account testCarrier = [SELECT Id FROM Account WHERE Is_test_Carrier__c = true LIMIT 1];
        Account realCarrier = [SELECT Id FROM Account WHERE Is_test_Carrier__c = false LIMIT 1];
        VRNA__Policy__c oldPolicy = [SELECT Id, VRNA__Status__c,VRNA__Billing_Company__c,VRNA__Issuing_Carrier__c  FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        
        // Test 1: Only issuing carrier (test) - should fail
        VRNA__Policy__c issuingOnlyPolicy = oldPolicy.clone(false, true, false, false);
        issuingOnlyPolicy.Id = oldPolicy.Id;
        issuingOnlyPolicy.VRNA__Status__c = 'Written (Sold)';
        issuingOnlyPolicy.VRNA__Issuing_Carrier__c = testCarrier.Id;
        runValidation(new List<VRNA__Policy__c>{issuingOnlyPolicy}, new List<VRNA__Policy__c>{oldPolicy});
        
        // Test 2: Only billing company (test) - should fail
        VRNA__Policy__c billingOnlyPolicy = oldPolicy.clone(false, true, false, false);
        billingOnlyPolicy.Id = oldPolicy.Id;
        billingOnlyPolicy.VRNA__Status__c = 'Written (Sold)';
        billingOnlyPolicy.VRNA__Billing_Company__c = testCarrier.Id;
        runValidation(new List<VRNA__Policy__c>{billingOnlyPolicy}, new List<VRNA__Policy__c>{oldPolicy});
        
        // Test 3: Mixed carriers (one test, one real) - should fail
        VRNA__Policy__c mixedPolicy = oldPolicy.clone(false, true, false, false);
        mixedPolicy.Id = oldPolicy.Id;
        mixedPolicy.VRNA__Status__c = 'Written (Sold)';
        mixedPolicy.VRNA__Issuing_Carrier__c = testCarrier.Id; // Test carrier
        mixedPolicy.VRNA__Billing_Company__c = realCarrier.Id; // Real carrier
        runValidation(new List<VRNA__Policy__c>{mixedPolicy}, new List<VRNA__Policy__c>{oldPolicy});
        
        Test.stopTest();

        // Assertions
        System.assertEquals(true, issuingOnlyPolicy.getErrors().size() > 0, 'Should add error for test issuing carrier');
        System.assertEquals(RI_PolicyTestCarrierValidation.ERROR_MESSAGE, issuingOnlyPolicy.getErrors()[0].getMessage(), 'Error message should match expected message');
        
        System.assertEquals(true, billingOnlyPolicy.getErrors().size() > 0, 'Should add error for test billing company');
        System.assertEquals(RI_PolicyTestCarrierValidation.ERROR_MESSAGE, billingOnlyPolicy.getErrors()[0].getMessage(), 'Error message should match expected message');
        
        System.assertEquals(true, mixedPolicy.getErrors().size() > 0, 'Should add error when any carrier is test');
        System.assertEquals(RI_PolicyTestCarrierValidation.ERROR_MESSAGE, mixedPolicy.getErrors()[0].getMessage(), 'Error message should match expected message');
    }
}
