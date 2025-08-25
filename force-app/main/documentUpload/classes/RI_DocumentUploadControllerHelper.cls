/**
 * @description Helper class for the document upload controller.
 * @author Binod
 * @last modified on 11-06-2025
 */
public with sharing class RI_DocumentUploadControllerHelper {
    /**
     * @description Prepares the upload request for the document upload controller.
     * @param request The document upload request.
     * @return String The serialized upload request.
     * @throws AuraHandledException if the upload request cannot be created.
     */
    public static String getUploadRequest(RI_DocumentUploadRequest request) {
        try {
            validateRequest(request);

            request.fileName = RI_Utils.getSanitizedFileName(request.fileName);

            RI_IncomingDocumentUploadRequest requestBody = buildUploadRequestBody(request);

            RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(requestBody);

            if (uploadRequest == null) {
                Logger.error('Failed to create Upload Request metadata');
                Logger.saveLog();
                throw new AuraHandledException('Could not create Upload Request metadata');
            }

            String serialized = JSON.serialize(uploadRequest);
            Logger.info('Generated upload request: ' + serialized);
            return serialized;
        } catch (Exception e) {
            Logger.error('Error in getUploadRequest: ' + e.getMessage());
            throw e;
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Validates the required fields in the document upload request.
     * @param documentUploadRequest The document upload request.
     * @throws IllegalArgumentException if required fields are missing.
     */
    private static void validateRequest(RI_DocumentUploadRequest documentUploadRequest) {
        if (
            String.isEmpty(documentUploadRequest.fileName) ||
            String.isEmpty(documentUploadRequest.fileExtension) ||
            documentUploadRequest.recordId == null
        ) {
            throw new IllegalArgumentException('Missing required parameters.');
        }
        documentUploadRequest.documentType = String.isEmpty(documentUploadRequest.documentType)
            ? (String.isEmpty(documentUploadRequest.fileType) ? 'OTH' : documentUploadRequest.fileType)
            : documentUploadRequest.documentType;
    }

    /**
     * @description Constructs and returns a populated RI_IncomingDocumentUploadRequest object.
     * @param request The document upload request.
     * @return The populated RI_IncomingDocumentUploadRequest.
     */
    private static RI_IncomingDocumentUploadRequest buildUploadRequestBody(RI_DocumentUploadRequest request) {
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = getActualRecordId(request.recordId);
        requestBody.attachmentLabel = request.fileName;
        requestBody.attachmentType = request.fileExtension;
        requestBody.documentTypeCode = request.documentType;
        requestBody.documentTypeLabel = request.customDocumentTypeName;
        requestBody.notes = request.notes;
        return requestBody;
    }

    /**
     * @description Gets the search response for the document upload controller.
     * @param recordId The ID of the record to search for.
     * @param genCode The gen code to search for.
     * @param keyword The keyword to search for.
     * @return List<RI_SynergyDocumentSearchResponseDto> The search response.
     */
    public static List<RI_SynergyDocumentSearchResponseDto> getSearchResponse(
        Id recordId,
        String genCode,
        String keyword
    ) {
        if (recordId == null || String.isEmpty(recordId)) {
            return null;
        }

        // Handle underwriting submissions - get the policy ID
        Id actualRecordId = getActualRecordId(recordId);
        Schema.SObjectType sObjectType = actualRecordId.getSObjectType();
        RI_VDocSearchRequestDto request = new RI_VDocSearchRequestDto.Builder()
            .withGenCode(genCode)
            .withKeywords(keyword)
            .build();

        Map<Schema.SObjectType, String> fieldMapping = new Map<Schema.SObjectType, String>{
            Account.SObjectType => 'attachClientId',
            VRNA__Policy__c.SObjectType => 'data2',
            VRNA__Claims__c.SObjectType => 'data3',
            Task.SObjectType => 'data4',
            Agency__c.SObjectType => 'data7',
            RI_Notes__c.SObjectType => 'data8',
            Document_Request__c.SObjectType => 'data11',
            Proposed_Carrier__c.SObjectType => 'data12'
        };

        if (fieldMapping.containsKey(sObjectType)) {
            String fieldToSet = fieldMapping.get(sObjectType);
            setFieldByName(request, fieldToSet, actualRecordId);
            return RI_VDocAPIService.searchDocuments(request.toDto());
        }

        return null;
    }

    /**
     * Validates CRUD permissions for required objects
     * @description Checks if the current user has access to required objects
     * @return Boolean True if user has required permissions, false otherwise
     */
    public static Boolean validatePermissions() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            return false;
        }
        return true;
    }

    /**
     * @description Gets the actual record ID for document operations.
     * For underwriting submissions, returns the linked policy ID.
     * For other records, returns the original record ID.
     * @param recordId The original record ID.
     * @return Id The actual record ID to use for document operations.
     */
    private static Id getActualRecordId(Id recordId) {
        // Validate CRUD permissions
        if (!validatePermissions()) {
            return recordId;
        }

        try {
            // Check if this is an underwriting submission record
            if (recordId.getSObjectType() == Underwriting_Submission__c.SObjectType) {
                List<Underwriting_Submission__c> submissions = [
                    SELECT Policy__c
                    FROM Underwriting_Submission__c
                    WHERE Id = :recordId
                    LIMIT 1
                ];

                if (!submissions.isEmpty() && submissions[0].Policy__c != null) {
                    return submissions[0].Policy__c;
                }
            }

            // Return original record ID for all other cases
            return recordId;
        } catch (Exception e) {
            // If there's any error, return the original record ID
            return recordId;
        }
    }

    /**
     * @description Dynamically sets the value of a field in RI_VDocSearchRequestDto using reflection.
     * @param dto The RI_VDocSearchRequestDto object.
     * @param fieldName The name of the field to set.
     * @param recordId The ID of the record to set the field value for.
     */
    private static void setFieldByName(RI_VDocSearchRequestDto dto, String fieldName, Id recordId) {
        if (dto == null || String.isEmpty(fieldName)) {
            Logger.error('Failed to set field: ' + fieldName + ' - DTO or field name is null');
            return;
        }

        try {
            getFieldByName(dto, fieldName, recordId);
        } catch (Exception e) {
            Logger.error('Failed to set field: ' + fieldName + ' - ' + e.getMessage());
        }
    }

    /**
     * @description Manually sets the value of a field in RI_VDocSearchRequestDto based on field name.
     * @param dto The RI_VDocSearchRequestDto object.
     * @param fieldName The name of the field to set.
     * @param recordId The ID of the record to set the field value for.
     */
    private static void getFieldByName(RI_VDocSearchRequestDto dto, String fieldName, Id recordId) {
        switch on fieldName {
            when 'attachClientId' {
                dto.attachClientId = recordId;
            }
            when 'data1' {
                dto.data1 = recordId;
            }
            when 'data2' {
                dto.data2 = recordId;
            }
            when 'data3' {
                dto.data3 = recordId;
            }
            when 'data4' {
                dto.data4 = recordId;
            }
            when 'data5' {
                dto.data5 = recordId;
            }
            when 'data6' {
                dto.data6 = recordId;
            }
            when 'data7' {
                dto.data7 = recordId;
            }
            when 'data8' {
                dto.data8 = recordId;
            }
            when 'data11' {
                dto.data11 = recordId;
            }
            when 'data12' {
                dto.data12 = recordId;
            }
            when 'data13' {
                dto.data13 = recordId;
            }
            when 'data14' {
                dto.data14 = recordId;
            }
            when 'data15' {
                dto.data15 = recordId;
            }
            when 'data16' {
                dto.data16 = recordId;
            }
            when 'data17' {
                dto.data17 = recordId;
            }
            when 'data18' {
                dto.data18 = recordId;
            }
            when 'data19' {
                dto.data19 = recordId;
            }
            when 'data20' {
                dto.data20 = recordId;
            }
            when else {
                Logger.error('Failed to set field: ' + fieldName + ' - Field not found');
            }
        }
    }

    /**
     * @description Creates an E&O event for a given document.
     * @param eventData The event data.
     * @return Event The created event.
     * @throws AuraHandledException if the user does not have permission to create events.
     */
    public static Event createEvent(Map<String, Object> eventData) {
        if (!Schema.sObjectType.Event.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create events');
        }
        Event event = new Event();
        event.WhatId = eventData.containsKey('whatId') ? (Id) eventData.get('whatId') : null;
        event.Subject = eventData.containsKey('subject') ? (String) eventData.get('subject') : null;
        event.StartDateTime = System.now();
        event.EndDateTime = System.now();
        event.Description = eventData.containsKey('description') ? (String) eventData.get('description') : null;
        event.Document_E_O_Checked__c = true;
        event.Type = 'E&O Notes';
        event.Veruna_Document_ID__c = eventData.containsKey('documentId') ? (String) eventData.get('documentId') : null;
        insert event;
        return event;
    }
}
