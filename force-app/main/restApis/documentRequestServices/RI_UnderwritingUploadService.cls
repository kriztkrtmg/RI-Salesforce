/**
 * @description Service class for handling underwriting submission document upload operations for RI_CustomObjectUploadFactory.cls  

 * @author Sumee
 * @group Document Upload Services
 * @last modified on 22-09-2025
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_UnderwritingUploadService {
    /**
     * @description Creates an upload request for the underwriting submission.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createUnderwritingSubmissionUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        Logger.debug('requestBody: ' + requestBody);
        validateAccess();

        Underwriting_Submission__c underwritingSubmission = getUnderwritingSubmission(requestBody.parentId);
        if (underwritingSubmission == null) {
            return null;
        }

        String finalNotes = buildFinalNotes(requestBody);
        Boolean shouldShareWithAgent = shouldShareWithAgent(requestBody);

        return buildUploadRequest(underwritingSubmission, requestBody, user, finalNotes, shouldShareWithAgent);
    }

    /**
     * @description Validates access to Underwriting_Submission__c object
     */
    private static void validateAccess() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException(
                'You do not have permission to access the Underwriting_Submission__c object'
            );
        }
    }

    /**
     * @description Retrieves the underwriting submission record
     * @param parentId The parent ID
     * @return The underwriting submission record or null if not found
     */
    private static Underwriting_Submission__c getUnderwritingSubmission(String parentId) {
        Underwriting_Submission__c underwritingSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            WHERE Id = :parentId
            LIMIT 1
        ];

        if (underwritingSubmission == null) {
            RI_CustomObjectUploadFactory.setErrorResponse('Underwriting Submission not found with ID: ' + parentId);
        }

        return underwritingSubmission;
    }

    /**
     * @description Builds the final notes string
     * @param requestBody The request body
     * @return The final notes string
     */
    private static String buildFinalNotes(RI_IncomingDocumentUploadRequest requestBody) {
        if (String.isNotEmpty(requestBody.notes)) {
            return requestBody.notes;
        }

        String documentName = String.isNotEmpty(requestBody.attachmentLabel)
            ? requestBody.attachmentLabel
            : 'Untitled Document';
        return 'Document Name: ' + documentName;
    }

    /**
     * @description Determines if document should be shared with agent
     * @param requestBody The request body
     * @return True if should share with agent
     */
    private static Boolean shouldShareWithAgent(RI_IncomingDocumentUploadRequest requestBody) {
        return requestBody.shareWithAgent != null && requestBody.shareWithAgent;
    }

    /**
     * @description Builds the upload request using the builder pattern
     * @param underwritingSubmission The underwriting submission record
     * @param requestBody The request body
     * @param user The user
     * @param finalNotes The final notes
     * @param shouldShareWithAgent Whether to share with agent
     * @return The built upload request
     */
    private static RI_VDocUploadFileRequest buildUploadRequest(
        Underwriting_Submission__c underwritingSubmission,
        RI_IncomingDocumentUploadRequest requestBody,
        User user,
        String finalNotes,
        Boolean shouldShareWithAgent
    ) {
        RI_VDocUploadFileRequest.Builder builder = new RI_VDocUploadFileRequest.Builder()
            .withAccountId(underwritingSubmission.Account__c)
            .withAccountName(underwritingSubmission.Account__r.Name)
            .withUserId(user.Id)
            .withAddWho((user.FirstName + ' ' + user.LastName).trim())
            .withFileType(requestBody.attachmentType)
            .withFileDesc(underwritingSubmission.Name + ' - ' + requestBody.documentTypeLabel)
            .withFileCode(requestBody.documentTypeCode)
            .withFileName(requestBody.attachmentLabel)
            .withFile(requestBody.attachmentBlob)
            .withNotes(finalNotes)
            .withCabinetId('Policy')
            .withUnderwritingSubmissionId(requestBody.parentId);

        // If noteId is provided, also link the document to the note
        if (String.isNotBlank(requestBody.noteId)) {
            builder.withNoteId(requestBody.noteId);
        }

        if (shouldShareWithAgent) {
            builder.withPolicyId(underwritingSubmission.Policy__c)
                .withPolicyName(underwritingSubmission.Policy__r.Name);
        }

        return builder.build();
    }
}
