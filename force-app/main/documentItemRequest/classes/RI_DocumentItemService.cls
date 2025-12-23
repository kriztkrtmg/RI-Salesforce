/**
 * @description Service class for Document_Item__c tracking
 *              Provides methods to create and update document item records
 * @author Arijeet
 * @group Document Management
 * @last modified on 10-26-2025
 */
@SuppressWarnings('PMD.CyclomaticComplexity,PMD.CognitiveComplexity')
public without sharing class RI_DocumentItemService {
    /**
     * @description Wrapper class for document item creation request
     */
    public class DocumentItemRequest {
        /** @description Mapper ID - Optional - for audit trail */
        @AuraEnabled
        public Id mapperId { get; set; }
        /** @description Document Type - Required - document name */
        @AuraEnabled
        public String documentType { get; set; }
        /** @description VDocs Gen Code - Required - e.g., 'ACORD125', 'OTH' */
        @AuraEnabled
        public String vdocsGenCode { get; set; }
        /** @description Description - Optional */
        @AuraEnabled
        public String description { get; set; }
        /** @description Is Internal - Required */
        @AuraEnabled
        public Boolean isInternal { get; set; }
        /** @description Needs E-Sign - Required */
        @AuraEnabled
        public Boolean needsESign { get; set; }
        /** @description Parent Field API Name - Optional - field to update on parent */
        @AuraEnabled
        public String parentFieldApiName { get; set; }
        /** @description Agent Label - Optional - label shown to agents (defaults to documentType) */
        @AuraEnabled
        public String agentLabel { get; set; }
        /** @description Customer Label - Optional - label shown to customers */
        @AuraEnabled
        public String customerLabel { get; set; }
        /** @description Is Required - Required */
        @AuraEnabled
        public Boolean isRequired { get; set; }
        /** @description Notes - Optional - additional notes about the document */
        @AuraEnabled
        public String notes { get; set; }
        /** @description Status - Optional - allows setting status during creation (e.g., 'Requested', 'Pending') */
        @AuraEnabled
        public String status { get; set; }
    }

    /**
     * @description Create Document_Item__c records from document requests
     * @param parentId ID of the parent record (Policy, Account, or Submission)
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @param requests List of DocumentItemRequest objects with document details
     * @param source Source of the request (e.g., 'Agent - Manual', 'E-Sign', 'Customer Request')
     * @return List of created Document_Item__c records
     */
    @SuppressWarnings('PMD.ApexCRUDViolation,PMD.ExcessiveParameterList')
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
            // Collect gen codes to query mappers in bulk
            Set<String> genCodes = new Set<String>();
            for (DocumentItemRequest req : requests) {
                if (String.isNotBlank(req.vdocsGenCode)) {
                    genCodes.add(req.vdocsGenCode);
                }
            }

            // Query Document_Mapper__c records by gen code
            Map<String, Document_Mapper__c> mapperByGenCode = RI_DocumentMapperService.getMappersByGenCode(genCodes);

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
                item.Agent_Document_Label__c = req.agentLabel;
                item.Customer_Document_Label__c = req.customerLabel;
                item.Notes__c = req.notes;

                // Set status from request if provided, otherwise default to Pending
                // This allows callers to set status directly during creation (e.g., "Requested")
                if (String.isNotBlank(req.status)) {
                    item.Status__c = req.status;
                } else {
                    // Always set initial status to Pending to avoid validation rule issues
                    // Status will be updated to 'E-Sign Requested' or 'Requested' when actually processed
                    item.Status__c = 'Pending';
                }

                item.Source__c = source;
                item.Request_Date__c = DateTime.now();
                item.Requested_By__c = UserInfo.getUserId();

                // If mapper not already set in request, find it by gen code and apply mapper properties
                if (req.mapperId == null && String.isNotBlank(req.vdocsGenCode)) {
                    Document_Mapper__c mapper = mapperByGenCode.get(req.vdocsGenCode);
                    if (mapper != null) {
                        // Apply mapper properties, but preserve request values if they were explicitly set
                        String fallbackDocType = String.isNotBlank(req.documentType)
                            ? req.documentType
                            : mapper.Document_Label__c;
                        RI_DocumentMapperService.applyMapperToDocumentItem(item, mapper, fallbackDocType);

                        // Override with request values if they were explicitly provided (non-null)
                        if (req.description != null) {
                            item.Document_Description__c = req.description;
                        }
                        if (req.isInternal != null) {
                            item.Is_Internal__c = req.isInternal;
                        }
                        if (req.needsESign != null) {
                            item.Needs_ESign__c = req.needsESign;
                        }
                        if (req.isRequired != null) {
                            item.Is_Required__c = req.isRequired;
                        }
                        if (req.agentLabel != null) {
                            item.Agent_Document_Label__c = req.agentLabel;
                        }
                        if (req.customerLabel != null) {
                            item.Customer_Document_Label__c = req.customerLabel;
                        }
                    }
                } else if (req.mapperId != null) {
                    // Mapper ID was provided in request, just set it on the item
                    RI_DocumentMapperService.setMapperIdOnItem(item, req.mapperId);
                }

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
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<DocumentItemRequest> createRequestsFromMappers(List<Id> mapperIds) {
        List<Document_Mapper__c> mappers = [
            SELECT
                Id,
                Document_Label__c,
                VDocs_GenCode__c,
                Description__c,
                Customer_Facing__c,
                Esign_Requested__c,
                Is_Required__c,
                Parent_Field_API_Name__c,
                Corresponding_Field_API_Name__c,
                Agent_Document_Label__c,
                Customer_Document_Label__c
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
            req.isInternal = mapper.Customer_Facing__c == true ? false : true;
            req.needsESign = mapper.Esign_Requested__c == true ? true : false;
            req.parentFieldApiName = mapper.Parent_Field_API_Name__c;
            // Use Agent_Document_Label__c if provided, otherwise fallback to Document_Label__c
            req.agentLabel = String.isNotBlank(mapper.Agent_Document_Label__c)
                ? mapper.Agent_Document_Label__c
                : mapper.Document_Label__c;
            req.customerLabel = mapper.Customer_Document_Label__c;
            req.isRequired = mapper.Is_Required__c;

            requests.add(req);
        }

        return requests;
    }

    /**
     * @description Mark document as uploaded (convenience wrapper)
     * @param itemId Document_Item__c ID
     * @param vdocsDocId VDocs document ID
     * @param fileName Uploaded file name
     * @return Updated Document_Item__c record
     */
    public static Document_Item__c markAsUploaded(Id itemId, String vdocsDocId, String fileName) {
        return updateDocumentStatus(itemId, 'Uploaded', vdocsDocId, fileName, null);
    }

    /**
     * @description Mark document as uploaded with reason note
     * @param itemId Document_Item__c ID
     * @param vdocsDocId VDocs document ID
     * @param fileName Uploaded file name
     * @param reason Reason note for upload
     * @return Updated Document_Item__c record
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Document_Item__c markAsUploadedWithNote(
        Id itemId,
        String vdocsDocId,
        String fileName,
        String reason
    ) {
        return updateDocumentStatusWithReason(itemId, 'Uploaded', vdocsDocId, fileName, null, reason);
    }

    /**
     * @description Mark document as received with reason note
     * @param itemId Document_Item__c ID
     * @param vdocsDocId VDocs document ID
     * @param fileName Uploaded file name
     * @param reason Reason note for upload
     * @return Updated Document_Item__c record
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Document_Item__c markAsUploadedWithNoteFromCustomer(
        Id itemId,
        String vdocsDocId,
        String fileName,
        String reason
    ) {
        return updateDocumentStatusWithReason(itemId, 'Received', vdocsDocId, fileName, null, reason);
    }

    /**
     * @description Mark document as requested from customer (convenience wrapper)
     * @param itemId ID of the Document_Item__c record
     */
    public static void markAsRequested(Id itemId) {
        updateDocumentStatus(itemId, 'Requested', null, null, null);
    }

    /**
     * @description Mark document as cancelled (convenience wrapper)
     * @param itemId ID of the Document_Item__c record
     */
    public static void markAsCancelled(Id itemId) {
        markAsCancelledWithReason(itemId, null);
    }

    /**
     * @description Mark document as cancelled with reason
     * @param itemId ID of the Document_Item__c record
     * @param reason Reason for cancellation
     */
    public static void markAsCancelledWithReason(Id itemId, String reason) {
        updateDocumentStatusWithReason(itemId, 'Cancelled', null, null, null, reason);
    }

    /**
     * @description Mark document as e-sign requested
     * @param itemId Document_Item__c ID
     * @param eSignSubmissionId E-Sign submission ID from DocuSeal
     */
    public static void markAsESignRequested(Id itemId, String eSignSubmissionId) {
        updateESignStatus(itemId, eSignSubmissionId, 'Sent');
    }

    /**
     * @description Mark document item as waiver requested
     * @param itemId Document_Item__c ID
     * @param waiverSubmissionId Waiver submission ID (same as eSign submission ID)
     */
    public static void markAsWaiverRequested(Id itemId, String waiverSubmissionId) {
        updateESignStatus(itemId, waiverSubmissionId, 'Sent');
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
                Logger.debug('@@Querying document item by ID: ' + itemId);
                items = [
                    SELECT
                        Id,
                        Status__c,
                        Parent_Record_Id__c,
                        Parent_Object_Type__c,
                        Parent_Field_API_Name__c,
                        ESign_Submission_ID__c,
                        ESign_Document_URL__c,
                        Source__c
                    FROM Document_Item__c
                    WHERE Id = :itemId
                    LIMIT 1
                ];
            } else {
                Logger.debug('@@Querying document item by submission ID: ' + eSignSubmissionId);
                items = [
                    SELECT
                        Id,
                        Status__c,
                        Parent_Record_Id__c,
                        Parent_Object_Type__c,
                        Parent_Field_API_Name__c,
                        ESign_Document_URL__c,
                        Source__c
                    FROM Document_Item__c
                    WHERE ESign_Submission_ID__c = :eSignSubmissionId
                ];
            }

            if (items.isEmpty()) {
                Logger.debug('@@No document item found');
                return;
            }

            // Query ESign_Submission__c to get URLs (only if at least one URL field is populated)
            Map<String, ESign_Submission__c> submissionMap = new Map<String, ESign_Submission__c>();
            if (String.isNotBlank(eSignSubmissionId)) {
                List<ESign_Submission__c> submissions = [
                    SELECT Id, Submission_ID__c, Completed_Form_URL__c, Submission_URL__c
                    FROM ESign_Submission__c
                    WHERE
                        Submission_ID__c = :eSignSubmissionId
                        AND (Completed_Form_URL__c != NULL
                        OR Submission_URL__c != NULL)
                    LIMIT 1
                ];
                if (!submissions.isEmpty()) {
                    submissionMap.put(eSignSubmissionId, submissions[0]);
                    Logger.debug(
                        '@@Found ESign_Submission__c record: ' +
                            submissions[0].Id +
                            ' for Submission_ID: ' +
                            eSignSubmissionId
                    );
                } else {
                    Logger.debug(
                        '@@No ESign_Submission__c record found with URLs for Submission_ID: ' + eSignSubmissionId
                    );
                }
            }

            for (Document_Item__c item : items) {
                // Set ESign_Document_URL__c with Completed_Form_URL__c if available, otherwise Submission_URL__c
                if (submissionMap.containsKey(eSignSubmissionId)) {
                    ESign_Submission__c submission = submissionMap.get(eSignSubmissionId);
                    if (String.isNotBlank(submission.Completed_Form_URL__c)) {
                        item.ESign_Document_URL__c = submission.Completed_Form_URL__c;
                        Logger.debug(
                            '@@Set ESign_Document_URL__c to Completed_Form_URL__c: ' + submission.Completed_Form_URL__c
                        );
                    } else if (String.isNotBlank(submission.Submission_URL__c)) {
                        item.ESign_Document_URL__c = submission.Submission_URL__c;
                        Logger.debug(
                            '@@Set ESign_Document_URL__c to Submission_URL__c: ' + submission.Submission_URL__c
                        );
                    }
                }

                // Check if this is a waiver to set appropriate status
                Boolean isWaiver = item.Source__c == 'Waiver';

                switch on status {
                    when 'Sent' {
                        item.Status__c = isWaiver ? 'Waiver Requested' : 'E-Sign Requested';
                        item.ESign_Submission_ID__c = eSignSubmissionId;
                        item.Request_Date__c = DateTime.now();
                    }
                    when 'Completed' {
                        item.Status__c = isWaiver ? 'Waiver Completed' : 'E-Sign Completed';
                        item.Completed_Date__c = DateTime.now();
                        updateParentRecordField(item);
                    }
                    when 'In Progress' {
                        item.Status__c = isWaiver ? 'Waiver In Progress' : 'E-Sign In Progress';
                    }
                    when 'Declined', 'Cancelled', 'Opened', 'Started' {
                        item.Status__c = status;
                    }
                }
            }
            Logger.debug('@@Items to update: ' + JSON.serialize(items));
            update items;
            Logger.debug('@@Updated ' + items.size() + ' document items');
        } catch (Exception e) {
            Logger.error('@@Error updating e-sign status: ' + e.getMessage());
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Update document status with appropriate timestamps and fields
     * @param itemId ID of the Document_Item__c record
     * @param status New status to set
     * @param vdocsDocId Optional VDocs document ID (for Uploaded status)
     * @param fileName Optional uploaded file name (for Uploaded status)
     * @param eSignSubmissionId Optional e-sign submission ID (for E-Sign Requested status)
     * @return Updated Document_Item__c record (or null for simple status updates)
     */
    @SuppressWarnings('PMD.ApexCRUDViolation,PMD.ExcessiveParameterList')
    public static Document_Item__c updateDocumentStatus(
        Id itemId,
        String status,
        String vdocsDocId,
        String fileName,
        String eSignSubmissionId
    ) {
        return updateDocumentStatusWithReason(itemId, status, vdocsDocId, fileName, eSignSubmissionId, null);
    }

    /**
     * @description Update document status with appropriate timestamps and fields
     * @param itemId ID of the Document_Item__c record
     * @param status New status to set
     * @param vdocsDocId Optional VDocs document ID (for Uploaded status)
     * @param fileName Optional uploaded file name (for Uploaded status)
     * @param eSignSubmissionId Optional e-sign submission ID (for E-Sign Requested status)
     * @param reasonNote Optional reason note to add to the document notes
     * @return Updated Document_Item__c record (or null for simple status updates)
     */
    @SuppressWarnings('PMD.ApexCRUDViolation,PMD.ExcessiveParameterList')
    public static Document_Item__c updateDocumentStatusWithReason(
        Id itemId,
        String status,
        String vdocsDocId,
        String fileName,
        String eSignSubmissionId,
        String reasonNote
    ) {
        try {
            Document_Item__c item;
            if (itemId != null && String.isNotBlank(itemId)) {
                item = [
                    SELECT
                        Id,
                        Status__c,
                        Parent_Record_Id__c,
                        Parent_Object_Type__c,
                        Parent_Field_API_Name__c,
                        Notes__c,
                        VDocs_Document_ID__c,
                        Uploaded_File_Name__c,
                        Cancelled_Date__c,
                        Cancelled_By__c
                    FROM Document_Item__c
                    WHERE Id = :itemId
                    LIMIT 1
                ];
                Logger.debug('@@Document item found by ID: ' + item.Id);
            } else if (vdocsDocId != null && String.isNotBlank(vdocsDocId)) {
                item = [
                    SELECT
                        Id,
                        Status__c,
                        Parent_Record_Id__c,
                        Parent_Object_Type__c,
                        Parent_Field_API_Name__c,
                        Notes__c,
                        VDocs_Document_ID__c,
                        Uploaded_File_Name__c,
                        Cancelled_Date__c,
                        Cancelled_By__c
                    FROM Document_Item__c
                    WHERE VDocs_Document_ID__c = :vdocsDocId
                    LIMIT 1
                ];
                Logger.debug('@@Document item found by VDocs document ID: ' + item.Id);
            } else if (eSignSubmissionId != null && String.isNotBlank(eSignSubmissionId)) {
                item = [
                    SELECT
                        Id,
                        Status__c,
                        Parent_Record_Id__c,
                        Parent_Object_Type__c,
                        Parent_Field_API_Name__c,
                        Notes__c,
                        ESign_Submission_ID__c,
                        Cancelled_Date__c,
                        Cancelled_By__c
                    FROM Document_Item__c
                    WHERE ESign_Submission_ID__c = :eSignSubmissionId
                    LIMIT 1
                ];
                Logger.debug('@@Document item found by E-Sign submission ID: ' + item.Id);
            } else {
                Logger.error('@@No document item found');
                return null;
            }
            item.Status__c = status;

            // Set appropriate fields based on status
            switch on status {
                when 'Requested' {
                    item.Request_Date__c = DateTime.now();
                    item.Requested_By__c = UserInfo.getUserId();
                }
                when 'Uploaded', 'Received' {
                    item.VDocs_Document_ID__c = vdocsDocId;
                    item.Uploaded_File_Name__c = fileName;
                    item.Upload_Date__c = DateTime.now();
                    item.Completed_Date__c = DateTime.now();
                }
                when 'Cancelled' {
                    item.Cancelled_Date__c = DateTime.now();
                    item.Cancelled_By__c = UserInfo.getUserId();
                }
                when 'Deleted' {
                    item.VDocs_Document_ID__c = null;
                    item.Cancelled_Date__c = DateTime.now();
                    item.Cancelled_By__c = UserInfo.getUserId();
                }
            }

            if (!String.isBlank(reasonNote)) {
                item.Notes__c = appendReasonNote(item.Notes__c, status, reasonNote);
                Logger.debug('@@Updated document item notes: ' + item.Notes__c);
            }

            update item;

            // Update parent record field for completion statuses
            if (status == 'Uploaded' || status == 'E-Sign Completed') {
                updateParentRecordField(item);
            }

            return item;
        } catch (Exception e) {
            Logger.error('@@Error updating document status: ' + e.getMessage());
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Failed to update document status: ' + e.getMessage());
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
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<Document_Item__c> getDocumentItems(Id parentId, String parentType) {
        if (!Schema.sObjectType.Document_Item__c.isAccessible()) {
            Logger.debug('Insufficient permissions to access Document Item records');
            Logger.saveLog();
            throw new AuraHandledException('Insufficient permissions to access Document Item records');
        }
        try {
            String query =
                'SELECT Id, Name, Document_Type__c, Document_Description__c, ' +
                'Agent_Document_Label__c, Customer_Document_Label__c, Status__c, ' +
                'Is_Required__c, Is_Internal__c, Needs_ESign__c, VDocs_GenCode__c, ' +
                'VDocs_Document_ID__c, Uploaded_File_Name__c, Upload_Date__c, ' +
                'Request_Date__c, Completed_Date__c, Source__c, Notes__c, ' +
                'ESign_Submission_ID__c, ESign_Document_URL__c, ' +
                'Cancelled_Date__c, Cancelled_By__c, Cancelled_By__r.Name, ' +
                'Reminder_Date__c, LastModifiedDate, CreatedDate, ' +
                'CreatedBy.Name, CreatedBy.Id, ' +
                'Parent_Record_Id__c, Parent_Object_Type__c, Parent_Field_API_Name__c ' +
                'FROM Document_Item__c WHERE ';

            String parentIdStr = String.valueOf(parentId);
            query += 'Parent_Record_Id__c = :parentIdStr AND Parent_Object_Type__c = :parentType';

            query += ' ORDER BY Is_Required__c DESC, Document_Type__c ASC';
            return Database.query(query);
        } catch (Exception e) {
            Logger.error('@@Error getting document items: ' + e.getMessage());
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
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
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
            // Don't throw - parent field update is optional
        } finally {
            Logger.saveLog();
        }
    }

    private static String appendReasonNote(String existingNotes, String status, String reasonNote) {
        if (String.isBlank(reasonNote)) {
            return existingNotes;
        }

        try {
            String actionLabel;
            switch on status {
                when 'Deleted' {
                    actionLabel = 'Deletion Reason';
                }
                when 'Cancelled' {
                    actionLabel = 'Cancellation Reason';
                }
                when else {
                    actionLabel = 'Status Update';
                }
            }

            String trimmedReason = reasonNote.trim();
            String currentNotes = existingNotes == null ? '' : existingNotes;

            if (!String.isBlank(currentNotes) && currentNotes.trim() == trimmedReason) {
                currentNotes = '';
            }

            String timestamp = DateTime.now().format('MMM,dd yyyy HH:mm:ss');
            String entry = '\n\n[' + timestamp + ' - ' + actionLabel + ': ' + trimmedReason + ']';

            return String.isBlank(currentNotes) ? entry.trim() : currentNotes + entry;
        } catch (Exception e) {
            Logger.error('@@Error appending reason note: ' + e.getMessage());
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
            return existingNotes;
        }
    }
}
