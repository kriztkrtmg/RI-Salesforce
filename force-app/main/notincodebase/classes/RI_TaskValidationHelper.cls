/**
 * @description Helper class for Task validation operations
 * @author      : Assistant
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskValidationHelper {
    
    /**
     * @description Validates compliance action items for a list of tasks
     * @param taskRecords List of tasks to validate
     */
    public static void validateComplianceActionItems(List<Task> taskRecords) {
        for (Task taskRecord : taskRecords) {
            validateComplianceActionItem(taskRecord);
        }
    }
    
    /**
     * @description Validates compliance action items for a single task
     * @param taskRecord Task to validate
     */
    private static void validateComplianceActionItem(Task taskRecord) {
        if (!hasComplianceActionItems(taskRecord)) {
            return;
        }
        
        Set<String> applicableItems = new Set<String>(taskRecord.Applicable_Items_List__c.split(';'));
        Set<String> inapplicableItems = new Set<String>(taskRecord.Inapplicable_Items_List__c.split(';'));
        
        // Check for overlap
        applicableItems.retainAll(inapplicableItems);
        
        if (!applicableItems.isEmpty()) {
            String errorMessage = buildComplianceErrorMessage(applicableItems);
            taskRecord.addError(errorMessage);
        }
    }
    
    /**
     * @description Checks if a task has compliance action items to validate
     * @param taskRecord Task to check
     * @return True if the task has compliance action items
     */
    private static Boolean hasComplianceActionItems(Task taskRecord) {
        return String.isNotBlank(taskRecord.Applicable_Items_List__c) &&
               String.isNotBlank(taskRecord.Inapplicable_Items_List__c);
    }
    
    /**
     * @description Builds the error message for compliance action item overlap
     * @param overlappingItems Set of overlapping items
     * @return Formatted error message
     */
    private static String buildComplianceErrorMessage(Set<String> overlappingItems) {
        return 'The same compliance action item cannot be selected as both applicable and inapplicable. Overlap: ' +
               String.join(new List<String>(overlappingItems), ', ');
    }
}