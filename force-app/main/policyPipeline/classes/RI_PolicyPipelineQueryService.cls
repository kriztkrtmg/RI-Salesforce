/**
 * @description       : Service class for policy pipeline query operations
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-02-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
public with sharing class RI_PolicyPipelineQueryService {
    /**
     * @description Builds and executes a query for policy pipeline data
     * @param params RI_PolicyPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    public static List<VRNA__Policy__c> queryPolicies(RI_PolicyPipelineExtractorDto params) {
        // Set up the parameters
        List<String> recordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
        List<String> statuses = RI_PolicyPipelineConstants.VALID_STATUSES;
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredTags(params.tagFilter);
        Id userId = UserInfo.getUserId();
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;
        String searchPattern = String.isNotBlank(params.searchTerm) ? '%' + String.escapeSingleQuotes(params.searchTerm) + '%' : '';
        String searchTermExact = String.isNotBlank(params.searchTerm) ? String.escapeSingleQuotes(params.searchTerm) : '';
        
        // Build the base query
        String queryStr = 
            'SELECT ' + RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND VRNA__Status__c IN :statuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ' +
            'AND OwnerId = :userId';
        
        // Add search filter to query if search term is provided
        if (String.isNotBlank(params.searchTerm)) {
            queryStr += ' AND (Name LIKE :searchPattern ' +
                'OR VRNA__Account__r.Name LIKE :searchPattern ' +
                'OR VRNA__Account__r.VRNA__Email__c LIKE :searchPattern ' +
                'OR VRNA__Account__r.Phone LIKE :searchPattern ' +
                'OR Id = :searchTermExact ' +
                'OR VRNA__Account__r.Id = :searchTermExact) ';
        }
        
        // Add ordering, limit and offset
        queryStr += ' ORDER BY CreatedDate DESC LIMIT :limitSize OFFSET :offsetSize';
        
        // Execute the query
        List<VRNA__Policy__c> rawPolicies = Database.query(queryStr);
        
        // Return filtered or ordered policies -- If filter is applied, return filtered policies, else filtering is not needed
        return RI_PolicyPipelineUtils.isTagFiltered(params.tagFilter) ? rawPolicies : RI_PolicyPipelineUtils.orderPoliciesByTag(rawPolicies);
    }
    
    /**
     * @description Counts policies matching filter criteria
     * @param tagFilter String tag filter to apply
     * @param searchTerm String search term to filter by
     * @return Integer Count of matching policies
     */
    public static Integer countPolicies(String tagFilter, String searchTerm) {
        // Set up the parameters
        List<String> recordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
        List<String> statuses = RI_PolicyPipelineConstants.VALID_STATUSES;
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredTags(tagFilter);
        Id userId = UserInfo.getUserId();
        String searchPattern = String.isNotBlank(searchTerm) ? '%' + String.escapeSingleQuotes(searchTerm) + '%' : '';
        String searchTermExact = String.isNotBlank(searchTerm) ? String.escapeSingleQuotes(searchTerm) : '';
        
        // Build the query
        String queryStr = 
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND VRNA__Status__c IN :statuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ' +
            'AND OwnerId = :userId';
        
        // Add search filter to query if search term is provided
        if (String.isNotBlank(searchTerm)) {
            queryStr += ' AND (Name LIKE :searchPattern ' +
                'OR VRNA__Account__r.Name LIKE :searchPattern ' +
                'OR VRNA__Account__r.VRNA__Email__c LIKE :searchPattern ' +
                'OR VRNA__Account__r.Phone LIKE :searchPattern ' +
                'OR Id = :searchTermExact ' +
                'OR VRNA__Account__r.Id = :searchTermExact) ';
        }
        
        // Execute the query
        return Database.countQuery(queryStr);
    }
} 