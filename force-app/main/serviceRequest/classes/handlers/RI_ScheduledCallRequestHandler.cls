/**
 * @description Handler class for processing 'Scheduled a Call' service requests.
 */
public with sharing class RI_ScheduledCallRequestHandler extends RI_ServiceRequestHandler {
    protected override void validateRequest(RI_ServiceRequestDto requestDto) {
        super.validateRequest(requestDto);
        if (requestDto.preferredContactDate == null) {
            throw new HandledException('Preferred Contact Date is required for Scheduled a Call service type');
        }
        if (requestDto.assignedTo == null) {
            throw new HandledException('Assigned To is required for Scheduled a Call service type');
        }
    }

    protected override void populateTypeSpecificFields(Task task, RI_ServiceRequestDto requestDto) {
        task.ActivityDate = requestDto.preferredContactDate;
    }

    protected override Id determineOwner(
        RI_ServiceRequestDto requestDto,
        RI_ServiceRequestEntityManager.SFEntityRecord entityRecord,
        RI_ServiceRequestAssignmentHelper assignmentInfo
    ) {
        if (requestDto.assignedTo != null) {
            return requestDto.assignedTo;
        }
        return null;
    }
}
