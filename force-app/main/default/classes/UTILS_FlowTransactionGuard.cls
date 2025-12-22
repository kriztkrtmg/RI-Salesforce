/**
 * @description       : Utility class to prevent multiple flow interviews from executing in the same transaction.
 *                      Uses a static variable to track if a flow has already run, allowing only the first interview to proceed.
 * @author            : Auto-generated
 * @group             : Utility Classes
 **/
public with sharing class UTILS_FlowTransactionGuard {
    // Static map to track flow execution per flow name in the current transaction
    private static Map<String, Boolean> flowExecutionMap = new Map<String, Boolean>();

    /**
     * @description Checks if this is the first flow interview in the current transaction.
     *              Returns true if this is the first execution, false otherwise.
     *              On first execution, sets the flag to prevent subsequent executions.
     * @param requests List containing the flow identifier (flow name or unique key)
     * @return List<Response> Contains a boolean indicating if flow should proceed
     */
    @InvocableMethod(
        label='Check If First Flow Interview In Transaction'
        description='Returns true if this is the first flow interview in the transaction, false otherwise. Use this to prevent multiple flow executions in the same transaction.'
    )
    public static List<Response> checkIfFirstExecution(List<Request> requests) {
        String flowIdentifier = requests[0].flowIdentifier;

        Response response = new Response();

        // Check if this flow has already executed in this transaction
        if (flowExecutionMap.containsKey(flowIdentifier) && flowExecutionMap.get(flowIdentifier)) {
            // Flow has already executed, return false
            response.shouldProceed = false;
        } else {
            // First execution, set flag and return true
            flowExecutionMap.put(flowIdentifier, true);
            response.shouldProceed = true;
        }

        List<Response> responseList = new List<Response>();
        responseList.add(response);
        return responseList;
    }

    /**
     * @description Resets the execution flag for a specific flow identifier.
     *              Useful for testing or if you need to reset the state.
     * @param flowIdentifier The flow identifier to reset
     */
    public static void resetExecutionFlag(String flowIdentifier) {
        flowExecutionMap.remove(flowIdentifier);
    }

    /**
     * @description Resets all execution flags. Useful for testing.
     */
    public static void resetAllExecutionFlags() {
        flowExecutionMap.clear();
    }

    /**
     * Request wrapper class for invocable method
     */
    public class Request {
        @InvocableVariable(
            label='Flow Identifier'
            description='A unique identifier for this flow. Use the flow API name or any unique string. This ensures different flows can be tracked independently.'
        )
        public String flowIdentifier;
    }

    /**
     * Response wrapper class for invocable method
     */
    public class Response {
        @InvocableVariable(
            label='Should Proceed'
            description='Returns true if this is the first flow interview in the transaction and should proceed. Returns false if the flow has already executed in this transaction.'
        )
        public Boolean shouldProceed;
    }
}
