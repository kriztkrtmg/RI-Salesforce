/**
 * @description Validates the service request DTO.
 */
public with sharing class RI_ServiceRequestValidation {
    /**
     * @description Validates required fields in the request DTO.
     *
     * @param requestDto The DTO to validate
     * @throws HandledException if associatedId or serviceType is missing
     */
    public static void validateRequest(RI_ServiceRequestDto requestDto) {
        if (String.isBlank(requestDto.associatedId)) {
            throw new HandledException('Associated ID is required');
        }

        if (String.isBlank(requestDto.serviceType)) {
            throw new HandledException('Service Type is required');
        }
    }
}
