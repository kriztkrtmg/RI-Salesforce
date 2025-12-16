/**
 * @description       : Service to create ESign Submissions
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 12-01-2025
 * @last modified by  : Arijeet
 **/
@SuppressWarnings('PMD.CyclomaticComplexity')
public without sharing class RI_DocuSealService {
    private static final String SLUG_HOST = 'https://docuseal.com/s/';
    private static final String DEFAULT_ROLE = 'Recipient';

    /**
     * @description Exception class for DocuSeal service
     */
    public class RI_DocuSealException extends Exception {
    }

    /**
     * @description Creates the submissions
     * @param submissionId The submission ID
     * @param templateName The template name
     * @param externalId The external ID
     * @param documentType The document type
     * @param submitters The submitters
     */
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
            Logger.debug('@@Submitters: ' + JSON.serialize(submitters));
            List<RI_DocuSealWebhookHandler.SubmissionDetails> submittersList = (List<RI_DocuSealWebhookHandler.SubmissionDetails>) JSON.deserialize(
                submitters,
                List<RI_DocuSealWebhookHandler.SubmissionDetails>.class
            );

            List<ESign_Submission__c> submissionsToInsert = new List<ESign_Submission__c>();

            for (RI_DocuSealWebhookHandler.SubmissionDetails submitter : submittersList) {
                submissionsToInsert.add(
                    createSubmissionRecord(submissionId, templateName, externalId, documentType, submitter)
                );
            }

            if (!submissionsToInsert.isEmpty()) {
                insertSubmissions(submissionsToInsert);
            }
        } catch (Exception e) {
            Logger.error('@@Error creating submissions: ' + e.getMessage());
            throw e;
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Creates a submission record
     * @param submissionId The submission ID
     * @param templateName The template name
     * @param externalId The external ID
     * @param documentType The document type
     * @param submitter The submitter details
     * @return ESign_Submission__c The submission record
     */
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
        newSubmission.Role__c = submitter.role != null ? submitter.role : DEFAULT_ROLE;
        newSubmission.Status__c = submitter.status;
        newSubmission.Sent_At__c = submitter.sent_at;
        newSubmission.Submission_URL__c = SLUG_HOST + submitter.slug;
        newSubmission.Template_Name__c = templateName;

        return newSubmission;
    }

    /**
     * @description Sets the linked object on the submission record
     * @param submission The submission record
     * @param externalId The external ID
     * @param templateName The template name
     */
    private static void setLinkedObject(ESign_Submission__c submission, String externalId, String templateName) {
        String objectPrefix = externalId.left(3);

        if (objectPrefix == '001' || templateName == 'FDD' || templateName == 'NDA') {
            submission.Linked_Account__c = externalId;
        } else if (objectPrefix == 'a0W' || templateName == 'Agent Fee Consent Form') {
            submission.Linked_Policy__c = externalId;
        }
    }

    /**
     * @description Inserts the submissions
     * @param submissions The submissions to insert
     */
    private static void insertSubmissions(List<ESign_Submission__c> submissions) {
        if (!Schema.sObjectType.ESign_Submission__c.isCreateable()) {
            String error = 'Insufficient permissions to create records in ESign_Submission__c';
            Logger.error('@@' + error);
            Logger.saveLog();
            throw new RI_DocuSealException(error);
        }
        insert submissions;
    }

    /**
     * @description Updates the submission status
     * @param submissionId The submission ID
     * @param status The status
     */
    @AuraEnabled
    public static void updateSubmissionStatus(String submissionId, String status) {
        try {
            updateSubmissionStatus(submissionId, new Map<String, Object>{ 'Status__c' => status });
        } catch (Exception e) {
            Logger.error('Error updating submission status: ' + e.getMessage());
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Updates the submission status
     * @param submissionId The submission ID
     * @param fieldsToUpdate The fields to update
     */
    private static void updateSubmissionStatus(String submissionId, Map<String, Object> fieldsToUpdate) {
        if (!Schema.sObjectType.ESign_Submission__c.isUpdateable()) {
            String error = 'Insufficient permissions to update records in ESign_Submission__c';
            Logger.error('@@' + error);
            Logger.saveLog();
        }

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

        ESign_Submission__c submission = submissions[0];
        for (String field : fieldsToUpdate.keySet()) {
            submission.put(field, fieldsToUpdate.get(field));
        }
        update submission;
    }

    /**
     * @description Gets field mappings for the given parent object type from Document_Mapper__c
     * @param parentObjectType The parent object type
     * @return Map<String, String> Document type (Document_Label__c) to field name (Parent_Field_API_Name__c) mappings
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<String, String> getFieldMappings(String parentObjectType) {
        Map<String, String> fieldMappings = new Map<String, String>();

        try {
            // Query Document_Mapper__c records for the given object type
            List<Document_Mapper__c> mappers = RI_DocumentMapperSelector.getBySObjectType(parentObjectType);

            // Build map of Document_Label__c -> Parent_Field_API_Name__c
            // Only include records that have both Document_Label__c and Parent_Field_API_Name__c populated
            for (Document_Mapper__c mapper : mappers) {
                if (String.isNotBlank(mapper.Document_Label__c) &&
                    String.isNotBlank(mapper.Parent_Field_API_Name__c)) {
                    fieldMappings.put(mapper.Document_Label__c, mapper.Parent_Field_API_Name__c);
                }
            }

            if (fieldMappings.isEmpty()) {
                Logger.debug('@@No field mappings found for parent object type: ' + parentObjectType);
            } else {
                Logger.debug('@@Found ' + fieldMappings.size() + ' field mappings for ' + parentObjectType);
            }
        } catch (Exception e) {
            Logger.error('@@Error querying Document_Mapper__c for field mappings: ' + e.getMessage());
        }

        return fieldMappings;
    }

    /**
     * @description Queries the parent record based on object type
     * @param parentRecordId The parent record ID
     * @param parentObjectType The parent object type
     * @return SObject The parent record
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static SObject queryParentRecord(String parentRecordId, String parentObjectType) {
        if (parentObjectType == 'VRNA__Policy__c') {
            return [SELECT Id FROM VRNA__Policy__c WHERE Id = :parentRecordId LIMIT 1];
        }
        // TODO when we revamp the document mapper, this needs to be enabled as we can have configuration
        // to update Account's fields too that are not Policy related.
        // Commenting out for now as there is no update needed for Account level documents
        // else if (parentObjectType == 'Account') {
        //     return [SELECT Id FROM Account WHERE Id = :parentRecordId LIMIT 1];
        // }
        else {
            Logger.error('@@Unsupported parent object type for query: ' + parentObjectType);
            return null;
        }
    }

    /**
     * @description Updates a field on the parent record
     * @param parentRecordId The parent record ID
     * @param parentObjectType The parent object type
     * @param fieldApiName The field API name to update
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void updateParentRecordField(String parentRecordId, String parentObjectType, String fieldApiName) {
        try {
            SObject parentRecord = queryParentRecord(parentRecordId, parentObjectType);

            if (parentRecord == null) {
                Logger.debug('@@Parent record not found or unsupported object type: ' + parentObjectType);
                return;
            }

            parentRecord.put(fieldApiName, 'Yes');
            update parentRecord;
            Logger.debug('@@Updated ' + parentObjectType + ' field ' + fieldApiName + ' for record: ' + parentRecordId);

        } catch (Exception e) {
            Logger.error('@@Error updating parent record field: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Updates parent record fields when document is completed
     * @param documentType The document type
     * @param parentId The parent record ID (Policy or Account)
     * @param parentObjectType The parent object type (VRNA__Policy__c or Account)
     */
    public static void updateParentRecordOnDocumentCompletion(String documentType, String parentId, String parentObjectType) {
        try {
            if (String.isBlank(documentType) || String.isBlank(parentId) || String.isBlank(parentObjectType)) {
                Logger.debug('@@Missing required parameters: documentType=' + documentType
                    + ', parentId=' + parentId
                    + ', parentObjectType=' + parentObjectType);
                return;
            }

            // Map document type to field name
            String fieldName = getFieldMappings(parentObjectType).get(documentType);

            if (String.isBlank(fieldName)) {
                Logger.debug('@@No field mapping found for document type: ' + documentType + ' on ' + parentObjectType);
                return;
            }

            // Update parent record field
            updateParentRecordField(parentId, parentObjectType, fieldName);

        } catch (Exception e) {
            Logger.error('@@Error updating parent record on document completion: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}
