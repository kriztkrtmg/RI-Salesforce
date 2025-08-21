/**
 * @description Helper class containing wrapper classes for Communication Automation
 * @author AI Assistant
 */
public with sharing class RI_CommAutomationWrapperHelper {
    /**
     * @description Data transfer object for automation configuration
     */
    public class AutomationData {
        @AuraEnabled
        public String automationName { get; set; }
        @AuraEnabled
        public String targetObject { get; set; }
        @AuraEnabled
        public String lifecycleStage { get; set; }
        @AuraEnabled
        public String scheduleFrequency { get; set; }
        @AuraEnabled
        public String executionTime { get; set; }
        @AuraEnabled
        public Boolean isActive { get; set; }
        @AuraEnabled
        public String description { get; set; }
        @AuraEnabled
        public String whereClause { get; set; }

        // Email configuration
        @AuraEnabled
        public Boolean enableEmail { get; set; }
        @AuraEnabled
        public String emailTemplateId { get; set; }
        @AuraEnabled
        public String emailSenderType { get; set; }
        @AuraEnabled
        public String emailRecipientType { get; set; }
        @AuraEnabled
        public String emailContactField { get; set; }

        // SMS configuration
        @AuraEnabled
        public Boolean enableSMS { get; set; }
        @AuraEnabled
        public String smsTemplate { get; set; }
        @AuraEnabled
        public String smsRecipientType { get; set; }
        @AuraEnabled
        public String smsPhoneField { get; set; }
        @AuraEnabled
        public String smsCustomMessage { get; set; }

        // Task configuration
        @AuraEnabled
        public Boolean enableTask { get; set; }
        @AuraEnabled
        public String taskSubject { get; set; }
        @AuraEnabled
        public String taskType { get; set; }
        @AuraEnabled
        public String taskPriority { get; set; }
        @AuraEnabled
        public String taskAssigneeType { get; set; }
        @AuraEnabled
        public String taskAssigneeField { get; set; }
        @AuraEnabled
        public String taskDescription { get; set; }
    }

    /**
     * @description Wrapper class for automation record counts
     */
    public class RecordCountWrapper {
        @AuraEnabled
        public String automationId;
        @AuraEnabled
        public Integer recordCount;

        public RecordCountWrapper(String automationId, Integer recordCount) {
            this.automationId = automationId;
            this.recordCount = recordCount;
        }
    }

    /**
     * @description Wrapper class for skipped automation records
     */
    public class SkippedAutomationWrapper {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String targetRecordId;
        @AuraEnabled
        public String targetRecordType;
        @AuraEnabled
        public Date skippedDate;
        @AuraEnabled
        public DateTime createdDate;
        @AuraEnabled
        public String recordUrl;

        public SkippedAutomationWrapper(Skipped_Automation__c record) {
            this.id = record.Id;
            this.name = record.Name;
            this.targetRecordId = record.Target_Record_ID__c;
            this.targetRecordType = record.Target_Record_Type__c;
            this.skippedDate = record.Skipped_Date__c;
            this.createdDate = record.CreatedDate;
            this.recordUrl = buildRecordUrl(record.Target_Record_Type__c, record.Target_Record_ID__c);
        }

        /**
         * @description Builds the record URL for the target record
         * @param targetRecordType The type of the target record
         * @param targetRecordId The ID of the target record
         * @return String The constructed record URL
         */
        private String buildRecordUrl(String targetRecordType, String targetRecordId) {
            return '/lightning/r/' + targetRecordType + '/' + targetRecordId + '/view';
        }
    }

    /**
     * @description Wrapper for listing records that will be triggered by an automation
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public class AutomationListRecord {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String url;
        @AuraEnabled
        public String objectApiName;

        public AutomationListRecord(String id, String name, String url, String objectApiName) {
            this.id = id;
            this.name = name;
            this.url = url;
            this.objectApiName = objectApiName;
        }
    }

    /**
     * @description Result wrapper for validating a where condition
     */
    public class ConditionValidationResult {
        @AuraEnabled
        public Boolean success;
        @AuraEnabled
        public String message;
        @AuraEnabled
        public Integer recordCount;

        public ConditionValidationResult(Boolean success, String message, Integer recordCount) {
            this.success = success;
            this.message = message;
            this.recordCount = recordCount;
        }
    }
}
