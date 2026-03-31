/**
 * @description Utility class for Quote Assist Pipeline operations
 * @author      Ranjan Koirala
 * @group       Quote Assist Pipeline
 */
public with sharing class RI_QuoteAssistPipelineUtils {
    /**
     * @description Builds search conditions for the query.
     *              Searches across QA name, policy name, and account name.
     *              Also matches by Salesforce ID if the search term is a valid 15/18-char ID.
     * @param searchTerm Search term to filter by
     * @return Search conditions prefixed with ' AND ', or empty string if blank
     */
    public static String buildSearchConditions(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return '';
        }

        String likePattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
        String safeValue = String.escapeSingleQuotes(searchTerm);

        List<String> clauses = new List<String>{
            'Name LIKE \'' +
            likePattern +
            '\'',
            'Policy__r.Name LIKE \'' +
            likePattern +
            '\'',
            'Policy__r.VRNA__Account__r.Name LIKE \'' +
            likePattern +
            '\''
        };

        if (isSalesforceId(searchTerm)) {
            clauses.add('Id = \'' + safeValue + '\'');
            clauses.add('Policy__r.Id = \'' + safeValue + '\'');
            clauses.add('Policy__r.VRNA__Account__r.Id = \'' + safeValue + '\'');
        }

        return ' AND (' + String.join(clauses, ' OR ') + ') ';
    }

    private static Boolean isSalesforceId(String value) {
        return (value.length() == 15 || value.length() == 18) && Pattern.matches('^[a-zA-Z0-9]+$', value);
    }
}
