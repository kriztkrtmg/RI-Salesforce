/**
 * @description       : Service to create ESign Submissions
 * @author            : Arijeet
 * @last modified on  : 01-13-2025
**/
public with sharing class RI_DocuSealService {

    public class RI_DocuSealException extends Exception {}

    private static final String SLUG_HOST = 'https://docuseal.com/s/';
    private static final String DEFAULT_ROLE = 'Recipient';
    
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static void createSubmissions(
        String submissionId,
        String templateName,
        String externalId,
        String documentType,
        String submitters
    ) {
        try {

            System.debug('@@Submitters: ' + JSON.serialize(submitters));
            List<RI_DocuSealWebhookHandler.SubmissionDetails> submittersList = 
            (List<RI_DocuSealWebhookHandler.SubmissionDetails>)JSON.deserialize(
                submitters,
                List<RI_DocuSealWebhookHandler.SubmissionDetails>.class
            );

            List<ESign_Submission__c> submissionsToInsert = new List<ESign_Submission__c>();

            for (RI_DocuSealWebhookHandler.SubmissionDetails submitter : submittersList) {
                submissionsToInsert.add(
                    createSubmissionRecord(
                        submissionId,
                        templateName,
                        externalId,
                        documentType,
                        submitter
                    )
                );
            }

            if (!submissionsToInsert.isEmpty()) {
                insertSubmissions(submissionsToInsert);
            }
        } catch (Exception e) {
            Logger.error('@@Error creating submissions: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static ESign_Submission__c createSubmissionRecord(
        String submissionId,
        String templateName,
        String externalId,
        String documentType,
        RI_DocuSealWebhookHandler.SubmissionDetails submitter
    ) {
        ESign_Submission__c newSubmission = new ESign_Submission__c();
        
        setLinkedObject(newSubmission, externalId, templateName);
        
        newSubmission.Submission_ID__c = submissionId;
        newSubmission.Recipient_Name__c = submitter.name;
        newSubmission.Recipient_Email__c = submitter.email;
        newSubmission.Recipient_Phone__c = submitter.phone;
        newSubmission.Document_Type__c = documentType;
        newSubmission.Role__c = submitter.role != null ? submitter.role: DEFAULT_ROLE;
        newSubmission.Status__c = submitter.status;
        newSubmission.Sent_At__c = submitter.sent_at;
        newSubmission.Submission_URL__c = SLUG_HOST + submitter.slug;
        newSubmission.Template_Name__c = templateName;

        return newSubmission;
    }

    private static void setLinkedObject(
        ESign_Submission__c submission,
        String externalId,
        String templateName
    ) {
        String objectPrefix = externalId.left(3);

        if (objectPrefix == '001' || templateName == 'FDD' || templateName == 'NDA') {
            submission.Linked_Account__c = externalId;
        }
        else if (objectPrefix == 'a0W' || templateName == 'Agent Fee Consent Form') {
            submission.Linked_Policy__c = externalId;
        }
    }

    private static void insertSubmissions(List<ESign_Submission__c> submissions) {
        if (!Schema.sObjectType.ESign_Submission__c.isCreateable()) {
            String error = 'Insufficient permissions to create records in ESign_Submission__c';
            Logger.error('@@' + error);
            Logger.saveLog();
            throw new RI_DocuSealException(error);
        }        
        insert submissions;
    }

    @AuraEnabled
    public static void updateSubmissionViewed(
        String submissionId,
        DateTime openedAt,
        String status
    ) {
        try {
            updateSubmissionStatus(submissionId, new Map<String, Object>{
                'Opened_At__c' => openedAt,
                'Status__c' => status
            });
        } catch (Exception e) {
            Logger.error('Error updating submission viewed status: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    @AuraEnabled
    public static void updateSubmissionStatus(
        String submissionId,
        String status
    ) {
        try {
            updateSubmissionStatus(submissionId, new Map<String, Object>{
                'Status__c' => status
            });
        } catch (Exception e) {
            Logger.error('Error updating submission status: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    @AuraEnabled
    public static void updateSubmissionCompletion(
        String submissionId,
        String status,
        DateTime completedAt,
        DateTime declinedAt
    ) {
        try {
            Map<String, Object> fieldsToUpdate = new Map<String, Object>{
                'Status__c' => status,
                'Completed_At__c' => completedAt
            };
            
            if (status == 'declined') {
                fieldsToUpdate.put('Declined_At__c', declinedAt);
            }
            
            updateSubmissionStatus(submissionId, fieldsToUpdate);

            // If status is completed, handle document attachment
            if (status == 'completed') {
                handleCompletedSubmissionDocuments(submissionId);
            }
        } catch (Exception e) {
            Logger.error('Error updating submission completion: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    private static void updateSubmissionStatus(
        String submissionId, 
        Map<String, Object> fieldsToUpdate
    ) {
        List<ESign_Submission__c> submissions = [
            SELECT Id, Linked_Policy__c, Linked_Account__c
            FROM ESign_Submission__c
            WHERE Submission_ID__c = :submissionId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        if (submissions.isEmpty()) {
            String error = 'No submission found with ID: ' + submissionId;
            Logger.error(error);
            Logger.saveLog();
            throw new RI_DocuSealException(error);
        }

        if (!Schema.sObjectType.ESign_Submission__c.isUpdateable()) {
            String error = 'Insufficient permissions to update ESign_Submission__c';
            Logger.error(error);
            Logger.saveLog();
            throw new RI_DocuSealException(error);
        }

        ESign_Submission__c submission = submissions[0];
        for (String field : fieldsToUpdate.keySet()) {
            submission.put(field, fieldsToUpdate.get(field));
        }

        update submission;
    }

    private static void handleCompletedSubmissionDocuments(String submissionId) {
        try {            
            List<ESign_Submission__c> submissions = [
                SELECT Id, Linked_Policy__c, Linked_Account__c, Template_Name__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = :submissionId
                LIMIT 1
            ];

            if (submissions.isEmpty()) {
                throw new RI_DocuSealException('No submission found for document processing');
            }

            ESign_Submission__c submission = submissions[0];

            // TODO: Implement these methods in future
            // 2. Download document from DocuSeal
            // Blob documentBlob = RI_DocuSealHelper.downloadDocument(submissionId);

            // 3. Create ContentVersion
            // ContentVersion cv = createContentVersion(documentBlob, submission);

            // 4. Link document to the appropriate object
            // linkDocumentToObject(cv.Id, submission);        

        } catch (Exception e) {
            Logger.error('@@Error processing completed submission documents: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }
}