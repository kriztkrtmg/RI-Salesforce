/**
 * @description       : Service class for Renewal Pipeline query operations
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-07-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation, PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.ExcessivePublicCount')
public with sharing class RI_RenewalPipelineQueryService {
    /**
     * @description Builds and executes a query for renewal pipeline data
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering and pagination
     * @return List<VRNA__Policy__c> List of filtered and ordered renewal policies
     */
    public static List<VRNA__Policy__c> queryRenewals(RI_RenewalPipelineExtractorDto params) {
        // Set up the parameters
        List<String> recordTypes = RI_RenewalPipelineConstants.VALID_RECORD_TYPES;
        
        // Calculate date ranges for inclusion criteria
        Date today = Date.today();
        Date sixtyDaysFromNow = today.addDays(60);
        Date thirtyDaysAgo = today.addDays(-30);

        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_RenewalPipelineUtils.getFilteredValues(params.tagFilter, RI_RenewalPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_RenewalPipelineUtils.getFilteredValues(params.lobFilter, RI_RenewalPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_RenewalPipelineUtils.getFilteredValues(params.statusFilter, RI_RenewalPipelineConstants.VALID_STATUSES);

        // Get the current user's ID
        Id userId = UserInfo.getUserId();

        // Set up the limit and offset
        Integer limitSize = params.limitSize;
        Integer offsetSize = params.offsetSize;

        String searchPattern = String.isNotBlank(params.searchTerm) ? '%' + String.escapeSingleQuotes(params.searchTerm) + '%' : '';
        String exactSearchPattern = String.isNotBlank(params.searchTerm) ? String.escapeSingleQuotes(params.searchTerm) : '';

        // Base query with common conditions
        String queryStr = 
            'SELECT ' + RI_RenewalPipelineConstants.POLICY_QUERY_FIELDS + ' ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND CCV_Policy__c = false ' +
            'AND (VRNA__Superseded_By__r.VRNA__Status__c != \'Renewal\' OR VRNA__Superseded_By__r.VRNA__Status__c = null) ' +
            'AND (OwnerId = :userId OR VRNA__Account_Manager__c = :userId) ' +
            'AND ( ' + // Start of inclusion criteria
                // Written record type AND status New AND expiration within 60 days
                '(VRNA__Status__c = \'New\' AND VRNA__Expiration_Date__c >= :today AND VRNA__Expiration_Date__c <= :sixtyDaysFromNow) ' +
                'OR ' +
                // Written record type AND status Expired AND expired in last 30 days
                '(VRNA__Status__c = \'Expired\' AND VRNA__Expiration_Date__c >= :thirtyDaysAgo AND VRNA__Expiration_Date__c <= :today) ' +
                'OR ' +
                // Written record type AND status Non-Renewed
                '(VRNA__Status__c = \'Non-Renewed\') ' +
            ') ';

        // Add tag filter if specified
        if (RI_RenewalPipelineUtils.isFiltered(params.tagFilter)) {
            queryStr += ' AND Renewal_Tag__c IN :filteredTags';
        }

        // Add status filter if specified (overriding the inclusion criteria)
        if (RI_RenewalPipelineUtils.isFiltered(params.statusFilter)) {
            queryStr += ' AND VRNA__Status__c IN :filteredStatuses';
        }

        // Add LOB filter if specified
        if (!filteredLobs.isEmpty() && filteredLobs.size() < RI_RenewalPipelineConstants.VALID_LOBS.size()) {
            queryStr += ' AND VRNA__Department__c IN :filteredLobs';
        }

        // Add date range filters (additional to the inclusion criteria)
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
    
        queryStr += ' ORDER BY VRNA__Expiration_Date__c ASC LIMIT :limitSize OFFSET :offsetSize';
    
        return Database.query(queryStr);
    }

    /**
     * @description Counts renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto Parameters for filtering
     * @return Integer Count of matching renewal policies
     */
    public static Integer countRenewals(RI_RenewalPipelineExtractorDto params) {
        // Set up the parameters
        List<String> recordTypes = RI_RenewalPipelineConstants.VALID_RECORD_TYPES;
        
        // Calculate date ranges for inclusion criteria
        Date today = Date.today();
        Date sixtyDaysFromNow = today.addDays(60);
        Date thirtyDaysAgo = today.addDays(-30);

        // Filter for tags, lobs, and statuses
        Set<String> filteredTags = RI_RenewalPipelineUtils.getFilteredValues(params.tagFilter, RI_RenewalPipelineConstants.VALID_TAG_TYPES);
        Set<String> filteredLobs = RI_RenewalPipelineUtils.getFilteredValues(params.lobFilter, RI_RenewalPipelineConstants.VALID_LOBS);
        Set<String> filteredStatuses = RI_RenewalPipelineUtils.getFilteredValues(params.statusFilter, RI_RenewalPipelineConstants.VALID_STATUSES);

        // Get the current user's ID
        Id userId = UserInfo.getUserId();

        String searchPattern = String.isNotBlank(params.searchTerm) ? '%' + String.escapeSingleQuotes(params.searchTerm) + '%' : '';
        String exactSearchPattern = String.isNotBlank(params.searchTerm) ? String.escapeSingleQuotes(params.searchTerm) : '';

        // Base query with common conditions
        String queryStr = 
            'SELECT COUNT() ' +
            'FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN :recordTypes ' +
            'AND CCV_Policy__c = false ' +
            'AND (VRNA__Superseded_By__r.VRNA__Status__c != \'Renewal\' OR VRNA__Superseded_By__r.VRNA__Status__c = null) ' +
            'AND (OwnerId = :userId OR VRNA__Account_Manager__c = :userId) ' +
            'AND ( ' + // Start of inclusion criteria
                //  Written record type AND status New AND expiration within 60 days
                '(VRNA__Status__c = \'New\' AND VRNA__Expiration_Date__c >= :today AND VRNA__Expiration_Date__c <= :sixtyDaysFromNow) ' +
                'OR ' +
                //  Written record type AND status Expired AND expired in last 30 days
                '(VRNA__Status__c = \'Expired\' AND VRNA__Expiration_Date__c >= :thirtyDaysAgo AND VRNA__Expiration_Date__c <= :today) ' +
                'OR ' +
                //  Written record type AND status Non-Renewed
                '(VRNA__Status__c = \'Non-Renewed\') ' +
            ') ';

        // Add tag filter if specified
        if (RI_RenewalPipelineUtils.isFiltered(params.tagFilter)) {
            queryStr += ' AND Renewal_Tag__c IN :filteredTags';
        }

        // Add status filter if specified (overriding the inclusion criteria)
        if (RI_RenewalPipelineUtils.isFiltered(params.statusFilter)) {
            queryStr += ' AND VRNA__Status__c IN :filteredStatuses';
        }

        // Add LOB filter if specified
        if (!filteredLobs.isEmpty() && filteredLobs.size() < RI_RenewalPipelineConstants.VALID_LOBS.size()) {
            queryStr += ' AND VRNA__Department__c IN :filteredLobs';
        }

        // Add date range filters (additional to the inclusion criteria)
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
        
        return Database.countQuery(queryStr);
    }
}