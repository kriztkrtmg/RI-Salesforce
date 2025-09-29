/**
 * @description Request class for the document upload controller.
 * @author Binod
 * @last modified on 11-06-2025
 */
public class RI_DocumentUploadRequest {
    /**
     * @description The base64 data of the document.
     */
    @AuraEnabled
    public String base64Data { get; set; }

    /**
     * @description The name of the document.
     */
    @AuraEnabled
    public String fileName { get; set; }

    /**
     * @description The extension of the document.
     */
    @AuraEnabled
    public String fileExtension { get; set; }

    /**
     * @description The ID of the record.
     */
    @AuraEnabled
    public Id recordId { get; set; }

    /**
     * @description The type of the document.
     */
    @AuraEnabled
    public String documentType { get; set; }

    /**
     * @description The notes of the document.
     */
    @AuraEnabled
    public String notes { get; set; }

    /**
     * @description The custom document type name.
     */
    @AuraEnabled
    public String customDocumentTypeName { get; set; }

    /**
     * @description The URL of the document.
     */
    @AuraEnabled
    public String fileUrl { get; set; }

    /**
     * @description The external ID of the document.
     */
    @AuraEnabled
    public String externalId { get; set; }

    /**
     * @description The type of the document.
     */
    @AuraEnabled
    public String fileType { get; set; }

    /**
     * @description Whether to share with agent (for underwriting submissions).
     */
    @AuraEnabled
    public Boolean shareWithAgent { get; set; }

    /**
     * @description Note ID for linking documents to notes when uploading from UW submissions.
     */
    @AuraEnabled
    public String noteId { get; set; }
}
