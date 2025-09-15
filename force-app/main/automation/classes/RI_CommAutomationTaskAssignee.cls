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
            return getRecordOwner(targetRecord);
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
            return getPrimaryProducerAssignee(targetRecord, bulkData);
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
            return getAccountManagerAssignee(targetRecord, bulkData);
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
            return getCSRAssignee(targetRecord, bulkData);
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
            return getQueueAssignee(this.queueName);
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
        return getRecordOwner(targetRecord);
    }

    /**
     * @description Get record owner
     * @param targetRecord The target record
     * @return Owner ID
     */
    private static Id getRecordOwner(sObject targetRecord) {
        if (targetRecord.get('OwnerId') != null) {
            return (Id) targetRecord.get('OwnerId');
        }
        return null;
    }

    /**
     * @description Get primary producer assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Primary producer user ID
     */
    private static Id getPrimaryProducerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!isPolicyRecord(targetRecord)) {
                return null;
            }

            VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
            if (!hasValidPrimaryProducer(policy)) {
                return null;
            }

            return getProducerFromBulkData(policy.VRNA__Primary_Producer__c, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting primary producer assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get account manager assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    private static Id getAccountManagerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!isPolicyRecord(targetRecord)) {
                return null;
            }

            VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
            if (!hasValidAccount(policy)) {
                return null;
            }

            return getAccountManagerFromBulkData(policy.VRNA__Account__c, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting account manager assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get CSR assignee from bulk data
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    private static Id getCSRAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!isPolicyRecord(targetRecord)) {
                return null;
            }

            VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
            if (policy.Customer_Service_Representative__c == null) {
                return null;
            }

            return getCSRFromBulkData(policy.Customer_Service_Representative__c, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting CSR assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get queue assignee
     * @param queueName The queue name
     * @return Queue ID
     */
    private static Id getQueueAssignee(String queueName) {
        try {
            if (!isValidQueueName(queueName)) {
                return null;
            }

            Group queue = findQueueByName(queueName);
            if (queue == null) {
                Logger.error('Queue not found: ' + queueName);
                return null;
            }

            return validateQueueSupportsTasks(queue.Id, queueName);
        } catch (Exception e) {
            Logger.error('Error getting queue assignee: ' + e.getMessage());
            return null;
        }
    }

    // Helper methods to reduce complexity in main methods

    /**
     * @description Check if target record is a Policy
     * @param targetRecord The target record
     * @return Boolean indicating if it's a Policy record
     */
    private static Boolean isPolicyRecord(sObject targetRecord) {
        return targetRecord.getSObjectType() == VRNA__Policy__c.SObjectType;
    }

    /**
     * @description Check if policy has valid primary producer
     * @param policy The policy record
     * @return Boolean indicating if primary producer is valid
     */
    private static Boolean hasValidPrimaryProducer(VRNA__Policy__c policy) {
        return policy.VRNA__Primary_Producer__c != null && Schema.sObjectType.User.isAccessible();
    }

    /**
     * @description Check if policy has valid account
     * @param policy The policy record
     * @return Boolean indicating if account is valid
     */
    private static Boolean hasValidAccount(VRNA__Policy__c policy) {
        return policy.VRNA__Account__c != null && Schema.sObjectType.Account.isAccessible();
    }

    /**
     * @description Get producer from bulk data
     * @param producerId The producer ID
     * @param bulkData Pre-queried data
     * @return Producer user ID
     */
    private static Id getProducerFromBulkData(Id producerId, Map<String, Object> bulkData) {
        if (bulkData == null || !bulkData.containsKey('producerUserMap')) {
            return null;
        }

        Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
        if (producerUserMap.containsKey(producerId)) {
            return producerUserMap.get(producerId).Id;
        }

        return null;
    }

    /**
     * @description Get account manager from bulk data
     * @param accountId The account ID
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    private static Id getAccountManagerFromBulkData(Id accountId, Map<String, Object> bulkData) {
        if (bulkData == null || !bulkData.containsKey('accountManagerUserMap')) {
            return null;
        }

        Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
        if (accountManagerUserMap.containsKey(accountId)) {
            return accountManagerUserMap.get(accountId).Id;
        }

        return null;
    }

    /**
     * @description Get CSR from bulk data
     * @param csrId The CSR user ID
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    private static Id getCSRFromBulkData(Id csrId, Map<String, Object> bulkData) {
        if (bulkData == null || !bulkData.containsKey('csrUserMap')) {
            return null;
        }

        Map<Id, User> csrUserMap = (Map<Id, User>) bulkData.get('csrUserMap');
        if (csrUserMap.containsKey(csrId)) {
            return csrUserMap.get(csrId).Id;
        }

        return null;
    }

    /**
     * @description Validate queue name
     * @param queueName The queue name
     * @return Boolean indicating if queue name is valid
     */
    private static Boolean isValidQueueName(String queueName) {
        return String.isNotBlank(queueName) &&
            Schema.sObjectType.Group.isAccessible() &&
            Schema.sObjectType.QueueSobject.isAccessible();
    }

    /**
     * @description Find queue by name
     * @param queueName The queue name
     * @return Group record or null
     */
    private static Group findQueueByName(String queueName) {
        if (!Schema.sObjectType.Group.isAccessible()) {
            return null;
        }

        List<Group> queues = [
            SELECT Id, DeveloperName
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName = :queueName
            LIMIT 1
        ];

        return queues.isEmpty() ? null : queues[0];
    }

    /**
     * @description Validate that queue supports Task objects
     * @param queueId The queue ID
     * @param queueName The queue name for error logging
     * @return Queue ID if valid, null otherwise
     */
    private static Id validateQueueSupportsTasks(Id queueId, String queueName) {
        if (!Schema.sObjectType.QueueSobject.isAccessible()) {
            return null;
        }

        List<QueueSobject> queueSobjects = [
            SELECT Id
            FROM QueueSobject
            WHERE QueueId = :queueId AND SobjectType = 'Task'
            LIMIT 1
        ];

        if (!queueSobjects.isEmpty()) {
            return queueId;
        } else {
            Logger.error(
                'Queue "' +
                    queueName +
                    '" does not support Task objects. ' +
                    'Please configure the queue to support Task objects.'
            );
            return null;
        }
    }
}
