    /**
    * @description       : Service class for cancellation pipeline query operations
    * @author            : Sankalpa KC
    * @group             : 
    * @last modified on  : 05-07-2025
    * @last modified by  : Sankalpa KC
    **/
    @SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation')
    public with sharing class RI_CancellationPipelineQueryService {
        /**
        * @description Builds and executes a query for cancellation pipeline data
        * @param params RI_CancellationPipelineExtractorDto Parameters for filtering and pagination
        * @return List<VRNA__Policy__c> List of filtered and ordered policies
        */
        public static List<VRNA__Policy__c> queryPolicies(RI_CancellationPipelineExtractorDto params) {
            // Set up the parameters
            List<String> recordTypes = RI_CancellationPipelineConstants.VALID_RECORD_TYPES;
            
            // Filter for tags, lobs, and statuses
            Set<String> filteredTags = RI_CancellationPipelineUtils.getFilteredValues(params.tagFilter, RI_CancellationPipelineConstants.VALID_TAG_TYPES);
            Set<String> filteredLobs = RI_CancellationPipelineUtils.getFilteredValues(params.lobFilter, RI_CancellationPipelineConstants.VALID_LOBS);
            Set<String> filteredStatuses = RI_CancellationPipelineUtils.getFilteredValues(params.statusFilter, RI_CancellationPipelineConstants.VALID_STATUSES);
            // Get the current user's ID
            Id userId = UserInfo.getUserId();
            // Get the limit and offset size
            Integer limitSize = params.limitSize;
            Integer offsetSize = params.offsetSize;
            // Get the search pattern
            String searchPattern = String.isNotBlank(params.searchTerm) ? '%' + String.escapeSingleQuotes(params.searchTerm) + '%' : '';
            String exactSearchPattern = String.isNotBlank(params.searchTerm) ? String.escapeSingleQuotes(params.searchTerm) : '';
            
            // Build the base query
            String queryStr = 
                'SELECT ' + RI_CancellationPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
                'FROM VRNA__Policy__c ' +
                'WHERE RecordType.DeveloperName IN :recordTypes ' +
                'AND VRNA__Status__c IN :filteredStatuses ' +
                'AND CCV_Policy__c = false ' +
                'AND Cancellation_Tag__c IN :filteredTags ' +
                'AND (OwnerId = :userId OR VRNA__Account_Manager__c = :userId) ' ;
            
            // Check if user has specified cancellation date filters
            Boolean hasUserSpecifiedCancellationDateFilter = 
                String.isNotBlank(params.cancellationDateFromFilter) || 
                String.isNotBlank(params.cancellationDateToFilter);
            
            // Add date range filters for cancellation date
            if (hasUserSpecifiedCancellationDateFilter) {
                // User has specified cancellation date filters, apply them
                if (String.isNotBlank(params.cancellationDateFromFilter)) {
                    Date cancellationDateFrom = Date.valueOf(params.cancellationDateFromFilter);
                    queryStr += ' AND VRNA__Cancellation_Date__c >= :cancellationDateFrom';
                }
                
                if (String.isNotBlank(params.cancellationDateToFilter)) {
                    Date cancellationDateTo = Date.valueOf(params.cancellationDateToFilter);
                    queryStr += ' AND VRNA__Cancellation_Date__c <= :cancellationDateTo';
                }
            } else {
                // No user-specified cancellation date filters, apply default filter for Notice Received
                Date today = Date.today();
                Date futureDate = today.addDays(30);
                queryStr += ' AND (Cancellation_Tag__c != \'Notice Received\' OR (VRNA__Cancellation_Date__c >= :today AND VRNA__Cancellation_Date__c <= :futureDate))';
            }
            
            // Add LOB filter if specified
            if (!filteredLobs.isEmpty() && filteredLobs.size() < RI_CancellationPipelineConstants.VALID_LOBS.size()) {
                queryStr += ' AND VRNA__Department__c IN :filteredLobs';
            }
            
            // Add other date range filters
            if (String.isNotBlank(params.addedDateFromFilter)) {
                Date addedDateFrom = Date.valueOf(params.addedDateFromFilter);
                queryStr += ' AND CreatedDate >= :addedDateFrom';
            }
            
            if (String.isNotBlank(params.addedDateToFilter)) {
                Date addedDateTo = Date.valueOf(params.addedDateToFilter);
                queryStr += ' AND CreatedDate <= :addedDateTo';
            }
            
            if (String.isNotBlank(params.expirationDateFromFilter)) {
                Date expirationDateFrom = Date.valueOf(params.expirationDateFromFilter);
                queryStr += ' AND VRNA__Expiration_Date__c >= :expirationDateFrom';
            }
            
            if (String.isNotBlank(params.expirationDateToFilter)) {
                Date expirationDateTo = Date.valueOf(params.expirationDateToFilter);
                queryStr += ' AND VRNA__Expiration_Date__c <= :expirationDateTo';
            }
            
            if (String.isNotBlank(params.effectiveDateFromFilter)) {
                Date effectiveDateFrom = Date.valueOf(params.effectiveDateFromFilter);
                queryStr += ' AND VRNA__Effective_Date__c >= :effectiveDateFrom';
            }
            
            if (String.isNotBlank(params.effectiveDateToFilter)) {
                Date effectiveDateTo = Date.valueOf(params.effectiveDateToFilter);
                queryStr += ' AND VRNA__Effective_Date__c <= :effectiveDateTo';
            }
            
            // Add premium range filters
            if (String.isNotBlank(params.initialPremiumMinimumFilter)) {
                Decimal premiumMin = Decimal.valueOf(params.initialPremiumMinimumFilter);
                queryStr += ' AND VRNA__Initial_Premium_Amount__c >= :premiumMin';
            }
            
            if (String.isNotBlank(params.initialPremiumMaximumFilter)) {
                Decimal premiumMax = Decimal.valueOf(params.initialPremiumMaximumFilter);
                queryStr += ' AND VRNA__Initial_Premium_Amount__c <= :premiumMax';
            }
            
            // Add search filter to query if search term is provided
            if (String.isNotBlank(params.searchTerm)) {
                queryStr += ' AND (Name LIKE :searchPattern ' +
                    'OR VRNA__Account__r.Name LIKE :searchPattern ' +
                    'OR VRNA__Account__r.VRNA__Email__c LIKE :searchPattern ' +
                    'OR VRNA__Account__r.Phone LIKE :searchPattern ' +
                    'OR Id = :exactSearchPattern ' +
                    'OR VRNA__Account__r.Id = :exactSearchPattern) ';
            }
            
            // Add ordering, limit and offset
            queryStr += ' ORDER BY VRNA__Cancellation_Date__c DESC LIMIT :limitSize OFFSET :offsetSize';
                    
            // Execute the query
            List<VRNA__Policy__c> rawPolicies = Database.query(queryStr);
            
            // Return filtered or ordered policies -- If filter is applied, return filtered policies, else filtering is not needed
            return RI_CancellationPipelineUtils.isFiltered(params.tagFilter) ? rawPolicies : RI_CancellationPipelineUtils.orderPoliciesByTag(rawPolicies);
        }
        
        /**
        * @description Counts policies matching filter criteria
        * @param params RI_CancellationPipelineExtractorDto Parameters for filtering
        * @return Integer Count of matching policies
        */
        public static Integer countPolicies(RI_CancellationPipelineExtractorDto params) {
            // Set up the parameters
            List<String> recordTypes = RI_CancellationPipelineConstants.VALID_RECORD_TYPES;
            
            // Filter for tags, lobs, and statuses
            Set<String> filteredTags = RI_CancellationPipelineUtils.getFilteredValues(params.tagFilter, RI_CancellationPipelineConstants.VALID_TAG_TYPES);
            Set<String> filteredLobs = RI_CancellationPipelineUtils.getFilteredValues(params.lobFilter, RI_CancellationPipelineConstants.VALID_LOBS);
            Set<String> filteredStatuses = RI_CancellationPipelineUtils.getFilteredValues(params.statusFilter, RI_CancellationPipelineConstants.VALID_STATUSES);
            // Get the current user's ID
            Id userId = UserInfo.getUserId();
            // Get the search pattern
            String searchPattern = String.isNotBlank(params.searchTerm) ? '%' + String.escapeSingleQuotes(params.searchTerm) + '%' : '';
            String exactSearchPattern = String.isNotBlank(params.searchTerm) ? String.escapeSingleQuotes(params.searchTerm) : '';
            
            // Build the query
            String queryStr = 
                'SELECT COUNT() ' +
                'FROM VRNA__Policy__c ' +
                'WHERE RecordType.DeveloperName IN :recordTypes ' +
                'AND VRNA__Status__c IN :filteredStatuses ' +
                'AND CCV_Policy__c = false ' +
                'AND Cancellation_Tag__c IN :filteredTags ' +
                'AND (OwnerId = :userId OR VRNA__Account_Manager__c = :userId) ' ;
            
            // Check if user has specified cancellation date filters
            Boolean hasUserSpecifiedCancellationDateFilter = 
                String.isNotBlank(params.cancellationDateFromFilter) || 
                String.isNotBlank(params.cancellationDateToFilter);
            
            // Add date range filters for cancellation date
            if (hasUserSpecifiedCancellationDateFilter) {
                // User has specified cancellation date filters, apply them
                if (String.isNotBlank(params.cancellationDateFromFilter)) {
                    Date cancellationDateFrom = Date.valueOf(params.cancellationDateFromFilter);
                    queryStr += ' AND VRNA__Cancellation_Date__c >= :cancellationDateFrom';
                }
                
                if (String.isNotBlank(params.cancellationDateToFilter)) {
                    Date cancellationDateTo = Date.valueOf(params.cancellationDateToFilter);
                    queryStr += ' AND VRNA__Cancellation_Date__c <= :cancellationDateTo';
                }
            } else {
                // No user-specified cancellation date filters, apply default filter for Notice Received
                Date today = Date.today();
                Date futureDate = today.addDays(30);
                queryStr += ' AND (Cancellation_Tag__c != \'Notice Received\' OR (VRNA__Cancellation_Date__c >= :today AND VRNA__Cancellation_Date__c <= :futureDate))';
            }
            
            // Add LOB filter if specified
            if (!filteredLobs.isEmpty() && filteredLobs.size() < RI_CancellationPipelineConstants.VALID_LOBS.size()) {
                queryStr += ' AND VRNA__Department__c IN :filteredLobs';
            }
            
            // Add other date range filters
            if (String.isNotBlank(params.addedDateFromFilter)) {
                Date addedDateFrom = Date.valueOf(params.addedDateFromFilter);
                queryStr += ' AND CreatedDate >= :addedDateFrom';
            }
            
            if (String.isNotBlank(params.addedDateToFilter)) {
                Date addedDateTo = Date.valueOf(params.addedDateToFilter);
                queryStr += ' AND CreatedDate <= :addedDateTo';
            }
            
            if (String.isNotBlank(params.expirationDateFromFilter)) {
                Date expirationDateFrom = Date.valueOf(params.expirationDateFromFilter);
                queryStr += ' AND VRNA__Expiration_Date__c >= :expirationDateFrom';
            }
            
            if (String.isNotBlank(params.expirationDateToFilter)) {
                Date expirationDateTo = Date.valueOf(params.expirationDateToFilter);
                queryStr += ' AND VRNA__Expiration_Date__c <= :expirationDateTo';
            }
            
            if (String.isNotBlank(params.effectiveDateFromFilter)) {
                Date effectiveDateFrom = Date.valueOf(params.effectiveDateFromFilter);
                queryStr += ' AND VRNA__Effective_Date__c >= :effectiveDateFrom';
            }
            
            if (String.isNotBlank(params.effectiveDateToFilter)) {
                Date effectiveDateTo = Date.valueOf(params.effectiveDateToFilter);
                queryStr += ' AND VRNA__Effective_Date__c <= :effectiveDateTo';
            }
            
            // Add premium range filters
            if (String.isNotBlank(params.initialPremiumMinimumFilter)) {
                Decimal premiumMin = Decimal.valueOf(params.initialPremiumMinimumFilter);
                queryStr += ' AND VRNA__Initial_Premium_Amount__c >= :premiumMin';
            }
            
            if (String.isNotBlank(params.initialPremiumMaximumFilter)) {
                Decimal premiumMax = Decimal.valueOf(params.initialPremiumMaximumFilter);
                queryStr += ' AND VRNA__Initial_Premium_Amount__c <= :premiumMax';
            }
            
            // Add search filter to query if search term is provided
            if (String.isNotBlank(params.searchTerm)) {
                queryStr += ' AND (Name LIKE :searchPattern ' +
                    'OR VRNA__Account__r.Name LIKE :searchPattern ' +
                    'OR VRNA__Account__r.VRNA__Email__c LIKE :searchPattern ' +
                    'OR VRNA__Account__r.Phone LIKE :searchPattern ' +
                    'OR Id = :exactSearchPattern ' +
                    'OR VRNA__Account__r.Id = :exactSearchPattern) ';
            }
            
            // Execute the query
            return Database.countQuery(queryStr);
        }
    } 