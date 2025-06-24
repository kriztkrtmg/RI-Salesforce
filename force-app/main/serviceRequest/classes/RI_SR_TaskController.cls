public without sharing class RI_SR_TaskController {
    @AuraEnabled
    public static String getRemovedVehicleIds(Id taskId) {
        try {
            if (taskId == null) {
                throw new AuraHandledException('Task Id cannot be null.');
            }
            Task taskRecord = [SELECT Removed_Vehicle_Ids__c FROM Task WHERE Id = :taskId LIMIT 1];
            return taskRecord.Removed_Vehicle_Ids__c;
        } catch (Exception ex) {
            throw new AuraHandledException(
                'An unexpected error occurred while fetching removed vehicle IDs: ' + ex.getMessage()
            );
        }
    }

    @AuraEnabled
    public static String getRemovedDriverIds(Id taskId) {
        try {
            if (taskId == null) {
                throw new AuraHandledException('Task Id cannot be null.');
            }
            Task taskRecord = [SELECT Removed_Driver_Ids__c FROM Task WHERE Id = :taskId LIMIT 1];
            return taskRecord.Removed_Driver_Ids__c;
        } catch (Exception ex) {
            throw new AuraHandledException(
                'An unexpected error occurred while fetching removed driver IDs: ' + ex.getMessage()
            );
        }
    }
}
