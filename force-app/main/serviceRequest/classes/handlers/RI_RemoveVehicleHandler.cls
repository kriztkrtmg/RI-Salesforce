/**
 * Handler class for processing "Remove Vehicle" service requests.
 * Inherits from RI_ServiceRequestHandler and overrides logic specific to
 * removing vehicles from a policy.
 */
public class RI_RemoveVehicleHandler extends RI_ServiceRequestHandler {
    /**
     * Validates the incoming request.
     * Can be extended to include additional validations for vehicle removal if needed.
     *
     * @param requestDto The DTO containing service request details.
     */
    protected override void validateRequest(RI_ServiceRequestDto requestDto) {
        super.validateRequest(requestDto);

        // TODO: Add specific validations for vehicle removal if necessary
    }

    /**
     * Populates custom task fields specific to the "Remove Vehicle" request.
     * Sets a comma-separated string of vehicle IDs to be removed on the task.
     *
     * @param task The Task object being created for the service request.
     * @param requestDto The DTO containing the list of vehicle IDs to remove.
     */
    protected override void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
        // No special fields needed at the task level for removing vehicles
        task.Removed_Vehicle_Ids__c = String.join(requestDto.vehicleIdsToRemove, ',');
    }
}
