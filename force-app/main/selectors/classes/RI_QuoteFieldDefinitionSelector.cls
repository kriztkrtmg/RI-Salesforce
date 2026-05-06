@SuppressWarnings( 'PMD.ApexSOQLInjection' )
public without sharing class RI_QuoteFieldDefinitionSelector {
    @TestVisible
    static List<Quote_Field_Definition__mdt> mockedData;
    static List<String> fieldList = new List<String>{
        'Id',
        'acordPath__c',
        'Category__c',
        'isCurrency__c',
        'isEmail__c',
        'isPhone__c',
        'isSSN__c',
        'Label__c',
        'canBePastDate__c',
        'Question_Id__c',
        'Quote_Type__c',
        'isRequired__c',
        'SF_Field__c',
        'Secondary_SF_Field__c',
        'sObject_Source__c',
        'Secondary_sObject_Source__c',
        'Question_Order__c',
        'Field_Type__c',
        'Address_Prefix__c',
        'Secondary_Address_Prefix__c',
        'VRNA_Field__c'
    };

    public static void setFieldList(List<String> newFieldList){
        fieldList = newFieldList;
    }

    static List<String> getFieldList(){
        return fieldList;
    }

    public static List<Quote_Field_Definition__mdt> getDefinitonsForType(RI_LineOfBusinessType lobType){
        String quoteType = lobType.name();

        String query = 'SELECT ' + String.join(getFieldList(), ',') + ' FROM Quote_Field_Definition__mdt';
        query += ' WHERE Quote_Type__c = \'' + quoteType + '\'';
        return queryMDT(query);
    }

    public static List<Quote_Field_Definition__mdt> getDefinitionsByCategory(RI_LineOfBusinessType lobType, RI_QuestionCategoryType categoryType){
        String quoteType = lobType.name();
        String catType = RI_QuestionWrapperHelper.CATEGORY_TO_DISPLAY_GROUPING.get(categoryType.name());

        String query = 'SELECT ' + String.join(getFieldList(), ',') + ' FROM Quote_Field_Definition__mdt';
        query += ' WHERE Quote_Type__c = \'' + quoteType + '\'';
        query += ' AND Category__c = \'' + catType + '\'';
        return queryMDT(query);
    }

    // Display-grouping variant used by ratingMaster — caller passes the already-translated
    // Category__c value (e.g. "Property Information") so we don't depend on the questionApi
    // CATEGORY_TO_DISPLAY_GROUPING map. Keeps ratingMaster isolated from the old feature.
    public static List<Quote_Field_Definition__mdt> getDefinitionsByDisplayGrouping(String quoteType, String displayGrouping){
        if(String.isBlank(quoteType) || String.isBlank(displayGrouping)){
            return new List<Quote_Field_Definition__mdt>();
        }
        String safeType = String.escapeSingleQuotes(quoteType);
        String safeGrouping = String.escapeSingleQuotes(displayGrouping);

        String query = 'SELECT ' + String.join(getFieldList(), ',') + ' FROM Quote_Field_Definition__mdt';
        query += ' WHERE Quote_Type__c = \'' + safeType + '\'';
        query += ' AND Category__c = \'' + safeGrouping + '\'';
        return queryMDT(query);
    }

    static List<Quote_Field_Definition__mdt> queryMDT(String query){
        if(Test.isRunningTest()){
            return mockedData;
        }
        return Database.query(query);
    }
}
