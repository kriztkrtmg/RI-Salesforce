// @isTest
public class RI_Policy_ProposedCarrierMap_TEST {
    // @isTest
    // public static void testProposedCarrierMap() {
    //     String markWonProposedCarrier = RI_Policy_ProposedCarrierMap.markWonProposedCarrier;
    //     Account account = RI_TestUtility.createAccount('Test Account');
    //     Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
    //     Account carrierAccountTwo = RI_TestUtility.createCarrierAccount('Carrier2 Account');
    //     List<Account> accountsToInsert = new List<Account>{ account, carrierAccountOne, carrierAccountTwo };
    //     insert accountsToInsert;

    //     VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Quoting', false);
    //     policy.VRNA__House__c = true;
    //     policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
    //     policy.VRNA__Agency__c = null;
    //     policy.VRNA__Branch__c = null;
    //     policy.VRNA__Policy_Number__c = 'TEST123';
    //     policy.VRNA__Billing_Company__c = carrierAccountOne.Id;
    //     policy.VRNA__Billing_Type__c = 'Direct';
    //     policy.Payment_Type__c = 'Cash';
    //     policy.VRNA__Agency_Code__c = '123123';
    //     insert policy;

    //     Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
    //     proposedCarrierOne.Status__c = 'Received from Carrier';
    //     Proposed_Carrier__c proposedCarrierTwo = RI_TestUtility.createProposedCarrier(carrierAccountTwo.Id, policy.Id);
    //     proposedCarrierTwo.Status__c = 'Received from Carrier';
    //     insert proposedCarrierOne;
    //     insert proposedCarrierTwo;

    //     /* 1: Verification of blocking policy status updates to Pending stage if
    //      	there is no Won Proposed Carrier record.
    //      */

    //     try {
    //         policy.VRNA__Status__c = 'Pending';
    //         update policy;
    //         Assert.fail('The policy update did not throw an exception as expected.');
    //     } catch (Exception e) {
    //         Assert.isTrue(
    //             e.getMessage().contains(markWonProposedCarrier),
    //             'The exception message does not contain the expected validation error message.'
    //         );
    //     }

    //     policy = [
    //         SELECT Id, VRNA__Status__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :policy.Id
    //     ];

    //     System.assertEquals(
    //         'Quoting',
    //         policy.VRNA__Status__c,
    //         'Policy status should be Quoting because update failed by validation.'
    //     );

    //     proposedCarrierTwo.Status__c = 'Won';
    //     proposedCarrierTwo.Premium__c = 1234;
    //     update proposedCarrierTwo;

    //     /* 2: Verification of allowing policy status updates to Pending stage if there is Won Proposed Carrier record.
    // 		The Issuing Carrier and Initial Premium Amount value of policy should be
    // 		updated with Carrier Name and Premium value of related Won Proposed Carrier.
    //      */

    //     policy.VRNA__Status__c = 'Pending';
    //     update policy;

    //     policy = [
    //         SELECT Id, VRNA__Status__c, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :policy.Id
    //     ];

    //     System.assertEquals(
    //         'Pending',
    //         policy.VRNA__Status__c,
    //         'Policy status should be Pending because update should success.'
    //     );

    //     System.assertEquals(
    //         proposedCarrierTwo.Carrier_Name__c,
    //         policy.VRNA__Issuing_Carrier__c,
    //         'Policy issuing carrier should be updated with won proposed carrier name.'
    //     );

    //     System.assertEquals(
    //         proposedCarrierTwo.Premium__c,
    //         policy.VRNA__Initial_Premium_Amount__c,
    //         'Policy initial premium amount should be updated with won proposed premium.'
    //     );
    // }
}
