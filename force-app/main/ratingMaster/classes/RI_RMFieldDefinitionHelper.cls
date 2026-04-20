/**
 * ratingMaster-owned helper for reading Quote_Field_Definition__mdt records.
 * Uses the display-grouping selector variant so ratingMaster has no runtime
 * dependency on the questionApi RI_QuestionWrapperHelper.
 */
public without sharing class RI_RMFieldDefinitionHelper {
    /**
     * Returns the MDT records whose Question_Id__c maps a Phoenix question to an SObject field,
     * filtered by LOB + category. Category is the Phoenix enum name (e.g. 'SAGE_PARTY_HOME');
     * this helper translates it to the MDT display grouping internally.
     */
    public static List<Quote_Field_Definition__mdt> getDefinitionsForCategory(
        RI_LineOfBusinessType lobType,
        String category
    ) {
        if (lobType == null || String.isBlank(category)) {
            return new List<Quote_Field_Definition__mdt>();
        }
        String displayGrouping = RI_RMQuestionWrapperHelper.CATEGORY_TO_DISPLAY_GROUPING.get(category);
        if (String.isBlank(displayGrouping)) {
            return new List<Quote_Field_Definition__mdt>();
        }
        return RI_QuoteFieldDefinitionSelector.getDefinitionsByDisplayGrouping(lobType.name(), displayGrouping);
    }

    /**
     * Overload accepting the typed category enum — mirrors the shape RI_RMAssetService uses
     * when it fetches SF field lists for selectors.
     */
    public static List<Quote_Field_Definition__mdt> getDefinitionsForCategory(
        RI_LineOfBusinessType lobType,
        RI_QuestionCategoryType categoryType
    ) {
        return getDefinitionsForCategory(lobType, categoryType == null ? null : categoryType.name());
    }

    /**
     * Returns the SObject field names for a category so selectors can query dynamically.
     * Replaces the ratingMaster callsites that previously routed through
     * RI_QuoteFieldDefinitionHelper (which transitively called questionApi).
     */
    public static List<String> getSFFieldsFromDefinition(
        RI_LineOfBusinessType lobType,
        RI_QuestionCategoryType categoryType
    ) {
        List<Quote_Field_Definition__mdt> defs = getDefinitionsForCategory(lobType, categoryType);
        List<String> sfFields = new List<String>();
        for (Quote_Field_Definition__mdt def : defs) {
            if (String.isNotBlank(def.SF_Field__c)) {
                sfFields.add(def.SF_Field__c);
            }
        }
        return sfFields;
    }
}
