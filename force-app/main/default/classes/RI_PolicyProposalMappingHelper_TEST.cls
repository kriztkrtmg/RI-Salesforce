@IsTest
public with sharing class RI_PolicyProposalMappingHelper_TEST {
  @TestSetup
  static void prepareData(){
    AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
    insert billingFormat;

    AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
    insert bank;

    AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
    ledger.Name = 'Renegade Insurance LLC';
    insert ledger;
  }

  @IsTest
  public static void testProposalMappingObjectCreation() {
    Account userAccount = RI_TestUtility.createAccount('User Account');

    Account carrierAccount = RI_TestUtility.createAccount('Carrier Account');
    carrierAccount.RecordTypeId = RI_TestUtility.CARRIER_ACCOUNT;
		carrierAccount.VRNA__Issuing_Carrier__c = true;
		carrierAccount.VRNA__Billing_Company__c = true;

    insert new List<Account>{userAccount, carrierAccount};

    VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(userAccount.Id, false);
    insert policy;

    Proposed_Carrier__c proposedCarrier  = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
    proposedCarrier.Status__c = 'Won';
    insert proposedCarrier;

    Test.startTest();
    VRNA__Policy__c renewalPolicy = RI_TestUtility.createPolicy(userAccount.Id, 'New', false);
    renewalPolicy.VRNA__Prior_Expired_Policy__c = policy.Id;
    renewalPolicy.VRNA__Effective_Date__c = policy.VRNA__Expiration_Date__c;
    renewalPolicy.VRNA__Expiration_Date__c = policy.VRNA__Expiration_Date__c.addYears(1);
    renewalPolicy.VRNA__Agency__c = policy.VRNA__Agency__c;
		renewalPolicy.VRNA__Branch__c = Policy.VRNA__Branch__c;
    insert renewalPolicy;

    Test.stopTest();

    List<Superseding_Policy_Proposal_Mapping__c> proposalMappings = [ SELECT Id, Superseding_Policy__c, Carrier_Proposal__c from Superseding_Policy_Proposal_Mapping__c WHERE Current_Policy__c = :policy.Id ];
    System.assertEquals(1, proposalMappings.size(), 'Proposal mappings for current policy should exist.');
    System.assertEquals(proposalMappings[0].Superseding_Policy__c, renewalPolicy.Id, 'Superseding policy should be mapped.');
    System.assertEquals(proposalMappings[0].Carrier_Proposal__c, proposedCarrier.Id, 'Proposed Carrier should be mapped.');
  }
}