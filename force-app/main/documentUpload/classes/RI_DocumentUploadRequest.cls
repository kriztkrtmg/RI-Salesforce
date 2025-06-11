/**
 * @description Request class for the document upload controller.
 * @author Binod
 * @last modified on 11-06-2025
 */
public class RI_DocumentUploadRequest {
    @AuraEnabled
    public String base64Data { get; set; }
    @AuraEnabled
    public String fileName { get; set; }
    @AuraEnabled
    public String fileExtension { get; set; }
    @AuraEnabled
    public Id recordId { get; set; }
    @AuraEnabled
    public String documentType { get; set; }
    @AuraEnabled
    public String notes { get; set; }
    @AuraEnabled
    public String customDocumentTypeName { get; set; }
    @AuraEnabled
    public String fileUrl { get; set; }
    @AuraEnabled
    public String externalId { get; set; }
    @AuraEnabled
    public String fileType { get; set; }
}
