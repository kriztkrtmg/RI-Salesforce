@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_UpdateAccountFieldsBatch_TEST {

    /**
     * Given: Account record with legacy partner, legacy inbound lead form, legacy outreach
     * When: Batch script is run
     * Then: Populate partner, inbound lead form and outreach with correct Ids
     */
    @isTest
    public static void givenAccountWithLegacyParentIds_WhenRI_UpdateAccountFieldsBatchIsRun_ThenUpdateTheReferenceFields(){
        
        //ARRANGE: Create inbound lead form, partner and outreach records
        Account oldAccount = RI_TestUtility.createAccount('Account X');
        insert oldAccount;
        
        Contact oldContact = RI_TestUtility.createContact();
        oldContact.AccountId = oldAccount.Id;
        insert oldContact;
        
        Inbound_Lead_Form__c iblfLegacy = RI_TestUtility.createInboundLeadForm();
        insert iblfLegacy;
        Inbound_Lead_Form__c iblfNew = RI_TestUtility.createInboundLeadForm();
        iblfNew.Legacy_Inbound_Lead_FormId__c = iblfLegacy.Id;
        insert iblfNew;
        
        Partner__c partnerLegacy = RI_TestUtility.createPartner();
        insert partnerLegacy;
        Partner__c partnerNew = RI_TestUtility.createPartner();
        partnerNew.Legacy_PartnerId__c = partnerLegacy.Id;
        insert partnerNew;
        
        Outreach__c outReachLegacy = new OutReach__c();
        outReachLegacy.Contact__c = oldContact.Id;
        outReachLegacy.Account__c = oldAccount.Id;
        insert outReachLegacy;
        Outreach__c outReachNew = new OutReach__c();
        outReachNew.Legacy_OutreachId__c = outReachLegacy.Id;
        outReachNew.Contact__c = oldContact.Id;
        outReachNew.Account__c = oldAccount.Id;
        insert outReachNew;
        
        Account account = RI_TestUtility.createAccount('Account A');
        account.Legacy_OutreachId__c = outReachLegacy.Id;
        account.Legacy_Inbound_Lead_FormId__c = iblfLegacy.Id;
        account.Legacy_PartnerId__c = partnerLegacy.Id;
        insert account;
        
        //ACT: Batch script was run
        Test.startTest();
        Database.executeBatch(new RI_UpdateAccountFieldsBatch());
        Test.stopTest();
        
        //ASSERT: The outreach, partner and inbound lead form should be correctly populated
        account = [SELECT Id, OutReach__c, Partner__c, Inbound_Lead_Form__c FROM Account WHERE Id =: account.Id];
        System.assertEquals(outReachNew.Id, account.Outreach__c);
        System.assertEquals(iblfNew.Id, account.Inbound_Lead_Form__c);
        System.assertEquals(partnerNew.Id, account.Partner__c);
    }
}