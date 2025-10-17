/**
 * @description Dedicated class for handling task assignee resolution in communication automation system.
 * This class extracts the complex assignee resolution logic to reduce cyclomatic complexity
 * in the main task helper class.
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationTaskAssignee {
    /**
     * @description Interface for assignee resolution strategies
     */
    public interface AssigneeResolver {
        /**
         * @description Resolve the assignee for the given record
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Id of the resolved assignee
         */
        Id resolve(sObject targetRecord, Map<String, Object> bulkData);
    }

    /**
     * @description Record owner assignee resolver
     */
    public class RecordOwnerResolver implements AssigneeResolver {
        /**
         * @description Resolve record owner as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Record owner ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return RI_CommAutomationTaskAssigneeHelper.getRecordOwner(targetRecord);
        }
    }

    /**
     * @description Primary producer assignee resolver
     */
    public class PrimaryProducerResolver implements AssigneeResolver {
        /**
         * @description Resolve primary producer as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Primary producer ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return RI_CommAutomationTaskAssigneeHelper.getPrimaryProducerAssignee(targetRecord, bulkData);
        }
    }

    /**
     * @description Account manager assignee resolver
     */
    public class AccountManagerResolver implements AssigneeResolver {
        /**
         * @description Resolve account manager as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Account manager ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return RI_CommAutomationTaskAssigneeHelper.getAccountManagerAssignee(targetRecord, bulkData);
        }
    }

    /**
     * @description CSR assignee resolver
     */
    public class CSRResolver implements AssigneeResolver {
        /**
         * @description Resolve CSR as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return CSR ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return RI_CommAutomationTaskAssigneeHelper.getCSRAssignee(targetRecord, bulkData);
        }
    }

    /**
     * @description Queue assignee resolver
     */
    public class QueueResolver implements AssigneeResolver {
        private String queueName;

        /**
         * @description Constructor for queue resolver
         * @param queueName The queue name to resolve
         */
        public QueueResolver(String queueName) {
            this.queueName = queueName;
        }

        /**
         * @description Resolve queue as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Queue ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return RI_CommAutomationTaskAssigneeHelper.getQueueAssignee(this.queueName);
        }
    }

    /**
     * @description Get task assignee based on automation configuration
     * @param targetRecord The target record
     * @param assigneeType The type of assignee to resolve
     * @param queueName The queue name (if assignee type is Queue)
     * @param bulkData Pre-queried data
     * @return User/Queue ID for assignment
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Id getTaskAssignee(
        sObject targetRecord,
        String assigneeType,
        String queueName,
        Map<String, Object> bulkData
    ) {
        // Use map-based approach to reduce cyclomatic complexity
        Map<String, AssigneeResolver> assigneeResolvers = new Map<String, AssigneeResolver>{
            'Record Owner' => new RecordOwnerResolver(),
            'Primary Producer' => new PrimaryProducerResolver(),
            'Account Manager' => new AccountManagerResolver(),
            'CSR' => new CSRResolver(),
            'Specific User' => new RecordOwnerResolver(), // Fallback to record owner
            'Queue' => new QueueResolver(queueName)
        };

        AssigneeResolver resolver = assigneeResolvers.get(assigneeType);
        if (resolver != null) {
            return resolver.resolve(targetRecord, bulkData);
        }

        // Default fallback
        return RI_CommAutomationTaskAssigneeHelper.getRecordOwner(targetRecord);
    }
}
