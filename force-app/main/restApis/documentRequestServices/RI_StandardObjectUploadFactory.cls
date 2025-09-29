/**
 * @description       : Service class for handling document upload operations
 * @author            : Binod
 * @group             :
 * @last modified on  : 12-18-2024
 **/
@SuppressWarnings('PMD.EagerlyLoadedDescribeSObjectResult')
public with sharing class RI_StandardObjectUploadFactory {
    /**
     * @description The describe cache.
     */
    static Map<Schema.SObjectType, Schema.DescribeSObjectResult> describeCache = new Map<Schema.SObjectType, Schema.DescribeSObjectResult>();

    /**
     * @description Creates an upload request for the account.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createAccountUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access the Account object');
        }

        Account account = RI_AccountHelper.getAccountByAccountId(requestBody.parentId);
        if (account != null) {
            String finalNotes = String.isNotBlank(requestBody.notes)
                ? requestBody.notes
                : 'Document Name: ' + requestBody.attachmentLabel + ' for account: ' + account.Name;

            return new RI_VDocUploadFileRequest.Builder()
                .withAccountId(requestBody.parentId)
                .withAccountName(account.Name)
                .withUserId(user.Id)
                .withAddWho(user.FirstName + ' ' + user.LastName)
                .withFileType(requestBody.attachmentType)
                .withFileDesc(account.Name + '-' + requestBody.documentTypeLabel)
                .withFileCode(requestBody.documentTypeCode)
                .withFileName(requestBody.attachmentLabel)
                .withFile(requestBody.attachmentBlob)
                .withNotes(finalNotes)
                .withCabinetId('Policy')
                .build();
        } else {
            setErrorResponse('Account not found with ID: ' + requestBody.parentId);
            return null;
        }
    }

    /**
     * @description Creates an upload request for the task.
     * @param requestBody The request body.
     * @param user The user.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createTaskUploadRequest(
        RI_IncomingDocumentUploadRequest requestBody,
        User user
    ) {
        List<Task> tasks = RI_TaskSelector.getTaskById(requestBody.parentId);
        if (tasks == null || tasks.isEmpty()) {
            setErrorResponse('Task not found with ID: ' + requestBody.parentId);
            return null;
        }

        Task selectedTask = tasks[0];
        Id relatedId = selectedTask.WhatId;
        Id taskId = requestBody.parentId;

        Schema.SObjectType sObjectType = relatedId.getSObjectType();
        String objectApiName = getObjectApiName(sObjectType);

        RI_VDocUploadFileRequest uploadRequest = new RI_VDocUploadFileRequest();
        requestBody.parentId = relatedId;
        switch on objectApiName {
            when 'Account' {
                uploadRequest = createAccountUploadRequest(requestBody, user);
            }
            when 'VRNA__Policy__c' {
                uploadRequest = RI_CustomObjectUploadFactory.createPolicyUploadRequest(requestBody, user);
            }
            when 'VRNA__Claims__c' {
                uploadRequest = RI_CustomObjectUploadFactory.createClaimUploadRequest(requestBody, user);
            }
            when 'Proposed_Carrier__c' {
                uploadRequest = RI_CustomObjectUploadFactory.createProposedCarrierUploadRequest(requestBody, user);
            }
            when 'Task' {
                uploadRequest = createTaskUploadRequest(requestBody, user);
            }
            when 'Agency__c' {
                uploadRequest = RI_CustomObjectUploadFactory.createAgencyUploadRequest(requestBody, user);
            }
            when 'RI_Notes__c' {
                uploadRequest = RI_CustomObjectUploadFactory.createNoteUploadRequest(requestBody, user);
            }
            when else {
                setErrorResponse('Unsupported object type: ' + objectApiName + ' for Task ID: ' + requestBody.parentId);
                return null;
            }
        }
        if (uploadRequest == null) {
            setErrorResponse('Unsupported object type: ' + objectApiName + ' for Task ID: ' + requestBody.parentId);
        }
        uploadRequest.taskId = taskId;
        return uploadRequest;
    }

    /**
     * @description Gets the object API name.
     * @param sObjectType The object type.
     * @return The object API name.
     */
    private static String getObjectApiName(Schema.SObjectType sObjectType) {
        if (!describeCache.containsKey(sObjectType)) {
            describeCache.put(sObjectType, sObjectType.getDescribe());
        }
        return describeCache.get(sObjectType).getName();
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
