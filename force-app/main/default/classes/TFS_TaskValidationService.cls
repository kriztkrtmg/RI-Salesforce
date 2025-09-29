/**
 * @description       : Service class for Task validation operations.
 * @author            : Kishan
 * @group             : Task Trigger Services
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/

public with sharing class TFS_TaskValidationService {
    /**
     * @description Validates compliance action items for multiple tasks
     * @param taskRecords List of Task records to validate
     */
    public static void validateComplianceActionItems(List<SObject> taskRecords) {
        for (SObject taskRecord : taskRecords) {
            validateSingleTaskCompliance((Task) taskRecord);
        }
    }

    /**
     * @description Validates compliance action items for a single task
     * @param taskRecord Task record to validate
     */
    private static void validateSingleTaskCompliance(Task taskRecord) {
        Boolean hasApplicable = String.isNotBlank(taskRecord.Applicable_Items_List__c);
        Boolean hasInapplicable = String.isNotBlank(taskRecord.Inapplicable_Items_List__c);

        if (!hasApplicable || !hasInapplicable) {
            return;
        }

        Set<String> applicableItems = new Set<String>(taskRecord.Applicable_Items_List__c.split(';'));
        Set<String> inapplicableItems = new Set<String>(taskRecord.Inapplicable_Items_List__c.split(';'));

        applicableItems.retainAll(inapplicableItems);

        if (!applicableItems.isEmpty()) {
            taskRecord.addError(
                'The same compliance action item cannot be selected as both applicable and inapplicable. Overlap: ' +
                String.join(new List<String>(applicableItems), ', ')
            );
        }
    }
}
