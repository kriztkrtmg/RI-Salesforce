/**
 * @description       : Service class for renewal pipeline query operations
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-15-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
public with sharing class RI_RenewalPipelineQueryService {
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
    private static final Date TODAY = Date.today();
    private static final Date SIXTY_DAYS_FROM_NOW = TODAY.addDays(60);
    private static final Date THIRTY_DAYS_AGO = TODAY.addDays(-30);
    private static final Id USER_ID = UserInfo.getUserId();

    /**
     * @description Builds and executes a query for renewal pipeline data
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered renewal policies
     */
    public static List<VRNA__Policy__c> queryRenewals(RI_RenewalPipelineExtractorDto params) {
        // Set up the parameters
        List<String> recordTypes = RI_RenewalPipelineConstants.VALID_RECORD_TYPES;

        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_RenewalPipelineUtils.getFilteredValues(params.tagFilter, RI_RenewalPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_RenewalPipelineUtils.getFilteredValues(params.lobFilter, RI_RenewalPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_RenewalPipelineUtils.getFilteredValues(params.statusFilter, RI_RenewalPipelineConstants.VALID_STATUSES);

        // Get the current user's ID
        Id currentUserId = getUserId();
        Profile currentUserProfile = getUserProfile();

        // Set up the limit and offset
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;

        // Base query with common conditions
        String queryStr = 
            'SELECT ' + RI_RenewalPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND CCV_Policy__c = false ' +
            'AND (VRNA__Superseded_By__r.CCV_Policy__c = true ' +
            'OR VRNA__Superseded_By__c = null ' +
            'OR VRNA__Superseded_By__r.VRNA__Status__c NOT IN (\'Renewal\', \'New\', \'Non-Renewed\', \'Cancelled\', \'Flat Cancelled\', \'Pending Cancellation\', \'Not Written (Not Sold)\')) ' +
            'AND (VRNA__Status__c IN :filteredStatuses) ' +
            'AND (VRNA__Department__c IN :filteredLobs) ' +
            'AND (Renewal_Tag__c IN :filteredTags) ';
            if(currentUserProfile.Name != 'System Administrator'){
                queryStr += 'AND (OwnerId = :currentUserId OR VRNA__Account_Manager__c = :currentUserId OR Customer_Service_Representative__c =: currentUserId OR VRNA__Primary_Producer__c = :currentUserId) ';
            }
            queryStr += 'AND ( ' + // Start of inclusion criteria
                // Written record type AND status New AND expiration within 60 days
                '(VRNA__Status__c = \'New\' AND VRNA__Expiration_Date__c >= :TODAY AND VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
                'OR ' +
                // Written record type AND status Expired AND expired in last 30 days
                '(VRNA__Status__c = \'Expired\' AND VRNA__Expiration_Date__c >= :THIRTY_DAYS_AGO AND VRNA__Expiration_Date__c <= :TODAY) ' +
                'OR ' +
                // Written record type AND status Non-Renewed
                '(VRNA__Status__c = \'Non-Renewed\' AND VRNA__Expiration_Date__c >= :TODAY AND VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
                'OR ' +
                // Superseding policy with Renewal status and expiration within 60 days
                '(VRNA__Status__c = \'Renewal\' AND VRNA__Expiration_Date__c >= :TODAY AND VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
            ') ' +
            'AND ( ' + // Start of exclusion criteria for original policies
                // Exclude original policies that have a superseding renewal policy within 60 days
                'NOT (VRNA__Status__c IN (\'New\', \'Expired\', \'Non-Renewed\') ' +
                'AND VRNA__Superseded_By__r.VRNA__Status__c = \'Renewal\' ' +
                'AND VRNA__Superseded_By__r.VRNA__Expiration_Date__c >= :TODAY ' +
                'AND VRNA__Superseded_By__r.VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
            ') ';


        queryStr += RI_RenewalPipelineUtils.buildLOBFilter(filteredLobs);
        
        // Handle date range filter
        String dateFilterConditions = RI_RenewalPipelineUtils.buildDateRangeFilterConditions(params);
        queryStr += dateFilterConditions;
        
        // Handle premium filter
        String premiumFilterConditions = RI_RenewalPipelineUtils.buildPremiumFilterConditions(params.initialPremiumMinimumFilter, params.initialPremiumMaximumFilter);
        queryStr += premiumFilterConditions;
        
        queryStr += RI_RenewalPipelineUtils.buildSearchConditions(params.searchTerm);
        queryStr += ' ORDER BY Renewal_Tag_Priority__c ASC, VRNA__Expiration_Date__c ASC';
        queryStr += ' LIMIT :limitSize OFFSET :offsetSize';
        
        // Execute query and return results
        List<VRNA__Policy__c> rawRenewals = Database.query(queryStr);
        return RI_RenewalPipelineUtils.orderPoliciesByTag(rawRenewals);
    }

    /**
     * @description Counts renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @return Integer Count of matching renewal policies
     */
    public static Integer countRenewals(RI_RenewalPipelineExtractorDto params) {
        // Set up the parameters
        List<String> recordTypes = RI_RenewalPipelineConstants.VALID_RECORD_TYPES;
        Set<String> filteredTags = RI_RenewalPipelineUtils.getFilteredValues(params.tagFilter, RI_RenewalPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_RenewalPipelineUtils.getFilteredValues(params.lobFilter, RI_RenewalPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_RenewalPipelineUtils.getFilteredValues(params.statusFilter, RI_RenewalPipelineConstants.VALID_STATUSES);

        // Get the current user's ID
        Id currentUserId = getUserId();
        Profile currentUserProfile = getUserProfile();

        // Base query with common conditions
        String queryStr = 
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND CCV_Policy__c = false ' +
            'AND (VRNA__Superseded_By__r.CCV_Policy__c = true ' +
            'OR VRNA__Superseded_By__c = null ' +
            'OR VRNA__Superseded_By__r.VRNA__Status__c NOT IN (\'Renewal\', \'New\', \'Non-Renewed\', \'Cancelled\', \'Flat Cancelled\', \'Pending Cancellation\', \'Not Written (Not Sold)\')) ' +
            'AND (VRNA__Status__c IN :filteredStatuses) ' +
            'AND (VRNA__Department__c IN :filteredLobs) ' +
            'AND (Renewal_Tag__c IN :filteredTags) ';
            if(currentUserProfile.Name != 'System Administrator'){  
                queryStr += 'AND (OwnerId = :currentUserId OR VRNA__Account_Manager__c = :currentUserId OR Customer_Service_Representative__c =: currentUserId OR VRNA__Primary_Producer__c = :currentUserId) ';
            }
            queryStr += 'AND ( ' + // Start of inclusion criteria
                //  Written record type AND status New AND expiration within 60 days
                '(VRNA__Status__c = \'New\' AND VRNA__Expiration_Date__c >= :TODAY AND VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
                'OR ' +
                //  Written record type AND status Expired AND expired in last 30 days
                '(VRNA__Status__c = \'Expired\' AND VRNA__Expiration_Date__c >= :THIRTY_DAYS_AGO AND VRNA__Expiration_Date__c <= :TODAY) ' +
                'OR ' +
                //  Written record type AND status Non-Renewed
                '(VRNA__Status__c = \'Non-Renewed\' AND VRNA__Expiration_Date__c >= :TODAY AND VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
                'OR ' +
                // Superseding policy with Renewal status and expiration within 60 days
                '(VRNA__Status__c = \'Renewal\' AND VRNA__Expiration_Date__c >= :TODAY AND VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
            ') ' +
            'AND ( ' + // Start of exclusion criteria for original policies
                // Exclude original policies that have a superseding renewal policy within 60 days
                'NOT (VRNA__Status__c IN (\'New\', \'Expired\', \'Non-Renewed\') ' +
                'AND VRNA__Superseded_By__r.VRNA__Status__c = \'Renewal\' ' +
                'AND VRNA__Superseded_By__r.VRNA__Expiration_Date__c >= :TODAY ' +
                'AND VRNA__Superseded_By__r.VRNA__Expiration_Date__c <= :SIXTY_DAYS_FROM_NOW) ' +
            ') ';

        queryStr += RI_RenewalPipelineUtils.buildLOBFilter(filteredLobs);
        
        // Handle date range filter
        String dateFilterConditions = RI_RenewalPipelineUtils.buildDateRangeFilterConditions(params);
        queryStr += dateFilterConditions;
        
        // Handle premium filter
        String premiumFilterConditions = RI_RenewalPipelineUtils.buildPremiumFilterConditions(params.initialPremiumMinimumFilter, params.initialPremiumMaximumFilter);
        queryStr += premiumFilterConditions;
        
        queryStr += RI_RenewalPipelineUtils.buildSearchConditions(params.searchTerm);
        
        return Database.countQuery(queryStr);
    }
}