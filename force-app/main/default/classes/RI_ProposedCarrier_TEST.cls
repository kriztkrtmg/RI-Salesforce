// @isTest
public class RI_ProposedCarrier_TEST {
    // public static String proposalPolicyErrorMessage = RI_ProposedCarrier.proposalPolicyErrorMessage;
    // public static String wonErrorMessage = RI_ProposedCarrier.wonErrorMessage;

    // private static Map<String, Object> setupTestData() {
    //     Account account = RI_TestUtility.createAccount('Test Account');
    //     insert account;

    //     Account carrierAcct = RI_TestUtility.createCarrierAccount('Carrier Account');
    //     insert carrierAcct;

    //     VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Quoting', false);
    //     policy.VRNA__House__c = true;
    //     policy.VRNA__Agency__c = null;
    //     policy.VRNA__Branch__c = null;
    //     policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
    //     policy.VRNA__Policy_Number__c = '123456789';
    //     policy.VRNA__Billing_Type__c = 'Direct';
    //     policy.Payment_Type__c = 'ACH / EFT';
    //     policy.VRNA__Billing_Company__c = carrierAcct.Id;
    //     policy.VRNA__Agency_Code__c = '123123';
    //     insert policy;

    //     Map<String, Object> testData = new Map<String, Object>{ 'account' => account, 'policy' => policy };
    //     return testData;
    // }

    // @isTest
    // public static void testBlockPolicyUpdateWithoutProposedCarrier() {
    //     Map<String, Object> testData = setupTestData();
    //     Account account = (Account) testData.get('account');
    //     VRNA__Policy__c policy = (VRNA__Policy__c) testData.get('policy');

    //     try {
    //         policy.VRNA__Status__c = 'Proposal';
    //         update policy;
    //         Assert.fail('The policy update did not throw an exception as expected.');
    //     } catch (Exception e) {
    //         Assert.isTrue(
    //             e.getMessage().contains(proposalPolicyErrorMessage),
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
    // }

    // @isTest
    // public static void testBlockPolicyUpdateWithInvalidProposedCarrierStatus() {
    //     Map<String, Object> testData = setupTestData();
    //     Account account = (Account) testData.get('account');
    //     VRNA__Policy__c policy = (VRNA__Policy__c) testData.get('policy');

    //     Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
    //     insert carrierAccountOne;

    //     Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
    //     insert proposedCarrierOne;

    //     try {
    //         policy.VRNA__Status__c = 'Proposal';
    //         update policy;
    //         Assert.fail('The policy update did not throw an exception as expected.');
    //     } catch (Exception e) {
    //         Assert.isTrue(
    //             e.getMessage().contains(proposalPolicyErrorMessage),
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
    // }

    // @isTest
    // public static void testAllowPolicyUpdateWithValidProposedCarrierStatus() {
    //     Map<String, Object> testData = setupTestData();
    //     Account account = (Account) testData.get('account');
    //     VRNA__Policy__c policy = (VRNA__Policy__c) testData.get('policy');

    //     Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
    //     insert carrierAccountOne;

    //     Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
    //     proposedCarrierOne.Status__c = 'Proposed to Insured';
    //     insert proposedCarrierOne;

    //     policy.VRNA__Status__c = 'Proposal';
    //     update policy;

    //     System.assertEquals(
    //         'Proposal',
    //         policy.VRNA__Status__c,
    //         'Policy status should be Proposal because update should succeed.'
    //     );
    // }

    // @isTest
    // public static void testBlockMultipleWonProposedCarrierInsert() {
    //     Map<String, Object> testData = setupTestData();
    //     Account account = (Account) testData.get('account');
    //     VRNA__Policy__c policy = (VRNA__Policy__c) testData.get('policy');

    //     Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
    //     Account carrierAccountTwo = RI_TestUtility.createCarrierAccount('Carrier2 Account');
    //     List<Account> carrierAccountsToInsert = new List<Account>{ carrierAccountOne, carrierAccountTwo };
    //     insert carrierAccountsToInsert;

    //     Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
    //     proposedCarrierOne.Status__c = 'Won';
    //     insert proposedCarrierOne;

    //     Proposed_Carrier__c proposedCarrierTwo = RI_TestUtility.createProposedCarrier(carrierAccountTwo.Id, policy.Id);

    //     try {
    //         proposedCarrierTwo.Status__c = 'Won';
    //         insert proposedCarrierTwo;
    //         Assert.fail('The policy insert did not throw an exception as expected.');
    //     } catch (Exception e) {
    //         Assert.isTrue(
    //             e.getMessage().contains(wonErrorMessage),
    //             'The exception message does not contain the expected validation error message.'
    //         );
    //     }

    //     List<Proposed_Carrier__c> proposedCarrier = [
    //         SELECT Id, Status__c, Policy__c
    //         FROM Proposed_Carrier__c
    //         WHERE Policy__c = :policy.Id AND Status__c = 'Won'
    //     ];

    //     System.assertEquals(
    //         1,
    //         proposedCarrier.size(),
    //         'Expected only one Proposed Carrier record with Won status for a policy'
    //     );
    // }

    // @isTest
    // public static void testBlockMultipleWonProposedCarrierUpdate() {
    //     Map<String, Object> testData = setupTestData();
    //     Account account = (Account) testData.get('account');
    //     VRNA__Policy__c policy = (VRNA__Policy__c) testData.get('policy');

