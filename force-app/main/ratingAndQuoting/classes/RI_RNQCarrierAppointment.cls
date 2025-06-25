/**
 * @description Utility class for managing carrier appointment requests and statuses.
 * This class provides functionality to retrieve and process carrier appointment
 * information for rating and quoting operations.
 */
public class RI_RNQCarrierAppointment {
    /**
     * @description Retrieves carrier appointment request information for a list of carriers
     * in a specific quoting state. Processes existing appointments to determine the current
     * status and whether new appointment requests can be made.
     *
     * @param carrierAccountIds List of carrier account IDs to check appointment status for
     * @param quotingState The state where quoting is being performed (used for state-specific appointments)
     *
     * @return List<RI_RNQ_AppointmentRequestDto> List of DTOs containing carrier appointment
     *         information including carrier ID, appointment status, and request availability
     *
     * @example
     * List<String> carrierIds = new List<String>{'001234567890123', '001234567890124'};
     * List<RI_RNQ_AppointmentRequestDto> requests =
     *     RI_RNQCarrierAppointment.getCarrierAppointmentRequests(carrierIds, 'CA');
     */
    public static List<RI_RNQ_AppointmentRequestDto> getCarrierAppointmentRequests(
        List<String> carrierAccountIds,
        String quotingState
    ) {
        // Get the Employee Account Id for the logged-in user
        Id employeeAccountId = RI_RNQ_QueryHelper.getEmployeeAccountIdOfUser(UserInfo.getUserId());

        // Return empty list if no employee account is found for the current user
        if (employeeAccountId == null) {
            return new List<RI_RNQ_AppointmentRequestDto>();
        }

        // Initialize maps to track carrier statuses and request availability
        Map<String, String> carrierStatusMap = new Map<String, String>();
        Map<String, Boolean> carrierSetRequestMap = new Map<String, Boolean>();

        // Set default values for all carriers upfront
        // Default status is 'Request Now' with request capability enabled
        for (String carrierId : carrierAccountIds) {
            carrierStatusMap.put(carrierId, 'Request Now');
            carrierSetRequestMap.put(carrierId, true);
        }

        // Query existing appointments for the specified carriers, state, and employee
        List<Appointment__c> appointments = RI_RNQ_QueryHelper.getAppointments(
            carrierAccountIds,
            quotingState,
            employeeAccountId
        );

        // Process appointments to determine actual status for each carrier
        for (Appointment__c appointment : appointments) {
            String carrierId = appointment.Carrier__c;

            // Skip processing if carrier is already marked as 'Appointed'
            // (highest priority status - no further requests needed)
            if (carrierStatusMap.get(carrierId) == 'Appointed') {
                carrierSetRequestMap.put(carrierId, false);
                continue;
            }

            // Map the appointment status using the configuration mapping
            String mappedStatus = RI_RNQ_Config.APPOINTMENT_STATUS_MAPPING.get(
                appointment.Carrier_Appointment_Status__c
            );

            // Handle 'Appointed' status (highest priority)
            if (mappedStatus == 'Appointed') {
                carrierStatusMap.put(carrierId, 'Appointed');
                carrierSetRequestMap.put(carrierId, false); // No new requests needed
            }
            // Handle 'In Progress' status (medium priority - only if not already 'Appointed')
            else if (mappedStatus == 'In Progress' && carrierStatusMap.get(carrierId) != 'Appointed') {
                carrierStatusMap.put(carrierId, 'In Progress');
                carrierSetRequestMap.put(carrierId, false); // Request already in progress
            }
            // 'Request Now' status remains as default for other cases
        }

        // Create DTOs from the processed data
        List<RI_RNQ_AppointmentRequestDto> result = new List<RI_RNQ_AppointmentRequestDto>();
        for (String carrierId : carrierAccountIds) {
            RI_RNQ_AppointmentRequestDto dto = new RI_RNQ_AppointmentRequestDto();
            dto.carrierAccountId = carrierId;
            dto.appointmentStatus = carrierStatusMap.get(carrierId);
            dto.setRequest = carrierSetRequestMap.get(carrierId);
            result.add(dto);
        }

        return result;
    }
}
