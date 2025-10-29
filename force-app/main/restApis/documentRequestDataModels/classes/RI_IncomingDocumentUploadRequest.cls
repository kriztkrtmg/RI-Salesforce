/**
 * @description       : Data model for incoming document upload request
 * @author            : Binod
 * @group             :
 * @last modified on  : 06-11-2025
 **/
@SuppressWarnings('PMD.EmptyStatementBlock')
public without sharing class RI_IncomingDocumentUploadRequest {
    public String parentId;
    public String documentRequestId;
    public String attachmentLabel;
    public String attachmentType;
    public String attachmentBlob;
    public String documentTypeCode;
    public String documentTypeLabel;
    public String notes;
    public Boolean shareWithAgent;
    public String noteId;

    /**
     * @description Constructor for RI_IncomingDocumentUploadRequest
     */
    public RI_IncomingDocumentUploadRequest() {
    }
}
