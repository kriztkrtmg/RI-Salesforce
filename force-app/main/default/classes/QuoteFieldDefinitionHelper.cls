public without sharing class QuoteFieldDefinitionHelper {
    
    public static List<String> getSFFieldsFromDefinition(LineOfBusinessType lobType, QuestionCategoryType categoryType) {
        List<Quote_Field_Definition__mdt> fieldDefinitions = QuoteFieldDefinitionSelector.getDefinitionsByCategory(lobType, categoryType);
        List<String> sfFields = new List<String>();
        for(Quote_Field_Definition__mdt fieldDefinition : fieldDefinitions) {
            sfFields.add(fieldDefinition.SF_Field__c);
        }
        return sfFields;
    }

}