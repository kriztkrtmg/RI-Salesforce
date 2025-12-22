/**
 * @description REST API controller for Document Item Marker operations
 * @author Sankalpa KC
 * @group Document Management
 * @last modified on 11-21-2025
 * @last modified by Sankalpa KC
 **/
@RestResource(urlMapping='/public/api/v1/document/item/marker/*')
global with sharing class RI_DocumentItemApiController {
    /**
     * @description Request wrapper for marking document item as uploaded
     */
    public class DocumentItemMarkerRequestWithNote {
        /** @description Document Item ID */
        public Id itemId { get; set; }
        /** @description VDocs Document ID */
        public String vdocsDocId { get; set; }
        /** @description Uploaded file name */
        public String fileName { get; set; }
        /** @description Note */
        public String note { get; set; }
    }

    /**
     * @description Mark document item as uploaded
     */
    @HttpPost
    global static void markAsUploadedWithNote() {
        try {
            // Validate request body exists
            if (RestContext.request.requestBody == null || RestContext.request.requestBody.size() == 0) {
                throw new RI_MissingParamException('Request body is required');
            }

            String requestBody = RestContext.request.requestBody.toString();

            // Validate request body is not empty
            if (String.isBlank(requestBody)) {
                throw new RI_MissingParamException('Request body cannot be empty');
            }

            DocumentItemMarkerRequestWithNote transformedRequestBody = (DocumentItemMarkerRequestWithNote) JSON.deserialize(
                requestBody,
                DocumentItemMarkerRequestWithNote.class
            );
            Document_Item__c updatedItem = RI_DocumentItemService.markAsUploadedWithNoteFromCustomer(
                transformedRequestBody.itemId,
                transformedRequestBody.vdocsDocId,
                transformedRequestBody.fileName,
                transformedRequestBody.note
            );
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Document Item Marked as Uploaded with note');
            resp.setData(
                new Map<String, Object>{
                    'documentItemId' => updatedItem.Id,
                    'status' => updatedItem.Status__c,
                    'vdocsDocId' => updatedItem.VDocs_Document_ID__c,
                    'fileName' => updatedItem.Uploaded_File_Name__c,
                    'note' => updatedItem.Notes__c
                }
            );
            RI_ApiResponseHelper.setResponse(resp);
        } catch (Exception ex) {
            RI_ErrorResponse resp = new RI_ErrorResponse(ex);
            resp.setMessage('Error marking document item as uploaded with note: ' + ex.getMessage());
            RI_ApiResponseHelper.setResponse(resp);
        }
    }
}
