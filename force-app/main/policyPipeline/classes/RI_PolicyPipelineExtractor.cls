public with sharing class RI_PolicyPipelineExtractor {
    private static final List<String> VALID_STATUSES = new List<String>{
        'Pre-Qualification', 'Quoting', 'Submission to Carrier', 'Proposal', 'Pending','Not Written (Not Sold)'
    };
    private static final List<String> VALID_RECORD_TYPES = new List<String>{'Prospective_PL', 'Prospective_P_C'};
    private static final List<String> VALID_TAG_TYPES = new List<String>{'Fresh','Cross-sell', 'Follow-up', 'Late', 'Win-back'};

    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPolicyPipelineData(Integer limitSize, Integer offsetSize) {
        List<VRNA__Policy__c> rawPolicies = [
            SELECT
                Id,
                CreatedDate,
                Name,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Account__r.Id,
                VRNA__Account__r.Name,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Account__r.Phone,
                Tag__c
            FROM VRNA__Policy__c
            WHERE RecordType.DeveloperName IN :VALID_RECORD_TYPES
                AND Tag__c IN :VALID_TAG_TYPES
                AND VRNA__Status__c IN :VALID_STATUSES
                AND CCV_Policy__c = false
            ORDER BY CreatedDate DESC
            LIMIT :limitSize
            OFFSET :offsetSize
        ];

        return groupAndFlattenByTag(rawPolicies);
    }

    @AuraEnabled(cacheable=true)
    public static Integer getPolicyPipelineCount() {
        return [
            SELECT COUNT()
            FROM VRNA__Policy__c
            WHERE RecordType.DeveloperName IN :VALID_RECORD_TYPES
                AND Tag__c IN :VALID_TAG_TYPES
                AND VRNA__Status__c IN :VALID_STATUSES
                AND CCV_Policy__c = false
        ];
    }

    // Flattened group-by implementation
    private static List<VRNA__Policy__c> groupAndFlattenByTag(List<VRNA__Policy__c> policies) {
        Map<String, List<VRNA__Policy__c>> grouped = new Map<String, List<VRNA__Policy__c>>();
        
        // Initialize buckets for tags in desired order
        for (String tag : VALID_TAG_TYPES) {
            grouped.put(tag, new List<VRNA__Policy__c>());
        }

        for (VRNA__Policy__c policy : policies) {
            if (grouped.containsKey(policy.Tag__c)) {
                grouped.get(policy.Tag__c).add(policy);
            }
        }

        // Flatten grouped lists back into a single list (ordered by tag)
        List<VRNA__Policy__c> ordered = new List<VRNA__Policy__c>();
        for (String tag : VALID_TAG_TYPES) {
            ordered.addAll(grouped.get(tag));
        }

        return ordered;
    }
}
