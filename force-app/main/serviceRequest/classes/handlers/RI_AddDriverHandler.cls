/**
 * Handler class for processing "Add Driver" service requests.
 * Extends the RI_ServiceRequestHandler base class and overrides behavior
 * specific to adding drivers to a Service Request task.
 */
public without sharing class RI_AddDriverHandler extends RI_ServiceRequestHandler {
    /**
     * Validates the incoming request.
     * Ensures that the base validation is executed and that
     * at least one driver is present for the "Add Driver" request.
     *
     * @param requestDto The DTO containing request details.
     * @throws HandledException if required fields are missing.
     */
    protected override void validateRequest(RI_ServiceRequestDto requestDto) {
        super.validateRequest(requestDto);

        // TODO: Add specific validations for driver addition if necessary
    }

    /**
     * Processes related driver records specific to this request type.
     * This implementation only processes driver details and ignores vehicles.
     *
     * @param taskId The ID of the created Task to associate drivers with.
     * @param requestDto The DTO containing driver data.
     */
    protected override void processRelatedRecords(Id taskId, RI_ServiceRequestDto requestDto) {
        processDrivers(taskId, requestDto.drivers);
    }

    /**
     * Converts driver DTOs into SR_Driver__c records and inserts them.
     *
     * @param taskId The ID of the Task to link driver records to.
     * @param drivers A list of driver wrapper objects from the request.
     */
    private void processDrivers(Id taskId, List<RI_ServiceRequestDto.DriverWrapper> drivers) {
        List<SR_Driver__c> driverRecords = new List<SR_Driver__c>();

        if (drivers != null) {
            for (RI_ServiceRequestDto.DriverWrapper d : drivers) {
                if (d != null) {
                    // Build driver record using builder pattern
                    SR_Driver__c driver = new RI_SR_DriverBuilder(taskId)
                        .withFirstName(d.firstName)
                        .withLastName(d.lastName)
                        .withDateOfBirth(d.dateOfBirth)
                        .withLicenseNumber(d.licenceNumber)
                        .withLicensedDate(d.licencedDate)
                        .build();

                    driverRecords.add(driver);
                }
            }

            // Insert only if we have valid driver records
            if (!driverRecords.isEmpty()) {
                insert driverRecords;
            }
        }
    }
}