    //     Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
    //     Account carrierAccountTwo = RI_TestUtility.createCarrierAccount('Carrier2 Account');
    //     List<Account> carrierAccountsToInsert = new List<Account>{ carrierAccountOne, carrierAccountTwo };
    //     insert carrierAccountsToInsert;

    //     Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
    //     Proposed_Carrier__c proposedCarrierTwo = RI_TestUtility.createProposedCarrier(carrierAccountTwo.Id, policy.Id);
    //     proposedCarrierOne.Status__c = 'Won';
    //     List<Proposed_Carrier__c> proposedCarrierToInsert = new List<Proposed_Carrier__c>{
    //         proposedCarrierOne,
    //         proposedCarrierTwo
    //     };
    //     insert proposedCarrierToInsert;

    //     try {
    //         proposedCarrierTwo.Status__c = 'Won';
    //         update proposedCarrierTwo;
    //         Assert.fail('The policy update did not throw an exception as expected.');
    //     } catch (Exception e) {
    //         Assert.isTrue(
    //             e.getMessage().contains(wonErrorMessage),
    //             'The exception message does not contain the expected validation error message.'
    //         );
    //     }

    //     List<Proposed_Carrier__c> proposedCarriers = [
    //         SELECT Id, Status__c, Policy__c
    //         FROM Proposed_Carrier__c
    //         WHERE Policy__c = :policy.Id AND Status__c = 'Won'
    //     ];
    //     System.assertEquals(
    //         1,
    //         proposedCarriers.size(),
    //         'Expected only one Proposed Carrier record with Won status for a policy'
    //     );
    // }

    // @isTest
    // public static void testUpdatePolicyWithWonProposedCarrier() {
    //     Map<String, Object> testData = setupTestData();
    //     Account account = (Account) testData.get('account');
    //     VRNA__Policy__c policy = (VRNA__Policy__c) testData.get('policy');

    //     Account carrierAccountOne = RI_TestUtility.createCarrierAccount('Carrier1 Account');
    //     Account carrierAccountTwo = RI_TestUtility.createCarrierAccount('Carrier2 Account');
    //     List<Account> carrierAccountsToInsert = new List<Account>{ carrierAccountOne, carrierAccountTwo };
    //     insert carrierAccountsToInsert;

    //     Proposed_Carrier__c proposedCarrierOne = RI_TestUtility.createProposedCarrier(carrierAccountOne.Id, policy.Id);
    //     Proposed_Carrier__c proposedCarrierTwo = RI_TestUtility.createProposedCarrier(carrierAccountTwo.Id, policy.Id);
    //     proposedCarrierOne.Status__c = 'Won';
    //     List<Proposed_Carrier__c> proposedCarrierToInsert = new List<Proposed_Carrier__c>{
    //         proposedCarrierOne,
    //         proposedCarrierTwo
    //     };
    //     insert proposedCarrierToInsert;

    //     policy = [
    //         SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :policy.Id
    //     ];
    //     System.assertEquals(
    //         policy.VRNA__Issuing_Carrier__c,
    //         proposedCarrierOne.Carrier_Name__c,
    //         'Won Proposal Carrier should be Issuing Carrier of Policy'
    //     );
    //     System.assertEquals(
    //         policy.VRNA__Initial_Premium_Amount__c,
    //         proposedCarrierOne.Premium__c,
    //         'Premium amount of Won Proposal Carrier should be Initial Premium Amount of Policy'
    //     );

    //     //Testing again by interchanging proposed carrier

    //     proposedCarrierOne.Status__c = 'Proposed to Insured';
    //     update proposedCarrierOne;
    //     proposedCarrierTwo.Status__c = 'Won';
    //     proposedCarrierTwo.Premium__c = 1212;
    //     update proposedCarrierTwo;

    //     policy = [
    //         SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :policy.Id
    //     ];

    //     System.assertEquals(
    //         policy.VRNA__Issuing_Carrier__c,
    //         proposedCarrierTwo.Carrier_Name__c,
    //         'Won Proposal Carrier should be Issuing Carrier of Policy'
    //     );

    //     System.assertEquals(
    //         policy.VRNA__Initial_Premium_Amount__c,
    //         proposedCarrierTwo.Premium__c,
    //         'Premium amount of Won Proposal Carrier should be Initial Premium Amount of Policy'
    //     );

    //     // If carrier|premium is changed intentionally for Won record, we need to update that to policy too.
    //     // This doesn't break the process because process will eventually take the values of the record which is marked Won.
    //     // This is nothing but needed to do just for UI reflection.
    //     proposedCarrierTwo.Carrier_Name__c = carrierAccountOne.Id;
    //     update proposedCarrierTwo;

    //     policy = [
    //         SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :policy.Id
    //     ];

    //     System.assertEquals(
    //         policy.VRNA__Issuing_Carrier__c,
    //         proposedCarrierTwo.Carrier_Name__c,
    //         'Won Proposal Carrier should be Issuing Carrier of Policy'
    //     );

    //     proposedCarrierTwo.Premium__c = 250;
    //     update proposedCarrierTwo;

    //     policy = [
    //         SELECT Id, VRNA__Issuing_Carrier__c, VRNA__Initial_Premium_Amount__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :policy.Id
    //     ];

    //     System.assertEquals(
    //         policy.VRNA__Initial_Premium_Amount__c,
    //         proposedCarrierTwo.Premium__c,
    //         'Premium amount of Won Proposal Carrier should be Initial Premium Amount of Policy'
    //     );
    // }
}
