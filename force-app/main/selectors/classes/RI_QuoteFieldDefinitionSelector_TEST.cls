/**
 * @description Test class for RI_QuoteFieldDefinitionSelector.
 *              Covers getDefinitonsForType and getDefinitionsByCategory using
 *              mockedData injection since Quote_Field_Definition__mdt is metadata.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_QuoteFieldDefinitionSelector_TEST {
    @isTest
    static void testGetDefinitionsForTypeAuto() {
        Quote_Field_Definition__mdt mockDef = new Quote_Field_Definition__mdt(
            Label = 'Test Field',
            Quote_Type__c = 'AUTO'
        );
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>{ mockDef };

        Test.startTest();
        List<Quote_Field_Definition__mdt> result = RI_QuoteFieldDefinitionSelector.getDefinitonsForType(
            RI_LineOfBusinessType.AUTO
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 definition for AUTO type');
        System.assertEquals('AUTO', result[0].Quote_Type__c, 'Quote type mismatch');
    }

    @isTest
    static void testGetDefinitionsForTypeHome() {
        Quote_Field_Definition__mdt mockDef = new Quote_Field_Definition__mdt(
            Label = 'Home Field',
            Quote_Type__c = 'HOME'
        );
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>{ mockDef };

        Test.startTest();
        List<Quote_Field_Definition__mdt> result = RI_QuoteFieldDefinitionSelector.getDefinitonsForType(
            RI_LineOfBusinessType.HOME
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 definition for HOME type');
    }

    @isTest
    static void testGetDefinitionsForTypeNoResults() {
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>();

        Test.startTest();
        List<Quote_Field_Definition__mdt> result = RI_QuoteFieldDefinitionSelector.getDefinitonsForType(
            RI_LineOfBusinessType.AUTO
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 definitions when mock is empty');
    }

    @isTest
    static void testGetDefinitionsByCategoryPositive() {
        Quote_Field_Definition__mdt mockDef = new Quote_Field_Definition__mdt(
            Label = 'Driver Category Field',
            Quote_Type__c = 'AUTO',
            Category__c = 'Driver'
        );
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>{ mockDef };

        Test.startTest();
        List<Quote_Field_Definition__mdt> result = RI_QuoteFieldDefinitionSelector.getDefinitionsByCategory(
            RI_LineOfBusinessType.AUTO,
            RI_QuestionCategoryType.SAGE_DRIVER
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 definition for AUTO/SAGE_DRIVER category');
    }

    @isTest
    static void testSetFieldList() {
        List<String> customFields = new List<String>{ 'Id', 'Label__c' };

        Test.startTest();
        RI_QuoteFieldDefinitionSelector.setFieldList(customFields);
        Test.stopTest();

        System.assert(true, 'setFieldList should not throw');
    }

    @isTest
    static void testGetDefinitionsForTypeBulk() {
        List<Quote_Field_Definition__mdt> mockDefs = new List<Quote_Field_Definition__mdt>();
        for (Integer i = 0; i < 200; i++) {
            mockDefs.add(new Quote_Field_Definition__mdt(Label = 'Field ' + i, Quote_Type__c = 'AUTO'));
        }
        RI_QuoteFieldDefinitionSelector.mockedData = mockDefs;

        Test.startTest();
        List<Quote_Field_Definition__mdt> result = RI_QuoteFieldDefinitionSelector.getDefinitonsForType(
            RI_LineOfBusinessType.AUTO
        );
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 mocked definitions');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
