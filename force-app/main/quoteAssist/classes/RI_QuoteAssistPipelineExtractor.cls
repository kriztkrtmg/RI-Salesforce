/**
 * @description Main entry point for Quote Assist Pipeline data extraction
 * @author      Ranjan Koirala
 * @group       Quote Assist Pipeline
 */
public with sharing class RI_QuoteAssistPipelineExtractor {
    /**
     * @description Retrieves paginated quote assist pipeline data with optional filtering and search
     * @param params DTO containing all filtering and pagination parameters
     * @return List of filtered and ordered quote assist records
     */
    @AuraEnabled
    public static List<Quote_Assist__c> getQuoteAssistPipelineData(RI_QuoteAssistPipelineExtractorDto params) {
        try {
            return RI_QuoteAssistPipelineQueryService.queryQuoteAssists(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading quote assists: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of quote assist records matching filter criteria
     * @param params DTO containing all filtering parameters
     * @return Total count of matching quote assist records
     */
    @AuraEnabled
    public static Integer getQuoteAssistPipelineCount(RI_QuoteAssistPipelineExtractorDto params) {
        try {
            return RI_QuoteAssistPipelineQueryService.countQuoteAssists(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting quote assists: ' + e.getMessage());
        }
    }

    /**
     * @description Gets quote assist pipeline counter data for the counter bar
     * @param params DTO containing filtering parameters (optional)
     * @return Counter data including counts and summary totals
     */
    @AuraEnabled
    public static Map<String, Object> getQuoteAssistPipelineCounterData(RI_QuoteAssistPipelineExtractorDto params) {
        try {
            return RI_QuoteAssistPipelineQueryService.getCounterData(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading counter data: ' + e.getMessage());
        }
    }

    /**
     * @description Checks if the current user is a System Administrator
     * @return True if the current user has the System Administrator profile
     */
    @AuraEnabled(cacheable=true)
    public static Boolean getIsAdmin() {
        return RI_Utils.getUserProfileName() == 'System Administrator';
    }

    /**
     * @description Claims a quote assist record from the queue, assigning it to the current user
     * @param quoteAssistId The ID of the Quote_Assist__c record to claim
     */
    @AuraEnabled
    public static void claimQuoteAssist(String quoteAssistId) {
        try {
            Quote_Assist__c record = getClaimableRecord(quoteAssistId);
            Account subProducer = getSubProducerAccount(UserInfo.getUserId());
            new ClaimHelper().claimRecord(record, UserInfo.getUserId(), subProducer);
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming quote assist: ' + e.getMessage());
        }
    }

    // =========================================================================
    // Claim validation helpers
    // =========================================================================

    /**
     * @description Validates and retrieves the Quote Assist record, ensuring it is still claimable
     * @param quoteAssistId The ID of the Quote_Assist__c record
     * @return The validated Quote_Assist__c record
     */
    private static Quote_Assist__c getClaimableRecord(String quoteAssistId) {
        if (String.isBlank(quoteAssistId)) {
            throw new AuraHandledException('Quote Assist ID is required.');
        }

        Id queueId = RI_QuoteAssistPipelineConstants.getQuoteAssistQueueId();

        if (queueId == null) {
            throw new AuraHandledException('Quote Assist Queue not found.');
        }

        List<Quote_Assist__c> records;
        try {
            records = [
                SELECT Id, OwnerId, Policy__c, Quote_Assist_Type__c
                FROM Quote_Assist__c
                WHERE Id = :quoteAssistId
                WITH SYSTEM_MODE
                LIMIT 1
                FOR UPDATE
            ];
        } catch (QueryException e) {
            throw new AuraHandledException(
                'This request is currently being processed by another user. You cannot claim the request which is already being processed.'
            );
        }

        if (records.isEmpty()) {
            throw new AuraHandledException('Quote Assist record not found.');
        }

        Quote_Assist__c record = records[0];

        if (record.OwnerId != queueId) {
            throw new AuraHandledException('This request has already been claimed by another user.');
        }

        return record;
    }

    /**
     * @description Finds the Employee Account linked to the claiming user and validates
     *              that the vendor type is Sub-Producer
     * @param userId The User ID of the claiming user
     * @return The validated sub-producer Employee account
     */
    private static Account getSubProducerAccount(Id userId) {
        if (userId == null) {
            throw new AuraHandledException('Unable to claim this request. Could not determine the current user.');
        }

        List<Account> employeeAccounts = [
            SELECT Id, Name, VRNA__Vendor_Type__c
            FROM Account
            WHERE Type = 'Employee' AND VRNA__Producers_User_Record__c = :userId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        if (employeeAccounts.isEmpty()) {
            throw new AuraHandledException(
                'Unable to claim this request. No Employee account is linked to your user record. Please contact your administrator.'
            );
        }

        Account employeeAccount = employeeAccounts[0];

        if (employeeAccount.VRNA__Vendor_Type__c != 'Sub-Producer') {
            throw new AuraHandledException(
                'Unable to claim this request. Your account is not set up as a Sub-Producer. Please contact your administrator.'
            );
        }

        return employeeAccount;
    }

    // =========================================================================
    // DML helper (without sharing for private Quote_Assist__c object)
    // =========================================================================

    private without sharing class ClaimHelper {
        /**
         * @description Performs the necessary updates and note creation to claim a quote assist record
         * @param record The Quote_Assist__c record being claimed
         * @param userId The ID of the user claiming the record
         * @param subProducer The Account of the sub-producer claiming the record
         */
        public void claimRecord(Quote_Assist__c record, Id userId, Account subProducer) {
            if (record.Policy__c == null) {
                throw new AuraHandledException('This request cannot be claimed because it is not linked to a policy.');
            }

            updatePolicySubProducer(record.Policy__c, subProducer.Id);
            assignOwner(record, userId);
            createClaimNote(record.Policy__c, subProducer, record.Quote_Assist_Type__c);
        }

        private void updatePolicySubProducer(Id policyId, Id subProducerId) {
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                throw new AuraHandledException(
                    'You do not have permission to update the policy. Please contact your administrator.'
                );
            }
            update new VRNA__Policy__c(Id = policyId, VRNA__Sub_Producer__c = subProducerId);
        }

        private void assignOwner(Quote_Assist__c record, Id userId) {
            if (!Schema.sObjectType.Quote_Assist__c.isUpdateable()) {
                throw new AuraHandledException('Insufficient permissions to update quote assist record.');
            }
            record.OwnerId = userId;
            update record;
        }

        private void createClaimNote(Id policyId, Account subProducer, String requestType) {
            if (!Schema.sObjectType.RI_Notes__c.isCreateable()) {
                throw new AuraHandledException('Insufficient permissions to create claim note.');
            }

            String typeLabel = String.isNotBlank(requestType) ? requestType : 'Quote Assist';

            insert new RI_Notes__c(
                Name = typeLabel + ' Request - Claimed',
                Content__c = typeLabel +
                    ' request claimed by ' +
                    (subProducer != null ? subProducer.Name : UserInfo.getName()),
                Priority__c = 'High',
                Policy__c = policyId
            );
        }
    }
}
