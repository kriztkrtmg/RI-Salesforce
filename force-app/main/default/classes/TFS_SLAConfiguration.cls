/**
 * @description       : Configuration class for Task SLA settings and mappings.
 * @author            : Prakash
 * @group             : SLA Configuration
 * @last modified on  : 12-11-2025
 * @last modified by  : Ranjan Koirala
 **/

public with sharing class TFS_SLAConfiguration {
    // SLA configuration maps
    private static final Map<String, Integer> MANUAL_TASK_HOURS = new Map<String, Integer>{
        'Cross-sell' => 16,
        'Document Collection' => 16,
        'Internal Audit' => 16,
        'Compliance Audit' => 16,
        'Failed Policy Audit' => 16,
        'Audit Requirement' => 16,
        'Premium Audit' => 16,
        'Win Back' => 16,
        'Carrier Notifications' => 8,
        'Claim' => 8,
        'Loss Runs' => 8,
        'Remarket Request' => 8,
        'Renewal' => 8,
        'Non Renewal' => 8,
        'Change Request' => 2
    };

    private static final Set<String> MANUAL_5PM_TASKS = new Set<String>{
        'Billing',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Policy Payment Inquiry',
        'Save Cancellation'
    };

    private static final Map<String, Integer> SERVICE_TASK_HOURS = new Map<String, Integer>{
        'Carrier Underwriting Memos' => 8,
        'Claim' => 8,
        'Remarket Request' => 8,
        'Change Request' => 2,
        'Inspection Related' => 24
    };

    private static final Set<String> SERVICE_5PM_TASKS = new Set<String>{
        'Billing Inquiry',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Policy Payment Inquiry',
        'Renewal Query',
        'ID Cards / Proof of Insurance',
        'New Policy Inquiry',
        'General Inquiry',
        'Change Request',
        'Renewals Related',
        'Add / Remove Vehicles',
        'Add / Remove Drivers',
        'Beat the Premium'
    };

    /**
     * @description Get manual task hours for a given task type
     * @param taskType Task type to look up
     * @return Integer Number of hours or null if not found
     */
    public static Integer getManualTaskHours(String taskType) {
        return MANUAL_TASK_HOURS.get(taskType);
    }

    /**
     * @description Check if a task type is a manual 5PM task
     * @param taskType Task type to check
     * @return Boolean True if it's a manual 5PM task
     */
    public static Boolean isManual5PMTask(String taskType) {
        return MANUAL_5PM_TASKS.contains(taskType);
    }

    /**
     * @description Get service task hours for a given service request type
     * @param srType Service request type to look up
     * @return Integer Number of hours or null if not found
     */
    public static Integer getServiceTaskHours(String srType) {
        return SERVICE_TASK_HOURS.get(srType);
    }

    /**
     * @description Check if a service request type is a service 5PM task
     * @param srType Service request type to check
     * @return Boolean True if it's a service 5PM task
     */
    public static Boolean isService5PMTask(String srType) {
        return SERVICE_5PM_TASKS.contains(srType);
    }
}
