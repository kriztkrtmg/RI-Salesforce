/**
 * @description Service class for Document_Item__c tracking
 *              Provides methods to create and update document item records
 * @author Arijeet
 * @group Document Management
 * @last modified on 10-26-2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ApexCRUDViolation, PMD.CyclomaticComplexity, PMD.ApexSOQLInjection')
public with sharing class RI_DocumentItemService {

    /**
     * @description Wrapper class for document item creation request
     */
    public class DocumentItemRequest {
        @AuraEnabled public Id mapperId;              // Optional - for audit trail
        @AuraEnabled public String documentType;      // Required - document name
        @AuraEnabled public String vdocsGenCode;      // Required - e.g., 'ACORD125', 'OTH'
        @AuraEnabled public String description;       // Optional
        @AuraEnabled public Boolean isInternal;       // Required
        @AuraEnabled public Boolean needsESign;       // Required
        @AuraEnabled public String parentFieldApiName; // Optional - field to update on parent
        @AuraEnabled public Boolean isRequired;       // Required
    }

    /**
     * @description Create Document_Item__c records from document requests
     * @param parentId ID of the parent record (Policy, Account, or Submission)
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @param requests List of DocumentItemRequest objects with document details
     * @param source Source of the request (e.g., 'Agent - Manual', 'E-Sign', 'Customer Request')
     * @return List of created Document_Item__c records
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<Document_Item__c> createDocumentItems(
        Id parentId,
        String parentType,
        List<DocumentItemRequest> requests,
        String source
    ) {
        if (parentType != 'Policy' && parentType != 'Account' && parentType != 'Submission') {
            throw new AuraHandledException('Invalid parent type: ' + parentType);
        }

        try {
            Logger.debug('@@Creating document items for parent: ' + parentId + ', type: ' + parentType);

            List<Document_Item__c> itemsToInsert = new List<Document_Item__c>();

            for (DocumentItemRequest req : requests) {
                Document_Item__c item = new Document_Item__c();

                // Set polymorphic parent reference
                item.Parent_Record_Id__c = String.valueOf(parentId);
                item.Parent_Object_Type__c = parentType;

                // Set fields from request
                item.Document_Type__c = req.documentType;
                item.VDocs_GenCode__c = req.vdocsGenCode;
                item.Document_Description__c = req.description;
                item.Is_Internal__c = req.isInternal;
                item.Needs_ESign__c = req.needsESign;
                item.Is_Required__c = req.isRequired;
                item.Parent_Field_API_Name__c = req.parentFieldApiName;

                // Always set initial status to Pending to avoid validation rule issues
                // Status will be updated to 'E-Sign Requested' or 'Requested' when actually processed
                item.Status__c = 'Pending';

                item.Source__c = source;
                item.Request_Date__c = DateTime.now();
                item.Requested_By__c = UserInfo.getUserId();

                itemsToInsert.add(item);
            }

            if (!itemsToInsert.isEmpty()) {
                insert itemsToInsert;
                Logger.debug('@@Created ' + itemsToInsert.size() + ' document items');
            }

            return itemsToInsert;

        } catch (Exception e) {
            Logger.error('@@Error creating document items: ' + e.getMessage());
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
            Logger.saveLog();
            throw new AuraHandledException('Failed to create document items: ' + e.getMessage());
        }
    }

    /**
     * @description Helper method to create requests from Document_Mapper__c IDs
     * @param mapperIds List of Document_Mapper__c record IDs
     * @return List of DocumentItemRequest objects
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<DocumentItemRequest> createRequestsFromMappers(List<Id> mapperIds) {
        List<Document_Mapper__c> mappers = [
            SELECT Id, Document_Label__c, VDocs_GenCode__c, Description__c,
                Customer_Facing__c, Esign_Requested__c,
                Parent_Field_API_Name__c, Corresponding_Field_API_Name__c
            FROM Document_Mapper__c
            WHERE Id IN :mapperIds
        ];

        List<DocumentItemRequest> requests = new List<DocumentItemRequest>();

        for (Document_Mapper__c mapper : mappers) {
            DocumentItemRequest req = new DocumentItemRequest();
            req.mapperId = mapper.Id;
            req.documentType = mapper.Document_Label__c;
            req.vdocsGenCode = mapper.VDocs_GenCode__c;
            req.description = mapper.Description__c;
            req.isInternal = !mapper.Customer_Facing__c;
            req.needsESign = mapper.Esign_Requested__c;
            req.parentFieldApiName = mapper.Parent_Field_API_Name__c;
            req.isRequired = false; // Default - caller can override

            requests.add(req);
        }

        return requests;
    }

    /**
     * @description Update Document_Item__c status when file is uploaded
     * @param itemId ID of the Document_Item__c record
     * @param vdocsDocId VDocs document ID
     * @param fileName Name of the uploaded file
     * @return Updated Document_Item__c record
     */
    @AuraEnabled
    public static Document_Item__c markAsUploaded(
        Id itemId,
        String vdocsDocId,
        String fileName
    ) {
        if (!Schema.sObjectType.Document_Item__c.isUpdateable()) {
            Logger.debug('Insufficient permissions to update Document Item record: ' + itemId);
            Logger.saveLog();
            throw new AuraHandledException('Insufficient permissions to update Document Item record: ' + itemId);
        }
        try {
            Logger.debug('@@Marking document item as uploaded: ' + itemId);

            Document_Item__c item = [
                SELECT Id, Status__c, Parent_Record_Id__c, Parent_Object_Type__c,
                       Parent_Field_API_Name__c
                FROM Document_Item__c
                WHERE Id = :itemId
                LIMIT 1
            ];

            item.Status__c = 'Uploaded';
            item.VDocs_Document_ID__c = vdocsDocId;
            item.Uploaded_File_Name__c = fileName;
            item.Upload_Date__c = DateTime.now();
            item.Completed_Date__c = DateTime.now();

            update item;

            // Update parent record field if specified
            updateParentRecordField(item);

            Logger.debug('@@Document item marked as uploaded');
            return item;

        } catch (Exception e) {
            Logger.error('@@Error marking document as uploaded: ' + e.getMessage());
            throw new AuraHandledException('Failed to update document status: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Mark document as e-sign requested
     * @param itemId Document_Item__c ID
     * @param eSignSubmissionId E-Sign submission ID from DocuSeal
     */
    @AuraEnabled
    public static void markAsESignRequested(Id itemId, String eSignSubmissionId) {
        updateESignStatus(itemId, eSignSubmissionId, 'Sent');
    }

    /**
     * @description Update Document_Item__c status from e-sign webhook
     * @param eSignSubmissionId E-Sign submission ID
     * @param status New status from webhook
     */
    public static void updateFromESignWebhook(String eSignSubmissionId, String status) {
        updateESignStatus(null, eSignSubmissionId, status);
    }

    /**
     * @description Internal method to update e-sign status
     * @param itemId Document_Item__c ID (for initial 'Sent' status only)
     * @param eSignSubmissionId E-Sign submission ID
     * @param status Status to set
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void updateESignStatus(Id itemId, String eSignSubmissionId, String status) {
        try {
            Logger.debug('@@Updating e-sign status for submission ' + eSignSubmissionId + ' to ' + status);

            List<Document_Item__c> items;

            // For 'Sent' status, query by itemId, otherwise by submission ID
            if (status == 'Sent' && itemId != null) {
                items = [
                    SELECT Id, Status__c, Parent_Record_Id__c, Parent_Object_Type__c,
                           Parent_Field_API_Name__c, ESign_Submission_ID__c
                    FROM Document_Item__c
                    WHERE Id = :itemId
                    LIMIT 1
                ];
            } else {
                items = [
                    SELECT Id, Status__c, Parent_Record_Id__c, Parent_Object_Type__c,
                           Parent_Field_API_Name__c
                    FROM Document_Item__c
                    WHERE ESign_Submission_ID__c = :eSignSubmissionId
                ];
            }

            if (items.isEmpty()) {
                Logger.debug('@@No document item found');
                return;
            }

            for (Document_Item__c item : items) {
                switch on status {
                    when 'Sent' {
                        item.Status__c = 'E-Sign Requested';
                        item.ESign_Submission_ID__c = eSignSubmissionId;
                        item.Request_Date__c = DateTime.now();
                    }
                    when 'Completed' {
                        item.Status__c = 'E-Sign Completed';
                        item.Completed_Date__c = DateTime.now();
                        updateParentRecordField(item);
                    }
                    when 'Declined', 'Cancelled', 'Opened', 'Started' {
                        item.Status__c = status;
                    }
                }
            }

            update items;
            Logger.debug('@@Updated ' + items.size() + ' document items');

        } catch (Exception e) {
            Logger.error('@@Error updating e-sign status: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Get document items for a parent record
     * @param parentId ID of the parent record
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @return List of Document_Item__c records
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<Document_Item__c> getDocumentItems(Id parentId, String parentType) {
        if (!Schema.sObjectType.Document_Item__c.isAccessible()) {
            Logger.debug('Insufficient permissions to access Document Item records');
            Logger.saveLog();
            throw new AuraHandledException('Insufficient permissions to access Document Item records');
        }
        try {
            String query = 'SELECT Id, Name, Document_Type__c, Document_Description__c, ' +
                          'Agent_Document_Label__c, Customer_Document_Label__c, Status__c, ' +
                          'Is_Required__c, Is_Internal__c, Needs_ESign__c, VDocs_GenCode__c, ' +
                          'VDocs_Document_ID__c, Uploaded_File_Name__c, Upload_Date__c, ' +
                          'Request_Date__c, Completed_Date__c, Source__c, Notes__c, ' +
                          'Parent_Record_Id__c, Parent_Object_Type__c, Parent_Field_API_Name__c ' +
                          'FROM Document_Item__c WHERE ';

            String parentIdStr = String.valueOf(parentId);
            query += 'Parent_Record_Id__c = :parentIdStr AND Parent_Object_Type__c = :parentType';

            query += ' ORDER BY Is_Required__c DESC, Document_Type__c ASC';
            return Database.query(query);

        } catch (Exception e) {
            Logger.error('@@Error getting document items: ' + e.getMessage());
            throw new AuraHandledException('Failed to get document items: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Update parent record field when document is completed
     * @param item Document_Item__c record
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void updateParentRecordField(Document_Item__c item) {
        try {
            // Return early if no field to update
            if (String.isBlank(item.Parent_Field_API_Name__c)) {
                Logger.info('@@No parent field API name found for document item: ' + item.Id);
                return;
            }

            // Map parent type to sObject API name
            Map<String, String> typeToObjectMap = new Map<String, String>{
                'Policy' => 'VRNA__Policy__c',
                'Account' => 'Account',
                'Submission' => 'Underwriting_Submission__c'
            };

            String sObjectType = typeToObjectMap.get(item.Parent_Object_Type__c);
            if (sObjectType == null) {
                Logger.error('@@Unknown parent object type: ' + item.Parent_Object_Type__c);
                return;
            }

            // Update parent record
            SObject parentRecord = Schema.getGlobalDescribe().get(sObjectType).newSObject();
            parentRecord.put('Id', item.Parent_Record_Id__c);
            parentRecord.put(item.Parent_Field_API_Name__c, 'Yes');
            update parentRecord;
            Logger.debug('@@Updated parent field: ' + item.Parent_Field_API_Name__c + ' to Yes on ' + sObjectType);

        } catch (Exception e) {
            Logger.error('@@Error updating parent field: ' + e.getMessage());
            // Don't throw - parent field update is optional
        } finally {
            Logger.saveLog();
        }

    }
}

