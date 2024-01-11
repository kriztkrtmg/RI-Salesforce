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
        
        Account account = RI_TestUtility.createAccount('Account A');
        insert account;
        
        Contact contact = RI_TestUtility.createContact();
        contact.AccountId = account.Id;
        insert contact;
        
        //ARRANGE: Create inbound lead form, partner and outreach records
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
          
        account.Inbound_Lead_Form__c = iblfNew.Id;
        account.Partner__c = partnerNew.Id;
        update account;
        
        Outreach__c outReachLegacy = new OutReach__c();
        outReachLegacy.Account__c = account.Id;
        outReachLegacy.Contact__c = contact.Id;
        insert outReachLegacy;
        Outreach__c outReachNew = new OutReach__c();
        outReachNew.Legacy_OutreachId__c = outReachLegacy.Id;
        outReachNew.Account__c = account.Id;
        outReachNew.Contact__c = contact.Id;
        insert outReachNew;

        //ACT: Batch script was run
        Test.startTest();
        Database.executeBatch(new RI_UpdateAccountFieldsBatch());
        Test.stopTest();
        
        //ASSERT: The outreach, partner and inbound lead form should be correctly populated
        account = [SELECT Id, OutReach__c, Partner__c, Inbound_Lead_Form__c FROM Account WHERE Id =: account.Id];

        System.assertEquals(outReachNew.Account__c, account.Id);
        System.assertEquals(iblfNew.Id, account.Inbound_Lead_Form__c);
        System.assertEquals(partnerNew.Id, account.Partner__c);
    }
}