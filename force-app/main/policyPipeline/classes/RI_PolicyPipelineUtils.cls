/**
 * @description       : Utility class for Policy Pipeline operations
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-05-2025
 * @last modified by  : Sankalpa KC
**/
public class RI_PolicyPipelineUtils {
     /**
     * @description Filter values from an input array against a list of valid values
     * @param inputValues String[] Array of input values to filter
     * @param validValues List<String> List of valid values
     * @return Set<String> Set of filtered values or all valid values if no filter applied
     */
    public static Set<String> getFilteredValues(String[] inputValues, List<String> validValues) {
        if (inputValues != null && !inputValues.isEmpty()) {
            // Create a set of valid values for quick lookup
            Set<String> validValuesSet = new Set<String>(validValues);
            
            // Create a set to store filtered values
            Set<String> filteredValues = new Set<String>();
            
            // Only keep values that are in the valid values set
            for (String value : inputValues) {
                if (validValuesSet.contains(value)) {
                    filteredValues.add(value);
                }
            }
            
            // If we filtered out all values, return all valid values
            return !filteredValues.isEmpty() ? filteredValues : new Set<String>(validValues);
        }
        
        // If no filter provided, return all valid values
        return new Set<String>(validValues);
    }
    /**
     * @description Check if a filter is being applied (has any values)
     * @param filterValues String[] array of filter values
     * @return Boolean True if filter has values, false otherwise
     */
    public static Boolean isFiltered(String[] filterValues) {
        return (filterValues != null && !filterValues.isEmpty());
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