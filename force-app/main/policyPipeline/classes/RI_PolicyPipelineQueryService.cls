/**
 * @description       : Service class for policy pipeline query operations
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-15-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
public with sharing class RI_PolicyPipelineQueryService {
    private static Id userId;
    private static Profile userProfile;
        
    /**
    * Get the current user's ID (cached)
    */
    private static Id getUserId() {
        if (userId == null) {
            userId = UserInfo.getUserId();
        }
        return userId;
    }
        
    /**
    * Get the current user's profile (cached)
    */
    private static Profile getUserProfile() {
        if (userProfile == null) {
            userProfile = [SELECT Id, Name FROM Profile WHERE Id = :UserInfo.getProfileId()];
        }
        return userProfile;
    }




    /**
     * @description Builds and executes a query for policy pipeline data
     * @param params RI_PolicyPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    public static List<VRNA__Policy__c> queryPolicies(RI_PolicyPipelineExtractorDto params) {
        // Set up the parameters
        List<String> recordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
        
        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredValues(params.tagFilter, RI_PolicyPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_PolicyPipelineUtils.getFilteredValues(params.lobFilter, RI_PolicyPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, RI_PolicyPipelineConstants.VALID_STATUSES);
        // Get the current user's ID
        Id currentUserId = getUserId();
        Profile currentUserProfile = getUserProfile();
        // Get the limit and offset size
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;

        String queryStr = 
            'SELECT ' + RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ';

        if(currentUserProfile.Name != 'System Administrator'){
            queryStr += 'AND (OwnerId = :currentUserId OR VRNA__Account_Manager__c = :currentUserId OR Customer_Service_Representative__c = :currentUserId OR VRNA__Primary_Producer__c = :currentUserId) ';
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
        List<String> recordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;
        
        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_PolicyPipelineUtils.getFilteredValues(params.tagFilter, RI_PolicyPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_PolicyPipelineUtils.getFilteredValues(params.lobFilter, RI_PolicyPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_PolicyPipelineUtils.getFilteredValues(params.statusFilter, RI_PolicyPipelineConstants.VALID_STATUSES);
        // Get the current user's ID
        Id currentUserId = getUserId();
        Profile currentUserProfile = getUserProfile();
       
        String queryStr = 
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND VRNA__Status__c IN :filteredStatuses ' +
            'AND CCV_Policy__c = false ' +
            'AND Tag__c IN :filteredTags ';

        if(currentUserProfile.Name != 'System Administrator'){
            queryStr += 'AND (OwnerId = :currentUserId OR VRNA__Account_Manager__c = :currentUserId OR Customer_Service_Representative__c = :currentUserId OR VRNA__Primary_Producer__c = :currentUserId) ';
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
} 