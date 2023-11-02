public without sharing class RI_QuoteFieldDefinitionHelper {
    
    public static List<String> getSFFieldsFromDefinition(RI_LineOfBusinessType lobType, RI_QuestionCategoryType categoryType) {
        List<Quote_Field_Definition__mdt> fieldDefinitions = RI_QuoteFieldDefinitionSelector.getDefinitionsByCategory(lobType, categoryType);
        List<String> sfFields = new List<String>();
        for(Quote_Field_Definition__mdt fieldDefinition : fieldDefinitions) {
            if(fieldDefinition.VRNA_Field__c != null){
                sfFields.add(fieldDefinition.VRNA_Field__c);
            }
        }
        return sfFields;
    }

}