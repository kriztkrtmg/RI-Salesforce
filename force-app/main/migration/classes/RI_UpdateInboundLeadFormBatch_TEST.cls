@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_UpdateInboundLeadFormBatch_TEST {

    @isTest
    public static void givenIBLFWithLegacyParentIds_When_RI_UpdateInboundLeadFormBatch_isRun_ThenUpdateTheReferenceFields() {
        // ARRANGE: Create inbound lead form, partner, and outreach records
        Partner__c partnerOld = RI_TestUtility.createPartner();
        insert partnerOld;

        Inbound_Lead_Form__c iblfOld = RI_TestUtility.createInboundLeadForm();
        iblfOld.Partner__c = partnerOld.Id;
        insert iblfOld;

        Inbound_Lead_Form__c iblfNew = RI_TestUtility.createInboundLeadForm();
        iblfNew.Legacy_Inbound_Lead_FormId__c = iblfOld.Id;
        iblfNew.Legacy_PartnerId__c = iblfOld.Partner__c;
        insert iblfNew;

        Partner__c partnerNew = RI_TestUtility.createPartner();
        partnerNew.Legacy_PartnerId__c = partnerOld.Id; // Use the Legacy_PartnerId__c for linking
        insert partnerNew;

        // ACT: Batch script was run
        Test.startTest();
        Database.executeBatch(new RI_UpdateInboundLeadFormBatch());
        Test.stopTest();

        // ASSERT: The partner id should be correctly populated
        System.debug('IBLF Id: ' + iblfNew.Id);
        Inbound_Lead_Form__c iblf = [SELECT Id, Partner__c FROM Inbound_Lead_Form__c WHERE Id = :iblfNew.Id LIMIT 1];
        System.debug('Retrieved IBLF record: ' + iblf);
        System.assertEquals(partnerNew.Id, iblf.Partner__c, 'Incorrect Partner__c on Inbound_Lead_Form__c record');
    }
}