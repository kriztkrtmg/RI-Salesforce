/**
 * @description       : Service class for policy pipeline query operations
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-03-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
public with sharing class RI_PolicyPipelineQueryService {
    private static final Id USER_ID = UserInfo.getUserId();
    private static final String USER_PROFILE_NAME = RI_Utils.getUserProfileName();
    private static final List<String> RECORD_TYPES = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
    /**
     * @description Builds and executes a query for policy pipeline data
     * @param params RI_PolicyPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    public static List<VRNA__Policy__c> queryPolicies(RI_PolicyPipelineExtractorDto params) {
        // Set up the parameters
        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredValues(params.tagFilter, RI_PolicyPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_PolicyPipelineUtils.getFilteredValues(params.lobFilter, RI_PolicyPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, RI_PolicyPipelineConstants.VALID_STATUSES);
        // Get the limit and offset size
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;

        String queryStr = 
            'SELECT ' + RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :RECORD_TYPES ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ';

        if(USER_PROFILE_NAME != 'System Administrator'){
            queryStr += 'AND (OwnerId = :USER_ID OR VRNA__Account_Manager__c = :USER_ID OR Customer_Service_Representative__c = :USER_ID OR VRNA__Primary_Producer__c = :USER_ID) ';
        }
        queryStr += RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        queryStr += RI_PolicyPipelineUtils.buildLobFilterConditions(filteredLobs);
        queryStr += RI_PolicyPipelineUtils.buildPremiumFilterConditions(
            params.initialPremiumMinimumFilter,
            params.initialPremiumMaximumFilter
        );
        queryStr += RI_PolicyPipelineUtils.buildSearchConditions(params.searchTerm);
        queryStr += ' ORDER BY Tag_Priority__c ASC, CreatedDate DESC';
        queryStr += ' LIMIT :limitSize OFFSET :offsetSize';
        
        // Execute the query
        List<VRNA__Policy__c> rawPolicies = Database.query(queryStr);
        
        // Return filtered or ordered policies -- If filter is applied, return filtered policies, else filtering is not needed
        return RI_PolicyPipelineUtils.orderPoliciesByTag(rawPolicies);
    }
    
    /**
     * @description Counts policies matching filter criteria
     * @param params RI_PolicyPipelineCountDto Parameters for filtering
     * @return Integer Count of matching policies
     */
    public static Integer countPolicies(RI_PolicyPipelineExtractorDto params) {
        // Set up the parameters
        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredValues(params.tagFilter, RI_PolicyPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_PolicyPipelineUtils.getFilteredValues(params.lobFilter, RI_PolicyPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, RI_PolicyPipelineConstants.VALID_STATUSES);
       
        String queryStr = 
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :RECORD_TYPES ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ';

        if(USER_PROFILE_NAME != 'System Administrator'){
            queryStr += 'AND (OwnerId = :USER_ID OR VRNA__Account_Manager__c = :USER_ID OR Customer_Service_Representative__c = :USER_ID OR VRNA__Primary_Producer__c = :USER_ID) ';
        }

        queryStr += RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        queryStr += RI_PolicyPipelineUtils.buildLobFilterConditions(filteredLobs);
        queryStr += RI_PolicyPipelineUtils.buildPremiumFilterConditions(
            params.initialPremiumMinimumFilter,
            params.initialPremiumMaximumFilter
        );
        queryStr += RI_PolicyPipelineUtils.buildSearchConditions(params.searchTerm);
        
        // Execute the query
        return Database.countQuery(queryStr);
    }

    /**
     * @description Retrieves total opportunity data including initial premium sum, count, and tag distribution
     * @return Map<String, Object> Contains totalPremium, totalOpportunities, and tagCounts
     */
     public static Map<String, Object> getTotalOpportunityData() {
        // Set up the parameters
        List<String> defaultTags = RI_PolicyPipelineConstants.VALID_TAG_TYPES;
        List<String> defaultLobs = RI_PolicyPipelineConstants.VALID_LOBS;
        List<String> defaultStatuses = RI_PolicyPipelineConstants.VALID_STATUSES;

        String whereClause = 
            'RecordType.DeveloperName IN :RECORD_TYPES ' +
            'AND VRNA__Status__c IN :defaultStatuses ' +
            'AND VRNA__Department__c IN :defaultLobs ' +
            'AND Tag__c IN :defaultTags ' +
            'AND CCV_Policy__c = false ';

        if(USER_PROFILE_NAME != 'System Administrator'){
            whereClause += 'AND (OwnerId = :USER_ID OR VRNA__Account_Manager__c = :USER_ID OR Customer_Service_Representative__c = :USER_ID OR VRNA__Primary_Producer__c = :USER_ID) ';
        }

        // Query for total premium
        String totalPremiumQuery = 'SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium, Count(Id) totalOpportunities FROM VRNA__Policy__c WHERE ' + whereClause;
        AggregateResult totalPremium = Database.query(totalPremiumQuery);
        Decimal totalPremiumAmount = (Decimal)totalPremium.get('totalPremium') ?? 0;
        Integer totalOpportunities = (Integer)totalPremium.get('totalOpportunities') ?? 0;
        // Query for tag counts
        String tagCountsQuery = 'SELECT Tag__c FROM VRNA__Policy__c WHERE ' + whereClause;
        List<VRNA__Policy__c> tagResults = Database.query(tagCountsQuery);
        Map<String, Integer> tagCounts = RI_PolicyPipelineUtils.getTagCounts(tagResults, defaultTags);

return new Map<String, Object>{
    'totalPremium' => totalPremiumAmount?.setScale(2) ?? 0,
     'totalOpportunities' => totalOpportunities,
     'tagCounts' => tagCounts
  };
    }
    
} 