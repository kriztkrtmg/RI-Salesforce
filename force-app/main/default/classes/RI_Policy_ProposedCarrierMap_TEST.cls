@isTest
public class RI_Policy_ProposedCarrierMap_TEST {
    @isTest
    public static void testProposedCarrierMap() {
        String markWonProposedCarrier = RI_Policy_ProposedCarrierMap.markWonProposedCarrier;
        Account account = RI_TestUtility.createAccount('Test Account');
        Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
        Account carrierAccountTwo = RI_TestUtility.createCarrierAccount('Carrier2 Account');
        List<Account> accountsToInsert = new List<Account>{ account, carrierAccountOne, carrierAccountTwo };
        insert accountsToInsert;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Quoting', false);
        policy.VRNA__House__c = true;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        policy.VRNA__Policy_Number__c = 'TEST123';
        policy.VRNA__Billing_Company__c = carrierAccountOne.Id;
        policy.VRNA__Billing_Type__c = 'Direct';
        policy.Payment_Type__c = 'Cash';
        policy.VRNA__Agency_Code__c = '123123';
        insert policy;

        Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
        proposedCarrierOne.Status__c = 'Received from Carrier';
        Proposed_Carrier__c proposedCarrierTwo = RI_TestUtility.createProposedCarrier(carrierAccountTwo.Id, policy.Id);
        proposedCarrierTwo.Status__c = 'Received from Carrier';
        insert proposedCarrierOne;
        insert proposedCarrierTwo;

        /* 1: Verification of blocking policy status updates to Pending stage if
         	there is no Won Proposed Carrier record.
         */

        // Create old policy map for before update context
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        // Update policy status to Pending
        policy.VRNA__Status__c = 'Pending';
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ policy };

        // Test the method directly in before update context
        RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(policiesToUpdate, oldPolicyMap);

        // Verify that the policy has the error
        System.assert(policy.getErrors().size() > 0, 'The policy should have validation errors.');

        System.assertEquals(
            markWonProposedCarrier,
            policy.getErrors()[0].getMessage(),
            'The policy should have the expected validation error message.'
        );

        // Verify policy status remains unchanged
        System.assertEquals(
            'Pending',
            policy.VRNA__Status__c,
            'Policy status should remain Pending even with validation error.'
        );

        proposedCarrierTwo.Status__c = 'Won';
        proposedCarrierTwo.Premium__c = 1234;
        update proposedCarrierTwo;

        /* 2: Verification of allowing policy status updates to Pending stage if there is Won Proposed Carrier record.
    		The Issuing Carrier and Initial Premium Amount value of policy should be
    		updated with Carrier Name and Premium value of related Won Proposed Carrier.
         */

        // Reset the policy and old policy map
        policy = [SELECT Id, VRNA__Status__c, RecordTypeId FROM VRNA__Policy__c WHERE Id = :policy.Id];
        oldPolicyMap.clear();
        oldPolicyMap.put(policy.Id, policy.clone(true, true, true, true));

        // Update policy status to Pending
        policy.VRNA__Status__c = 'Pending';
        policiesToUpdate = new List<VRNA__Policy__c>{ policy };

        // Test the method directly in before update context
        RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(policiesToUpdate, oldPolicyMap);

        // Verify that the policy has no errors and values are updated
        System.assertEquals(0, policy.getErrors().size(), 'The policy should not have any validation errors.');

        System.assertEquals(
            'Pending',
            policy.VRNA__Status__c,
            'Policy status should be Pending because update should succeed.'
        );

        // Query the updated policy to verify the changes
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, VRNA__Status__c, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals(
            proposedCarrierTwo.Carrier_Name__c,
            updatedPolicy.VRNA__Issuing_Carrier__c,
            'Policy issuing carrier should be updated with won proposed carrier name.'
        );

        System.assertEquals(
            proposedCarrierTwo.Premium__c,
            updatedPolicy.VRNA__Initial_Premium_Amount__c,
            'Policy initial premium amount should be updated with won proposed premium.'
        );
    }
}
