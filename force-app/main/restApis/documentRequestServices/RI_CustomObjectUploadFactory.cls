/**
 * @description       : Service class for handling document upload operations
 * @author            : Binod
 * @group             :
 * @last modified on  : 06-12-2025
 **/
public with sharing class RI_CustomObjectUploadFactory {
    /**
     * @description Creates an upload request for the policy.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createPolicyUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(requestBody.parentId);
        if (policies != null && !policies.isEmpty()) {
            VRNA__Policy__c policy = policies[0];
            Account account = RI_AccountHelper.getAccountByAccountId(policy.VRNA__Account__c);
            if (account != null) {
                String finalNotes = String.isNotBlank(requestBody.notes)
                    ? requestBody.notes
                    : 'Document Name: ' + requestBody.attachmentLabel + ' for policy: ' + policy.Name;

                String effectiveDate = policy.VRNA__Effective_Date__c != null
                    ? '-' + RI_Utils.convertDateAndTimeToDate((DateTime) policy.VRNA__Effective_Date__c, 'MMM dd yyyy')
                    : '';

                return new RI_VDocUploadFileRequest.Builder()
                    .withAccountId(account.Id)
                    .withAccountName(account.Name)
                    .withUserId(user.Id)
                    .withAddWho(user.FirstName + ' ' + user.LastName)
                    .withFileType(requestBody.attachmentType)
                    .withFileDesc(account.Name + '-' + requestBody.documentTypeLabel + effectiveDate)
                    .withFileCode(requestBody.documentTypeCode)
                    .withFileName(requestBody.attachmentLabel)
                    .withFile(requestBody.attachmentBlob)
                    .withPolicyId(policy.Id)
                    .withPolicyName(policy.Name)
                    .withNotes(finalNotes)
                    .withCabinetId('Policy')
                    .build();
            } else {
                setErrorResponse('Account not found for policy with ID: ' + requestBody.parentId);
                return null;
            }
        } else {
            setErrorResponse('Policy not found with ID: ' + requestBody.parentId);
            return null;
        }
    }

    /**
     * @description Creates an upload request for the claim.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createClaimUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        List<VRNA__Claims__c> claims = RI_ClaimSelector.getClaimById(requestBody.parentId);
        if (claims == null || claims.isEmpty()) {
            setErrorResponse('Claim not found with ID: ' + requestBody.parentId);
            return null;
        }

        VRNA__Claims__c claim = claims[0];

        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(claim.VRNA__Policy__c);
        if (policies == null || policies.isEmpty()) {
            setErrorResponse('Policy not found with ID: ' + claim.VRNA__Policy__c);
            return null;
        }

        VRNA__Policy__c policy = policies[0];

        // Format effective date if available
        String effectiveDate = '';
        if (policy.VRNA__Effective_Date__c != null) {
            effectiveDate =
                '-' + RI_Utils.convertDateAndTimeToDate((DateTime) policy.VRNA__Effective_Date__c, 'MMM dd yyyy');
        }

        Account account = RI_AccountHelper.getAccountByAccountId(policy.VRNA__Account__c);
        if (account == null) {
            setErrorResponse('Account not found for policy with ID: ' + policy.Id);
            return null;
        }

        String finalNotes = String.isNotBlank(requestBody.notes)
            ? requestBody.notes
            : 'Document Name: ' + requestBody.attachmentLabel + ' for Claim: ' + claim.Name;

        return new RI_VDocUploadFileRequest.Builder()
            .withAccountId(account.Id)
            .withAccountName(account.Name)
            .withUserId(user.Id)
            .withAddWho((user.FirstName + ' ' + user.LastName).trim())
            .withFileType(requestBody.attachmentType)
            .withFileDesc(policy.VRNA__Policy_Type__c + '-' + requestBody.documentTypeLabel + effectiveDate)
            .withFileCode(requestBody.documentTypeCode)
            .withFileName(requestBody.attachmentLabel)
            .withFile(requestBody.attachmentBlob)
            .withPolicyId(policy.Id)
            .withPolicyName(policy.Name)
            .withClaimId(claim.Id)
            .withDocOutreachId(requestBody.documentRequestId)
            .withNotes(finalNotes)
            .withCabinetId('Policy')
            .build();
    }

    /**
     * @description Creates an upload request for the proposed carrier.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createProposedCarrierUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access the Proposed_Carrier__c object');
        }

        Proposed_Carrier__c proposedCarrier = [
            SELECT
                Id,
                Name,
                Carrier_Name__c,
                Policy__c,
                Policy__r.Name,
                Policy__r.VRNA__Account__c,
                Policy__r.VRNA__Account__r.Name
            FROM Proposed_Carrier__c
            WHERE Id = :requestBody.parentId
            LIMIT 1
        ];

        if (proposedCarrier == null) {
            return null;
        }

        String finalNotes = String.isNotBlank(requestBody.notes)
            ? requestBody.notes
            : 'Document Name: ' + requestBody.attachmentLabel;

        return new RI_VDocUploadFileRequest.Builder()
            .withAccountId(proposedCarrier.Policy__r.VRNA__Account__c)
            .withAccountName(proposedCarrier.Policy__r.VRNA__Account__r.Name)
            .withUserId(user.Id)
            .withAddWho(user.FirstName + ' ' + user.LastName)
            .withFileType(requestBody.attachmentType)
            .withFileDesc(
                proposedCarrier.Name + '-' + proposedCarrier.Carrier_Name__c + '-' + requestBody.documentTypeLabel
            )
            .withFileCode(requestBody.documentTypeCode)
            .withFileName(requestBody.attachmentLabel)
            .withFile(requestBody.attachmentBlob)
            .withPolicyId(proposedCarrier.Policy__c)
            .withPolicyName(proposedCarrier.Policy__r.Name)
            .withProposedCarrierId(requestBody.parentId)
            .withNotes(finalNotes)
            .withCabinetId('Policy')
            .build();
    }

    /**
     * @description Creates an upload request for the agency.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createAgencyUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        try {
            if (!Schema.sObjectType.Agency__c.isAccessible()) {
                throw new AuraHandledException('You do not have permission to access the Agency__c object');
            }

            Agency__c agency = [
                SELECT Id, Name
                FROM Agency__c
                WHERE Id = :requestBody.parentId
                LIMIT 1
            ];

            String finalNotes = String.isNotBlank(requestBody.notes)
                ? requestBody.notes
                : 'Document Name: ' +
                  (String.isNotBlank(requestBody.attachmentLabel) ? requestBody.attachmentLabel : 'Untitled Document');

            return new RI_VDocUploadFileRequest.Builder()
                .withAccountId(agency.Id)
                .withAccountName(agency.Name)
                .withUserId(user.Id)
                .withAddWho((user.FirstName + ' ' + user.LastName).trim())
                .withFileType(requestBody.attachmentType)
                .withFileDesc(agency.Name + '-' + requestBody.documentTypeLabel)
                .withFileCode(requestBody.documentTypeCode)
                .withFileName(requestBody.attachmentLabel)
                .withFile(requestBody.attachmentBlob)
                .withAgencyId(requestBody.parentId)
                .withNotes(finalNotes)
                .withCabinetId('Policy')
                .build();
        } catch (Exception e) {
            setErrorResponse('Error creating agency upload request: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Creates an upload request for the note.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createNoteUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        if (!Schema.sObjectType.RI_Notes__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access the RI_Notes__c object');
        }
        RI_Notes__c note = [
            SELECT
                Id,
                Name,
                Account__c,
                Account__r.Name,
                Policy__c,
                Policy__r.Name,
                Task__c,
                Contact__c,
                Content__c,
                Contact__r.Name
            FROM RI_Notes__c
            WHERE Id = :requestBody.parentId
            LIMIT 1
        ];
        if (note == null) {
            setErrorResponse('Note not found with ID: ' + requestBody.parentId);
            return null;
        }
        return new RI_VDocUploadFileRequest.Builder()
            .withAccountId(note.Account__c)
            .withAccountName(note.Account__r.Name)
            .withPolicyId(note.Policy__c)
            .withPolicyName(note.Policy__r.Name)
            .withTaskId(note.Task__c)
            .withContactId(note.Contact__c)
            .withUserId(user.Id)
            .withAddWho((user.FirstName + ' ' + user.LastName).trim())
            .withFileType(requestBody.attachmentType)
            .withFileDesc(note.Name + '-' + requestBody.documentTypeLabel)
            .withFileCode(requestBody.documentTypeCode)
            .withFileName(requestBody.attachmentLabel)
            .withFile(requestBody.attachmentBlob)
            .withNoteId(requestBody.parentId)
            .withNotes(
                note.Content__c != null &&
                    note.Content__c != ''
                    ? note.Content__c.replaceAll('<[^>]+>', ' ').trim()
                    : ''
            )
            .withCabinetId('Policy')
            .build();
    }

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
        System.debug('requestBody: ' + requestBody);
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException(
                'You do not have permission to access the Underwriting_Submission__c object'
            );
        }

        Underwriting_Submission__c underwritingSubmission = [
            SELECT Id, Name, Account__c, Account__r.Name, Policy__c, Policy__r.Name
            FROM Underwriting_Submission__c
            WHERE Id = :requestBody.parentId
            LIMIT 1
        ];

        if (underwritingSubmission == null) {
            setErrorResponse('Underwriting Submission not found with ID: ' + requestBody.parentId);
            return null;
        }

        String finalNotes = String.isEmpty(requestBody.notes)
            ? 'Document Name: ' +
              (String.isEmpty(requestBody.attachmentLabel) ? 'Untitled Document' : requestBody.attachmentLabel)
            : requestBody.notes;

        // Always use the underwriting submission ID as the record ID

        return new RI_VDocUploadFileRequest.Builder()
            .withAccountId(
                requestBody.shareWithAgent != null && requestBody.shareWithAgent
                    ? underwritingSubmission.Account__c
                    : null
            )
            .withAccountName(underwritingSubmission.Account__r.Name)
            .withPolicyId(
                requestBody.shareWithAgent != null && requestBody.shareWithAgent
                    ? underwritingSubmission.Policy__c
                    : null
            ) // Use underwriting submission ID
            .withPolicyName(
                requestBody.shareWithAgent != null && requestBody.shareWithAgent
                    ? underwritingSubmission.Policy__r.Name
                    : null
            )
            .withUserId(user.Id)
            .withAddWho((user.FirstName + ' ' + user.LastName).trim())
            .withFileType(requestBody.attachmentType)
            .withFileDesc(underwritingSubmission.Name + ' - ' + requestBody.documentTypeLabel)
            .withFileCode(requestBody.documentTypeCode)
            .withFileName(requestBody.attachmentLabel)
            .withFile(requestBody.attachmentBlob)
            .withNotes(finalNotes)
            .withCabinetId('Policy')
            .withUnderwritingSubmissionId(requestBody.parentId) // Add data13 with the underwriting submission ID
            .build();
    }

    /**
     * @description Sets the error response.
     * @param errorMessage The error message.
     */
    public static void setErrorResponse(String errorMessage) {
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
        resp.setMessage('File upload failed');
        resp.setData(new Map<String, String>{ 'reason' => errorMessage });
        Logger.error(errorMessage);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
