/**
 * @description Handler class to prevent recursive trigger execution
 * @author      : Assistant
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskRecursionHandler {
    
    /**
     * @description Map to track processed Task IDs with their processing context
     */
    private static Map<Id, String> processedTaskContexts = new Map<Id, String>();
    
    /**
     * @description Map to track processed Partner IDs with their latest visit date
     */
    private static Map<Id, Date> processedPartnerVisitDates = new Map<Id, Date>();
    
    /**
     * @description Map to track processed Policy IDs with their processing context
     */
    private static Map<Id, String> processedPolicyContexts = new Map<Id, String>();
    
    /**
     * @description Map to track processed Policy IDs with their follow-up task activity dates
     */
    private static Map<Id, Date> processedPolicyFollowUpDates = new Map<Id, Date>();
    
    /**
     * @description Check if a Task has already been processed in a specific context
     * @param taskId Task ID to check
     * @param context Processing context (e.g., 'SLA_UPDATE', 'VALIDATION')
     * @return True if already processed in this context
     */
    public static Boolean isTaskProcessedInContext(Id taskId, String context) {
        return processedTaskContexts.containsKey(taskId) && 
               processedTaskContexts.get(taskId) == context;
    }
    
    /**
     * @description Mark a Task as processed in a specific context
     * @param taskId Task ID to mark as processed
     * @param context Processing context
     */
    public static void markTaskProcessedInContext(Id taskId, String context) {
        processedTaskContexts.put(taskId, context);
    }
    
    /**
     * @description Check if a Partner has been processed with a specific visit date
     * @param partnerId Partner ID to check
     * @param visitDate Visit date to check
     * @return True if already processed with this visit date
     */
    public static Boolean isPartnerProcessedWithVisitDate(Id partnerId, Date visitDate) {
        return processedPartnerVisitDates.containsKey(partnerId) && 
               processedPartnerVisitDates.get(partnerId) == visitDate;
    }
    
    /**
     * @description Mark a Partner as processed with a specific visit date
     * @param partnerId Partner ID to mark as processed
     * @param visitDate Visit date that was processed
     */
    public static void markPartnerProcessedWithVisitDate(Id partnerId, Date visitDate) {
        processedPartnerVisitDates.put(partnerId, visitDate);
    }
    
    /**
     * @description Check if a Policy has been processed in a specific context
     * @param policyId Policy ID to check
     * @param context Processing context (e.g., 'CANCELLATION', 'FOLLOW_UP')
     * @return True if already processed in this context
     */
    public static Boolean isPolicyProcessedInContext(Id policyId, String context) {
        return processedPolicyContexts.containsKey(policyId) && 
               processedPolicyContexts.get(policyId) == context;
    }
    
    /**
     * @description Mark a Policy as processed in a specific context
     * @param policyId Policy ID to mark as processed
     * @param context Processing context
     */
    public static void markPolicyProcessedInContext(Id policyId, String context) {
        processedPolicyContexts.put(policyId, context);
    }
    
    /**
     * @description Check if a Policy has been processed with a specific follow-up activity date
     * @param policyId Policy ID to check
     * @param activityDate Activity date to check
     * @return True if already processed with this activity date
     */
    public static Boolean isPolicyProcessedWithFollowUpDate(Id policyId, Date activityDate) {
        return processedPolicyFollowUpDates.containsKey(policyId) && 
               processedPolicyFollowUpDates.get(policyId) == activityDate;
    }
    
    /**
     * @description Mark a Policy as processed with a specific follow-up activity date
     * @param policyId Policy ID to mark as processed
     * @param activityDate Activity date that was processed
     */
    public static void markPolicyProcessedWithFollowUpDate(Id policyId, Date activityDate) {
        processedPolicyFollowUpDates.put(policyId, activityDate);
    }
    
    /**
     * @description Clear all processed records (useful for testing)
     */
    public static void clearProcessedRecords() {
        processedTaskContexts.clear();
        processedPartnerVisitDates.clear();
        processedPolicyContexts.clear();
        processedPolicyFollowUpDates.clear();
    }
    
    /**
     * @description Get count of processed records (useful for debugging)
     * @return Map with counts of processed records
     */
    public static Map<String, Integer> getProcessedCounts() {
        return new Map<String, Integer>{
            'Tasks' => processedTaskContexts.size(),
            'Partners' => processedPartnerVisitDates.size(),
            'Policies' => processedPolicyContexts.size()
        };
    }
    
    /**
     * @description Legacy method for backward compatibility
     * @param taskId Task ID to check
     * @return True if already processed
     */
    public static Boolean isTaskProcessed(Id taskId) {
        return processedTaskContexts.containsKey(taskId);
    }
    
    /**
     * @description Legacy method for backward compatibility
     * @param taskId Task ID to mark as processed
     */
    public static void markTaskProcessed(Id taskId) {
        processedTaskContexts.put(taskId, 'LEGACY');
    }
    
    /**
     * @description Legacy method for backward compatibility
     * @param partnerId Partner ID to check
     * @return True if already processed
     */
    public static Boolean isPartnerProcessed(Id partnerId) {
        return processedPartnerVisitDates.containsKey(partnerId);
    }
    
    /**
     * @description Legacy method for backward compatibility
     * @param partnerId Partner ID to mark as processed
     */
    public static void markPartnerProcessed(Id partnerId) {
        processedPartnerVisitDates.put(partnerId, Date.today());
    }
    
    /**
     * @description Legacy method for backward compatibility
     * @param policyId Policy ID to check
     * @return True if already processed
     */
    public static Boolean isPolicyProcessed(Id policyId) {
        return processedPolicyContexts.containsKey(policyId);
    }
    
    /**
     * @description Legacy method for backward compatibility
     * @param policyId Policy ID to mark as processed
     */
    public static void markPolicyProcessed(Id policyId) {
        processedPolicyContexts.put(policyId, 'LEGACY');
    }
}