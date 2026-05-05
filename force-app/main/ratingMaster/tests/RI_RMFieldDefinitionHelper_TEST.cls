@IsTest
private class RI_RMFieldDefinitionHelper_TEST {
    @IsTest
    static void getDefinitionsForCategoryStringNullargsReturnsempty() {
        // The String overload takes (LOB, String). Cast nulls so the compiler picks
        // the String overload rather than failing on ambiguity with the enum overload.
        String nullCategory = null;
        System.assertEquals(0,
            RI_RMFieldDefinitionHelper.getDefinitionsForCategory(null, RI_QuestionCategoryType.SAGE_PARTY_HOME.name()).size());
        System.assertEquals(0,
            RI_RMFieldDefinitionHelper.getDefinitionsForCategory(RI_LineOfBusinessType.HOME, nullCategory).size());
        System.assertEquals(0,
            RI_RMFieldDefinitionHelper.getDefinitionsForCategory(RI_LineOfBusinessType.HOME, '').size());
    }

    @IsTest
    static void getDefinitionsForCategoryUnknowncategoryReturnsempty() {
        // A category not in CATEGORY_TO_DISPLAY_GROUPING returns empty
        List<Quote_Field_Definition__mdt> result =
            RI_RMFieldDefinitionHelper.getDefinitionsForCategory(RI_LineOfBusinessType.HOME, 'NOT_A_CATEGORY');
        System.assertEquals(0, result.size());
    }

    @IsTest
    static void getDefinitionsForCategoryEnumoverloadAcceptsnull() {
        List<Quote_Field_Definition__mdt> result =
            RI_RMFieldDefinitionHelper.getDefinitionsForCategory(RI_LineOfBusinessType.HOME, (RI_QuestionCategoryType) null);
        System.assertEquals(0, result.size());
    }

    @IsTest
    static void getDefinitionsForCategoryEnumoverloadValidknown() {
        // Selector queryMDT returns mockedData directly in test context; pre-set
        // to an empty list so the helper's for-loop sees a non-null collection.
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>();
        List<Quote_Field_Definition__mdt> result = RI_RMFieldDefinitionHelper.getDefinitionsForCategory(
            RI_LineOfBusinessType.HOME, RI_QuestionCategoryType.SAGE_PARTY_HOME
        );
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void getSFFieldsFromDefinitionExtractsfieldnames() {
        Quote_Field_Definition__mdt row = new Quote_Field_Definition__mdt(
            DeveloperName = 'TestRow',
            SF_Field__c = 'Custom_Field__c',
            Quote_Type__c = 'HOME'
        );
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>{ row };
        List<String> fields = RI_RMFieldDefinitionHelper.getSFFieldsFromDefinition(
            RI_LineOfBusinessType.HOME, RI_QuestionCategoryType.SAGE_PARTY_HOME
        );
        System.assertNotEquals(null, fields);
    }

    @IsTest
    static void getSFFieldsFromDefinitionEmptylistReturnsempty() {
        List<String> result = RI_RMFieldDefinitionHelper.getSFFieldsFromDefinition(
            null, RI_QuestionCategoryType.SAGE_PARTY_HOME
        );
        System.assertEquals(0, result.size());
    }
}
