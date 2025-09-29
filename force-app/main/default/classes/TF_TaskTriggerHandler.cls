/**
 * @description       : Concrete Implementation for Task Trigger Handler.
 *                      Handles trigger events and business logic specific to the Task object.
 * @author            : Kishan
 * @group             : Trigger Framework
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/

public class TF_TaskTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Handles before-insert logic for Task records
     * @param newTasks List of newly inserted Task records
     */
    public override void beforeInsert(List<SObject> newTasks) {
        TFS_TaskValidationService.validateComplianceActionItems(newTasks);
        TFS_TaskSLAService.updateAssigneeChangeDateOnInsert(newTasks);
        TFS_TaskSLAService.updateSLA1ForTask(newTasks, null);
        TFS_TaskPolicyService.updateCancellationTaskStatus(newTasks, null);
    }

    /**
     * @description Handles before-update logic for Task records
     * @param newTasks List of newly updated Task records
     * @param oldTasksMap Map of old Task records by ID
     */
    public override void beforeUpdate(List<SObject> newTasks, Map<Id, SObject> oldTasksMap) {
        TFS_TaskSLAService.updateSLA1ForTask(newTasks, oldTasksMap);
        TFS_TaskValidationService.validateComplianceActionItems(newTasks);
        TFS_TaskSLAService.updateAssigneeChangeDateOnUpdate(newTasks, oldTasksMap);
        TFS_TaskPolicyService.updateFollowUpTaskDueDate(newTasks, oldTasksMap);
    }

    /**
     * @description Handles after-insert logic for Task records
     * @param newTasks List of newly inserted Task records
     */
    public override void afterInsert(List<SObject> newTasks) {
        TFS_TaskPartnerService.updatePartnerOnTaskInsert(newTasks);
        TFS_TaskPolicyService.updateFollowUpTaskDueDate(newTasks, null);
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(newTasks);
    }

    /**
     * @description Handles after-update logic for Task records
     * @param newTasks List of newly updated Task records
     * @param oldTasksMap Map of old Task records by ID
     */
    public override void afterUpdate(List<SObject> newTasks, Map<Id, SObject> oldTasksMap) {
        TFS_TaskPartnerService.updatePartnerOnTaskUpdate(newTasks);
        TFS_TaskPolicyService.updateCancellationTaskStatus(newTasks, oldTasksMap);
    }
}
