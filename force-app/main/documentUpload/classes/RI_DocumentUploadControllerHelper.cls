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
     * @param request The document upload request.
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
            ? 'OTH'
            : documentUploadRequest.documentType;
    }

    /**
     * @description Constructs and returns a populated RI_IncomingDocumentUploadRequest object.
     * @param request The document upload request.
     * @return The populated RI_IncomingDocumentUploadRequest.
     */
    private static RI_IncomingDocumentUploadRequest buildUploadRequestBody(RI_DocumentUploadRequest request) {
        RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
        requestBody.parentId = request.recordId;
        requestBody.attachmentLabel = request.fileName;
        requestBody.attachmentType = request.fileExtension;
        requestBody.documentTypeCode = request.documentType;
        requestBody.documentTypeLabel = request.customDocumentTypeName;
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

        Schema.SObjectType sObjectType = recordId.getSObjectType();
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
            setFieldByName(request, fieldToSet, recordId);
            return RI_VDocAPIService.searchDocuments(request.toDto());
        }

        return null;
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
        if (fieldName == 'attachClientId') {
            dto.attachClientId = recordId;
        } else if (fieldName == 'data1') {
            dto.data1 = recordId;
        } else if (fieldName == 'data2') {
            dto.data2 = recordId;
        } else if (fieldName == 'data3') {
            dto.data3 = recordId;
        } else if (fieldName == 'data4') {
            dto.data4 = recordId;
        } else if (fieldName == 'data5') {
            dto.data5 = recordId;
        } else if (fieldName == 'data6') {
            dto.data6 = recordId;
        } else if (fieldName == 'data7') {
            dto.data7 = recordId;
        } else if (fieldName == 'data8') {
            dto.data8 = recordId;
        } else if (fieldName == 'data11') {
            dto.data11 = recordId;
        } else if (fieldName == 'data12') {
            dto.data12 = recordId;
        } else if (fieldName == 'data13') {
            dto.data13 = recordId;
        } else if (fieldName == 'data14') {
            dto.data14 = recordId;
        } else if (fieldName == 'data15') {
            dto.data15 = recordId;
        } else if (fieldName == 'data16') {
            dto.data16 = recordId;
        } else if (fieldName == 'data17') {
            dto.data17 = recordId;
        } else if (fieldName == 'data18') {
            dto.data18 = recordId;
        } else if (fieldName == 'data19') {
            dto.data19 = recordId;
        } else if (fieldName == 'data20') {
            dto.data20 = recordId;
        } else {
            Logger.warn('Unknown field name: ' + fieldName);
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
