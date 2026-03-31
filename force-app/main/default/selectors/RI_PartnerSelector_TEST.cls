/**
 * @description Test class for RI_PartnerSelector.
 *              Covers getPartnersByPartnerIds with positive, negative,
 *              mocked-data, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_PartnerSelector_TEST {
    @isTest
    static void testGetPartnersByPartnerIdsPositive() {
        Account company = RI_TestUtility.createAccount('Partner Company');
        insert company;

        Partner__c partner = new Partner__c(
            Name = 'Test Partner',
            Email__c = 'partner@test.com',
            Company__c = company.Id
        );
        insert partner;

        Test.startTest();
        List<Partner__c> result = RI_PartnerSelector.getPartnersByPartnerIds(new List<Id>{ partner.Id });
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 partner by Id');
        System.assertEquals(partner.Id, result[0].Id, 'Partner Id mismatch');
    }

    @isTest
    static void testGetPartnersByPartnerIdsNotFound() {
        RI_PartnerSelector.mockedData = new List<Partner__c>();

        Test.startTest();
        List<Partner__c> result = RI_PartnerSelector.getPartnersByPartnerIds(
            new List<Id>{ RI_TestUtility.getFakeId(Partner__c.SObjectType) }
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 partners for fake Id');
    }

    @isTest
    static void testGetPartnersByPartnerIdsWithMockedData() {
        Partner__c mockPartner = new Partner__c(Name = 'Mocked Partner');
        RI_PartnerSelector.mockedData = new List<Partner__c>{ mockPartner };

        Test.startTest();
        List<Partner__c> result = RI_PartnerSelector.getPartnersByPartnerIds(
            new List<Id>{ RI_TestUtility.getFakeId(Partner__c.SObjectType) }
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked partner');
        System.assertEquals('Mocked Partner', result[0].Name, 'Mocked partner name mismatch');
    }

    @isTest
    static void testGetPartnersByPartnerIdsBulk() {
        List<Partner__c> mockPartners = new List<Partner__c>();
        List<Id> fakeIds = new List<Id>();
        for (Integer i = 0; i < 200; i++) {
            mockPartners.add(new Partner__c(Name = 'Partner ' + i));
            fakeIds.add(RI_TestUtility.getFakeId(Partner__c.SObjectType));
        }
        RI_PartnerSelector.mockedData = mockPartners;

        Test.startTest();
        List<Partner__c> result = RI_PartnerSelector.getPartnersByPartnerIds(fakeIds);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 mocked partners');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
