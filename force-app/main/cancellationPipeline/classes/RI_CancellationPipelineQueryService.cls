    /**
    * @description       : Service class for cancellation pipeline query operations
    * @author            : Sankalpa KC
    * @group             : 
    * @last modified on  : 05-15-2025
    * @last modified by  : Sankalpa KC
    **/
    @SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
    public with sharing class RI_CancellationPipelineQueryService {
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
        * @description Builds and executes a query for cancellation pipeline data
        * @param params RI_CancellationPipelineExtractorDto Parameters for filtering and pagination
        * @return List<VRNA__Policy__c> List of filtered and ordered policies
        */
        public static List<VRNA__Policy__c> queryPolicies(RI_CancellationPipelineExtractorDto params) {
            // Get filtered values
            List<String> recordTypes = RI_CancellationPipelineConstants.VALID_RECORD_TYPES;
            Set<String> filteredTags = RI_CancellationPipelineUtils.getFilteredValues(params.tagFilter, RI_CancellationPipelineConstants.VALID_TAG_TYPES);
            Set<String> filteredLobs = RI_CancellationPipelineUtils.getFilteredValues(params.lobFilter, RI_CancellationPipelineConstants.VALID_LOBS);
            Set<String> filteredStatuses = RI_CancellationPipelineUtils.getFilteredValues(params.statusFilter, RI_CancellationPipelineConstants.VALID_STATUSES);
            
            Id currentUserId = getUserId();
            Profile profile = getUserProfile();

            Integer limitSize = params.limitSize != null ? params.limitSize : 25; // Default to 25 if null
            Integer offsetSize = params.offsetSize != null ? params.offsetSize : 0; // Default to 0 if null

            // Build query
            String queryStr = 'SELECT ' + RI_CancellationPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
                             'FROM VRNA__Policy__c ' +
                             'WHERE RecordType.DeveloperName IN :recordTypes ' +
                             'AND VRNA__Status__c IN :filteredStatuses ' +
                             'AND CCV_Policy__c = false ' +
                             'AND Cancellation_Tag__c IN :filteredTags ';

            if(profile.Name != 'System Administrator'){
                queryStr += 'AND (OwnerId = :currentUserId OR VRNA__Account_Manager__c = :currentUserId OR Customer_Service_Representative__c = :currentUserId OR VRNA__Primary_Producer__c = :currentUserId) ';
            }
            queryStr += RI_CancellationPipelineUtils.buildDateFilterConditions(params);
            queryStr += RI_CancellationPipelineUtils.buildAdditionalDateFilterConditions(params);
            queryStr += RI_CancellationPipelineUtils.buildLobFilterConditions(filteredLobs);
            queryStr += RI_CancellationPipelineUtils.buildPremiumFilterConditions(
                params.initialPremiumMinimumFilter,
                params.initialPremiumMaximumFilter
            );
            queryStr += RI_CancellationPipelineUtils.buildSearchConditions(params.searchTerm);
            queryStr += ' ORDER BY Cancellation_Tag_Priority__c ASC, VRNA__Cancellation_Date__c ASC';
            queryStr += ' LIMIT :limitSize OFFSET :offsetSize';
            
            // Execute query and return results
            List<VRNA__Policy__c> rawPolicies = Database.query(queryStr);
            return RI_CancellationPipelineUtils.orderPoliciesByTag(rawPolicies);
        }
        
        /**
        * @description Counts policies matching filter criteria
        * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
        * @return Integer Count of matching policies
        */
        public static Integer countPolicies(RI_CancellationPipelineExtractorDto params) {
            // Get filtered values
            List<String> recordTypes = RI_CancellationPipelineConstants.VALID_RECORD_TYPES;
            Set<String> filteredTags = RI_CancellationPipelineUtils.getFilteredValues(params.tagFilter, RI_CancellationPipelineConstants.VALID_TAG_TYPES);
            Set<String> filteredLobs = RI_CancellationPipelineUtils.getFilteredValues(params.lobFilter, RI_CancellationPipelineConstants.VALID_LOBS);
            Set<String> filteredStatuses = RI_CancellationPipelineUtils.getFilteredValues(params.statusFilter, RI_CancellationPipelineConstants.VALID_STATUSES);
            
            Id currentUserId = getUserId();
            Profile profile = getUserProfile();
            
            // Build query
            String queryStr = 'SELECT COUNT() FROM VRNA__Policy__c ' +
                             'WHERE RecordType.DeveloperName IN :recordTypes ' +
                             'AND VRNA__Status__c IN :filteredStatuses ' +
                             'AND CCV_Policy__c = false ' +
                             'AND Cancellation_Tag__c IN :filteredTags ';
                             
            if(profile.Name != 'System Administrator'){
                queryStr += 'AND (OwnerId = :currentUserId OR VRNA__Account_Manager__c = :currentUserId OR Customer_Service_Representative__c = :currentUserId OR VRNA__Primary_Producer__c = :currentUserId) ';
            }
            
            queryStr += RI_CancellationPipelineUtils.buildDateFilterConditions(params);
            queryStr += RI_CancellationPipelineUtils.buildAdditionalDateFilterConditions(params);
            queryStr += RI_CancellationPipelineUtils.buildLobFilterConditions(filteredLobs);
            queryStr += RI_CancellationPipelineUtils.buildPremiumFilterConditions(
                params.initialPremiumMinimumFilter,
                params.initialPremiumMaximumFilter
            );
            queryStr += RI_CancellationPipelineUtils.buildSearchConditions(params.searchTerm);
            
            // Execute the query
            return Database.countQuery(queryStr);
        }
    } 