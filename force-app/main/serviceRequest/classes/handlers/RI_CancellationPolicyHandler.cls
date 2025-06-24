public class RI_CancellationPolicyHandler extends RI_ServiceRequestHandler {
    // Additional validation for cancellation policy
    protected override void validateRequest(RI_ServiceRequestDto requestDto) {
        super.validateRequest(requestDto);

        // TODO: Add specific validations for cancellation if necessary
    }

    // Populate only cancellation-specific fields
    protected override void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
        // Only set cancellation fields - ignore any other fields in the request
        task.Cancellation_Reason__c = requestDto.cancellationReason;
        task.Cancellation_Date__c = requestDto.cancellationDate;
    }
}
