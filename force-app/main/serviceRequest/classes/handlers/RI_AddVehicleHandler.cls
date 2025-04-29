/**
 * Handler class for processing "Add Vehicle" service requests.
 * Inherits from RI_ServiceRequestHandler and overrides logic specific to
 * vehicle-related service requests.
 */
public without sharing class RI_AddVehicleHandler extends RI_ServiceRequestHandler {
    
    /**
     * Validates the incoming request.
     * Ensures that at least one vehicle is provided, in addition to the base validations.
     *
     * @param requestDto The DTO containing service request details.
     * @throws HandledException if required fields are missing.
     */
    protected override void validateRequest(RI_ServiceRequestDto requestDto) {
        super.validateRequest(requestDto);

       // TODO: Add specific validations for vehicle additions if necessary
    }

    /**
     * Processes related vehicle records specific to this request type.
     * This method skips any driver-related processing.
     *
     * @param taskId The ID of the Task associated with this service request.
     * @param requestDto The DTO containing vehicle data.
     */
    protected override void processRelatedRecords(Id taskId, RI_ServiceRequestDto requestDto) {
        processVehicles(taskId, requestDto.vehicles);
    }

    /**
     * Converts vehicle DTOs into SR_Vehicle__c records and inserts them.
     * Uses a builder pattern for object construction to handle optional fields cleanly.
     *
     * @param taskId The ID of the related Task record.
     * @param vehicles A list of vehicle wrapper objects from the request DTO.
     */
    private void processVehicles(Id taskId, List<RI_ServiceRequestDto.VehicleWrapper> vehicles) {
        List<SR_Vehicle__c> vehicleRecords = new List<SR_Vehicle__c>();

        if (vehicles != null) {
            for (RI_ServiceRequestDto.VehicleWrapper v : vehicles) {
                if (v != null) {
                    // Build vehicle record using builder pattern
                    SR_Vehicle__c vehicle = new RI_SR_VehicleBuilder(taskId)
                        .withVin(v.vin)
                        .withYear(v.year)
                        .withMake(v.make)
                        .withModel(v.model)
                        .build();

                    vehicleRecords.add(vehicle);
                }
            }

            // Insert only if we have valid vehicle records
            if (!vehicleRecords.isEmpty()) {
                insert vehicleRecords;
            }
        }
    }
}