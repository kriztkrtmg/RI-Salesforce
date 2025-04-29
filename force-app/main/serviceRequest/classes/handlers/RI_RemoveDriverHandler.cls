/**
 * Handler class for processing "Remove Driver" service requests.
 * Inherits from RI_ServiceRequestHandler and overrides logic specific to
 * removing drivers from a policy.
 */
public class RI_RemoveDriverHandler extends RI_ServiceRequestHandler {
    
    /**
     * Validates the incoming request.
     * Can be extended to include additional validations for driver removal if needed.
     *
     * @param requestDto The DTO containing service request details.
     */
    protected override void validateRequest(RI_ServiceRequestDto requestDto) {
        super.validateRequest(requestDto);

        // TODO: Add specific validations for driver removal if necessary
    }

    /**
     * Populates custom task fields specific to the "Remove Driver" request.
     * Sets a comma-separated string of driver IDs to be removed on the task.
     *
     * @param task The Task object being created for the service request.
     * @param requestDto The DTO containing the list of driver IDs to remove.
     */
    protected override void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
        // No special fields needed at the task level for removing vehicles
        task.Removed_Driver_Ids__c = String.join(requestDto.driverIdsToRemove, ',');
    }
}