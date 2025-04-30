/**
 * @description       : 
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-07-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_PolicyPipelineExtractor {
    private static final List<String> VALID_STATUSES = new List<String>{
        'Pre-Qualification', 'Quoting', 'Submission to Carrier(s)', 'Proposal', 'Pending','Not Written (Not Sold)'
    };
    private static final List<String> VALID_RECORD_TYPES = new List<String>{'Prospective_PL', 'Prospective_P_C'};
    private static final List<String> VALID_TAG_TYPES = new List<String>{'Fresh','Cross-sell', 'Follow-up', 'Win-back', 'Late'};

    /**
     * @description Inner class to handle tag filtering logic
     */
    public class TagFilter {
        private final Set<String> tags;
        private final Boolean isFiltered;

        /**
         * @description Constructor that initializes tag filter based on input
         * @param tagFilter String containing the tag to filter by, if blank all valid tags are included
         */
        public TagFilter(String tagFilter) {
            this.isFiltered = String.isNotBlank(tagFilter);
            this.tags = this.isFiltered ? new Set<String>{tagFilter} : new Set<String>(VALID_TAG_TYPES);
        }

        public Set<String> getTags() {
            return this.tags;
        }

        public Boolean isFiltered() {
            return this.isFiltered;
        }
    }

    /**
     * @description Retrieves paginated policy pipeline data with optional tag filtering
     * @param limitSize Integer Number of records to return
     * @param offsetSize Integer Number of records to skip
     * @param tagFilter String Optional tag to filter records by
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getPolicyPipelineData(Integer limitSize, Integer offsetSize, String tagFilter) {
        TagFilter filter = new TagFilter(tagFilter);
        
        List<VRNA__Policy__c> rawPolicies = [  
            SELECT 
                Id, CreatedDate, Name, VRNA__Status__c, VRNA__Effective_Date__c,
                VRNA__Initial_Premium_Amount__c, VRNA__Account__r.Id, VRNA__Account__r.Name,
                VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, Tag__c
            FROM VRNA__Policy__c
            WHERE RecordType.DeveloperName IN :VALID_RECORD_TYPES
                AND VRNA__Status__c IN :VALID_STATUSES
                AND CCV_Policy__c = false
                AND Tag__c IN :filter.getTags()
                AND OwnerId = :UserInfo.getUserId()
            ORDER BY CreatedDate DESC
            LIMIT :limitSize
            OFFSET :offsetSize
        ];

        return filter.isFiltered() ? rawPolicies : orderPoliciesByTag(rawPolicies);
    }

    /**
     * @description Gets total count of policies matching filter criteria
     * @param tagFilter String Optional tag to filter records by
     * @return Integer Total count of matching policies
     */
    @AuraEnabled
    public static Integer getPolicyPipelineCount(String tagFilter) {
        TagFilter filter = new TagFilter(tagFilter);
        
        return [
            SELECT COUNT()
            FROM VRNA__Policy__c
            WHERE RecordType.DeveloperName IN :VALID_RECORD_TYPES
                AND VRNA__Status__c IN :VALID_STATUSES
                AND CCV_Policy__c = false
                AND Tag__c IN :filter.getTags()
                AND OwnerId = :UserInfo.getUserId()
        ];
    }

    /**
     * @description Orders policies by tag according to VALID_TAG_TYPES order
     * @param policies List<VRNA__Policy__c> Unordered list of policies
     * @return List<VRNA__Policy__c> Policies ordered based on the VALID_TAG_TYPES list order
     */
    public static List<VRNA__Policy__c> orderPoliciesByTag(List<VRNA__Policy__c> policies) {
        Map<String, List<VRNA__Policy__c>> grouped = new Map<String, List<VRNA__Policy__c>>();
        
        // Initialize buckets for tags in desired order
        for (String tag : VALID_TAG_TYPES) {
            grouped.put(tag, new List<VRNA__Policy__c>());
        }

        // Group policies by their tag into the pre-initialized buckets
        for (VRNA__Policy__c policy : policies) {
            if (grouped.containsKey(policy.Tag__c)) {
                grouped.get(policy.Tag__c).add(policy);
            }
        }

        // Flatten grouped lists back into a single list, maintaining order defined by VALID_TAG_TYPES
        List<VRNA__Policy__c> ordered = new List<VRNA__Policy__c>();
        for (String tag : VALID_TAG_TYPES) {
            ordered.addAll(grouped.get(tag));
        }

        return ordered;
    }
}
