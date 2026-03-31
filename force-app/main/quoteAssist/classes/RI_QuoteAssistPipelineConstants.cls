/**
 * @description       : Constants class for Quote Assist Pipeline
 * @author            : Claude
 * @group             : Quote Assist Pipeline
 * @last modified on  : 03-21-2026
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings('PMD.FieldNamingConventions')
public with sharing class RI_QuoteAssistPipelineConstants {
    /**
     * @description Set of valid support types for quote assist pipeline
     */
    public static final Set<String> VALID_SUPPORT_TYPES = new Set<String>{ 'Quote Assist', 'Referral Handoff' };

    /**
     * @description Set of valid claim statuses for quote assist pipeline
     */
    public static final Set<String> VALID_CLAIM_STATUSES = new Set<String>{ 'Claimed', 'Unclaimed' };

    /**
     * @description Set of valid policy statuses for quote assist pipeline
     */
    public static final Set<String> VALID_POLICY_STATUSES = new Set<String>{
        'Pre-Qualification',
        'Quoting',
        'Submission to Carrier(s)',
        'Proposal',
        'Pending',
        'New',
        'Not Written (Not Sold)'
    };

    /**
     * @description Set of valid departments for quote assist pipeline
     */
    public static final Set<String> VALID_DEPARTMENTS = new Set<String>{ 'Personal', 'Commercial', 'Trucking' };

    /**
     * @description Developer name for the Quote Assist Queue
     */
    public static final String QUOTE_ASSIST_QUEUE_DEV_NAME = 'Quote_Assist_Queue';

    /**
     * @description Error message constants for access validation
     */
    public static final String ERROR_POLICY_ACCESS = 'User does not have access to Policy records.';
    public static final String ERROR_GROUP_ACCESS = 'User does not have access to Group records.';
    public static final String ERROR_QUOTE_ASSIST_ACCESS = 'User does not have access to Quote Assist records.';
    public static final String ERROR_ACCOUNT_ACCESS = 'User does not have access to Account records.';
    public static final String ERROR_NOTE_CREATE = 'User does not have permission to create Note records.';
    public static final String ERROR_QA_CREATE = 'User does not have permission to create Quote Assist records.';
    public static final String ERROR_POLICY_UPDATE = 'User does not have permission to update Policy records.';
    public static final String ERROR_QUEUE_NOT_FOUND = 'Quote Assist Queue not found.';

    // Cached queue ID to avoid repeated queries
    private static Id cachedQueueId;

    /**
     * @description Query fields for Quote Assist records with policy relationship fields
     */
    public static final String QUERY_FIELDS =
        'Id, Name, Quote_Assist_Type__c, ' +
        'Quote_Assist_Requested_By__c, Quote_Assist_Requested_By__r.Name, ' +
        'Carriers_Requested__c, ' +
        'Turnaround_Date__c, CreatedDate, ' +
        'OwnerId, Owner.Name, ' +
        'Policy__c, Policy__r.Name, Policy__r.VRNA__Status__c, Policy__r.VRNA__Policy_Type__c, ' +
        'Policy__r.VRNA__Account__c, Policy__r.VRNA__Account__r.Name, ' +
        'Policy__r.VRNA__Department__c, Policy__r.VRNA__Policy_Issuing_State_picklist__c, ' +
        'Policy__r.VRNA__Target_Premium__c';

    /**
     * @description Gets the Quote Assist Queue ID (cached for performance)
     * @return The Queue Group ID
     */
    public static Id getQuoteAssistQueueId() {
        if (cachedQueueId != null) {
            return cachedQueueId;
        }

        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = :QUOTE_ASSIST_QUEUE_DEV_NAME AND Type = 'Queue'
            LIMIT 1
        ];

        if (!queues.isEmpty()) {
            cachedQueueId = queues[0].Id;
        }

        return cachedQueueId;
    }
}
