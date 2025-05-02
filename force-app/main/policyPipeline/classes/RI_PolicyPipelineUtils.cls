/**
 * @description       : Utility class for Policy Pipeline operations
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-02-2025
 * @last modified by  : Sankalpa KC
**/
public class RI_PolicyPipelineUtils {
    /**
     * @description Get tags to filter by based on input tag filter
     * @param tagFilter String tag filter value, if blank returns all valid tags
     * @return Set<String> Set of tags to filter by
     */
    public static Set<String> getFilteredTags(String tagFilter) {
        return String.isNotBlank(tagFilter) 
            ? new Set<String>{tagFilter} 
            : new Set<String>(RI_PolicyPipelineConstants.VALID_TAG_TYPES);
    }
    
    /**
     * @description Check if a specific tag filter is being applied
     * @param tagFilter String tag filter value
     * @return Boolean True if specific filter applied, false otherwise
     */
    public static Boolean isTagFiltered(String tagFilter) {
        return String.isNotBlank(tagFilter);
    }
    
    /**
     * @description Orders policies by tag according to valid tag types order
     * @param policies List<VRNA__Policy__c> Unordered list of policies
     * @return List<VRNA__Policy__c> Policies ordered based on the tag types priority
     */
    public static List<VRNA__Policy__c> orderPoliciesByTag(List<VRNA__Policy__c> policies) {
        Map<String, List<VRNA__Policy__c>> grouped = new Map<String, List<VRNA__Policy__c>>();
        List<String> validTagTypes = RI_PolicyPipelineConstants.VALID_TAG_TYPES;
        
        // Initialize buckets for tags in desired order
        for (String tag : validTagTypes) {
            grouped.put(tag, new List<VRNA__Policy__c>());
        }

        // Group policies by their tag into the pre-initialized buckets
        for (VRNA__Policy__c policy : policies) {
            if (grouped.containsKey(policy.Tag__c)) {
                grouped.get(policy.Tag__c).add(policy);
            }
        }

        // Flatten grouped lists back into a single list, maintaining order defined by valid tag types
        List<VRNA__Policy__c> ordered = new List<VRNA__Policy__c>();
        for (String tag : validTagTypes) {
            ordered.addAll(grouped.get(tag));
        }

        return ordered;
    }
} 