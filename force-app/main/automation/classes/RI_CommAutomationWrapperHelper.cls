/**
 * @description Helper class containing wrapper classes for Communication Automation
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public with sharing class RI_CommAutomationWrapperHelper {
    /**
     * @description Data transfer object for automation configuration
     * @author Binod Mishra
     * @date 2025
     */
    @SuppressWarnings('PMD.ExcessivePublicCount, PMD.CyclomaticComplexity')
    public class AutomationData {
        /** @description Name of the automation */
        @AuraEnabled
        public String automationName { get; set; }
        /** @description Target object for the automation */
        @AuraEnabled
        public String targetObject { get; set; }
        /** @description Lifecycle stage for the automation */
        @AuraEnabled
        public String lifecycleStage { get; set; }
        /** @description Period within the lifecycle stage */
        @AuraEnabled
        public String period { get; set; }
        /** @description Sub-menu within the period */
        @AuraEnabled
        public String subMenu { get; set; }
        /** @description Schedule frequency for the automation */
        @AuraEnabled
        public String scheduleFrequency { get; set; }
        /** @description Execution time for the automation */
        @AuraEnabled
        public String executionTime { get; set; }
        /** @description Whether the automation is active */
        @AuraEnabled
        public Boolean isActive { get; set; }
        /** @description Description of the automation */
        @AuraEnabled
        public String description { get; set; }
        /** @description Owner ID of the automation */
        @AuraEnabled
        public String ownerId { get; set; }
        /** @description Role of the automation (Producer, Agency Manager, Agency Member, Admin) */
        @AuraEnabled
        public String automationRole { get; set; }
        /** @description Type of automation (Custom or Standard) */
        @AuraEnabled
        public String automationType { get; set; }
        /** @description Comma-separated list of target agency IDs */
        @AuraEnabled
        public String targetAgencies { get; set; }
        /** @description Comma-separated list of target producer user IDs */
        @AuraEnabled
        public String targetProducers { get; set; }
        /** @description Where clause for the automation */
        @AuraEnabled
        public String whereClause { get; set; }
        /** @description Per-record offset in business days from the lifecycle anchor date.
         *              Resolved at runtime against Lifecycle_Stage_Mapping__c. Null = legacy mode
         *              (no biz-day filter applied). */
        @AuraEnabled
        public Integer bizDaysFromAnchor { get; set; }
        /** @description Whether this automation is a rescheduled version */
        @AuraEnabled
        public Boolean isReschedule { get; set; }
        /** @description Reason for rescheduling this automation */
        @AuraEnabled
        public String rescheduleReason { get; set; }

        // Email configuration
        /** @description Whether email automation is enabled */
        @AuraEnabled
        public Boolean enableEmail { get; set; }
        /** @description Email template ID */
        @AuraEnabled
        public String emailTemplateId { get; set; }
        /** @description Email sender type */
        @AuraEnabled
        public String emailSenderType { get; set; }
        /** @description Email recipient type */
        @AuraEnabled
        public String emailRecipientType { get; set; }
        /** @description Email contact field */
        @AuraEnabled
        public String emailContactField { get; set; }

        // SMS configuration
        /** @description Whether SMS automation is enabled */
        @AuraEnabled
        public Boolean enableSMS { get; set; }
        /** @description SMS template */
        @AuraEnabled
        public String smsTemplate { get; set; }
        /** @description SMS recipient type */
        @AuraEnabled
        public String smsRecipientType { get; set; }
        /** @description SMS custom message */
        @AuraEnabled
        public String smsCustomMessage { get; set; }

        // Task configuration
        /** @description Whether task automation is enabled */
        @AuraEnabled
        public Boolean enableTask { get; set; }
        /** @description Task subject */
        @AuraEnabled
        public String taskSubject { get; set; }
        /** @description Task type */
        @AuraEnabled
        public String taskType { get; set; }
        /** @description Task priority */
        @AuraEnabled
        public String taskPriority { get; set; }
        /** @description Task assignee type */
        @AuraEnabled
        public String taskAssigneeType { get; set; }
        /** @description Task assignee queue */
        @AuraEnabled
        public String taskAssigneeQueue { get; set; }
        /** @description Task record type */
        @AuraEnabled
        public String taskRecordType { get; set; }
        /** @description Task description */
        @AuraEnabled
        public String taskDescription { get; set; }
        /** @description Task due date value */
        @AuraEnabled
        public String taskDueDateValue { get; set; }
        /** @description Task due date literal */
        @AuraEnabled
        public String taskDueDateLiteral { get; set; }
        /** @description Task dynamic days */
        @AuraEnabled
        public String taskDynamicDays { get; set; }
    }

    /**
     * @description Wrapper class for automation record counts
     * @author Binod Mishra
     * @date 2025
     */
    public class RecordCountWrapper {
        /** @description The automation ID */
        @AuraEnabled
        public String automationId;
        /** @description The record count */
        @AuraEnabled
        public Integer recordCount;

        /**
         * @description Constructor for RecordCountWrapper
         * @param automationId The automation ID
         * @param recordCount The record count
         */
        public RecordCountWrapper(String automationId, Integer recordCount) {
            this.automationId = automationId;
            this.recordCount = recordCount;
        }
    }

    /**
     * @description Wrapper class for skipped automation records
     * @author Binod Mishra
     * @date 2025
     */
    @SuppressWarnings('PMD.ExcessivePublicCount')
    public class SkippedAutomationWrapper {
        /** @description The record ID */
        @AuraEnabled
        public String id;
        /** @description The record name */
        @AuraEnabled
        public String name;
        /** @description The target record ID */
        @AuraEnabled
        public String targetRecordId;
        /** @description The target record type */
        @AuraEnabled
        public String targetRecordType;
        /** @description The skipped date */
        @AuraEnabled
        public Date skippedDate;
        /** @description The created date */
        @AuraEnabled
        public DateTime createdDate;
        /** @description The record URL */
        @AuraEnabled
        public String recordUrl;

        /**
         * @description Constructor for SkippedAutomationWrapper
         * @param record The Skipped_Automation__c record
         */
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
     * @author Binod Mishra
     * @date 2025
     */
    @SuppressWarnings('PMD.ExcessivePublicCount')
    public class AutomationListRecord {
        /** @description The record ID */
        @AuraEnabled
        public String id;
        /** @description The record name */
        @AuraEnabled
        public String name;
        /** @description The record URL */
        @AuraEnabled
        public String url;
        /** @description The object API name */
        @AuraEnabled
        public String objectApiName;
        /** @description Additional fields for policy records */
        @AuraEnabled
        public Map<String, Object> additionalFields;

        /**
         * @description Constructor for AutomationListRecord
         * @param id The record ID
         * @param name The record name
         * @param url The record URL
         * @param objectApiName The object API name
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public AutomationListRecord(String id, String name, String url, String objectApiName) {
            this.id = id;
            this.name = name;
            this.url = url;
            this.objectApiName = objectApiName;
            this.additionalFields = new Map<String, Object>();
        }

        /**
         * @description Constructor for AutomationListRecord with additional fields
         * @param id The record ID
         * @param name The record name
         * @param url The record URL
         * @param objectApiName The object API name
         * @param additionalFields Additional fields map
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public AutomationListRecord(
            String id,
            String name,
            String url,
            String objectApiName,
            Map<String, Object> additionalFields
        ) {
            this.id = id;
            this.name = name;
            this.url = url;
            this.objectApiName = objectApiName;
            this.additionalFields = additionalFields != null ? additionalFields : new Map<String, Object>();
        }
    }

    /**
     * @description Result wrapper for validating a where condition
     * @author Binod Mishra
     * @date 2025
     */
    @SuppressWarnings('PMD.ExcessivePublicCount')
    public class ConditionValidationResult {
        /** @description Whether the validation was successful */
        @AuraEnabled
        public Boolean success;
        /** @description The validation message */
        @AuraEnabled
        public String message;
        /** @description The record count */
        @AuraEnabled
        public Integer recordCount;

        /**
         * @description Constructor for ConditionValidationResult
         * @param success Whether the validation was successful
         * @param message The validation message
         * @param recordCount The record count
         */
        public ConditionValidationResult(Boolean success, String message, Integer recordCount) {
            this.success = success;
            this.message = message;
            this.recordCount = recordCount;
        }
    }

    /**
     * @description Wrapper containing user subscription information for automations.
     */
    public class AutomationSubscriberInfo {
        @AuraEnabled
        public String userId;
        @AuraEnabled
        public String userName;
        @AuraEnabled
        public String userEmail;
        @AuraEnabled
        public String profileName;
        @AuraEnabled
        public String filterType;
        @AuraEnabled
        public DateTime activatedOn;

        /**
         * @description Builds the wrapper from an active user activation record.
         * @param activation User activation record supplying subscriber details.
         */
        public AutomationSubscriberInfo(Communication_Automation_User_Activation__c activation) {
            this.userId = activation.User__c;
            this.userName = activation.User__r != null ? activation.User__r.Name : null;
            this.userEmail = activation.User__r != null ? activation.User__r.Email : null;
            this.profileName = activation.User__r != null &&
                activation.User__r.Profile != null
                ? activation.User__r.Profile.Name
                : null;
            this.filterType = activation.Filter_Type__c;
            this.activatedOn = activation.CreatedDate;
        }
    }

    /**
     * @description Wrapper containing log history entries for an automation.
     */
    public class AutomationLogEntry {
        /** @description Log record Id */
        @AuraEnabled
        public String id;
        /** @description Action type, e.g. 'Email Sent', 'Task Created', 'SMS Sent' */
        @AuraEnabled
        public String action;
        /** @description Status, e.g. 'Success' or 'Failed' */
        @AuraEnabled
        public String status;
        /** @description Detailed description / error message */
        @AuraEnabled
        public String description;
        /** @description Related policy name, if Policy__c is populated */
        @AuraEnabled
        public String policyName;
        /** @description Related account name, if Account__c is populated */
        @AuraEnabled
        public String accountName;
        /** @description When the log entry was created (execution time proxy) */
        @AuraEnabled
        public DateTime createdDate;
        /** @description Related record Id (Policy / Account / generic) */
        @AuraEnabled
        public String relatedRecordId;
        /** @description Related record type (e.g., 'VRNA__Policy__c', 'Account') */
        @AuraEnabled
        public String relatedRecordType;
        /** @description URL to open the related record in Lightning, if applicable */
        @AuraEnabled
        public String relatedRecordUrl;
        /** @description Batch Job Id that produced this log entry (if applicable) */
        @AuraEnabled
        public String jobId;

        /**
         * @description Constructor for AutomationLogEntry
         * @param log The log record
         */
        public AutomationLogEntry(RI_Log__c log) {
            this.id = log.Id;
            this.action = log.Action__c;
            this.status = log.Status__c;
            this.description = log.Description__c;
            this.policyName = (log.Policy__r != null ? log.Policy__r.Name : null);
            this.accountName = (log.Account__r != null ? log.Account__r.Name : null);
            this.createdDate = log.CreatedDate;
            this.jobId = log.Job_Id__c;

            // Derive related record and type from Policy__c / Account__c or generic fields.
            Id recordId;
            String recordType;

            if (log.Policy__c != null) {
                recordId = log.Policy__c;
                recordType = 'VRNA__Policy__c';
            } else if (log.Account__c != null) {
                recordId = log.Account__c;
                recordType = 'Account';
            } else if (log.Record_ID__c != null && String.isNotBlank(log.SObject_Type__c)) {
                recordId = (Id) log.Record_ID__c;
                recordType = log.SObject_Type__c;
            }

            if (recordId != null && String.isNotBlank(recordType)) {
                this.relatedRecordId = (String) recordId;
                this.relatedRecordType = recordType;
                this.relatedRecordUrl = '/lightning/r/' + recordType + '/' + String.valueOf(recordId) + '/view';
            }
        }
    }
}
