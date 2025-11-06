/**
 * @description Handles Queue assignee logic for task assignment
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_QueueAssignee {
    /**
     * @description Get queue assignee
     * @param queueName The queue name
     * @return Queue ID
     */
    public static Id getAssignee(String queueName) {
        try {
            if (!isValidQueueName(queueName)) {
                return null;
            }

            Group queue = findQueueByName(queueName);
            if (queue == null) {
                Logger.error('Queue not found: ' + queueName);
                return null;
            }

            return queue.Id;
        } catch (Exception e) {
            Logger.error('Error getting queue assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Check if queue name is valid
     * @param queueName The queue name
     * @return Boolean indicating if queue name is valid
     */
    private static Boolean isValidQueueName(String queueName) {
        return String.isNotBlank(queueName) && queueName.length() > 0;
    }

    /**
     * @description Find queue by name
     * @param queueName The queue name
     * @return Group object representing the queue
     */
    private static Group findQueueByName(String queueName) {
        try {
            if (!Schema.sObjectType.Group.isAccessible()) {
                Logger.error('Group object is not accessible');
                return null;
            }

            List<Group> queues = [
                SELECT Id, Name, DeveloperName
                FROM Group
                WHERE DeveloperName = :queueName AND Type = 'Queue'
                LIMIT 1
            ];

            Logger.info('Queue query result - DeveloperName: ' + queueName + ', Found: ' + queues.size() + ' queues');
            if (!queues.isEmpty()) {
                Logger.info(
                    'Queue details - Id: ' +
                        queues[0].Id +
                        ', Name: ' +
                        queues[0].Name +
                        ', DeveloperName: ' +
                        queues[0].DeveloperName
                );
            }

            return queues.isEmpty() ? null : queues[0];
        } catch (Exception e) {
            Logger.error('Error finding queue by name: ' + e.getMessage());
            return null;
        }
    }
}
