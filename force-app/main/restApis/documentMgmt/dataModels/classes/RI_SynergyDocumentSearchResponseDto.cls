/**
 * @description Data Transfer Object (DTO) for Synergy document search response
 *              Contains document metadata returned from Synergy API searches
 * @author Auto-generated
 * @group Document Management
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public without sharing class RI_SynergyDocumentSearchResponseDto {
    /** @description File name of the document */
    @AuraEnabled
    public String fileName { get; set; }
    /** @description Description of the document */
    @AuraEnabled
    public String description { get; set; }
    /** @description User who added the document */
    @AuraEnabled
    public String addWho { get; set; }
    /** @description Date when the document was added */
    @AuraEnabled
    public String addDate { get; set; }
    /** @description Notes associated with the document */
    @AuraEnabled
    public String notes { get; set; }
    /** @description Document ID from Synergy system */
    @AuraEnabled
    public String docId { get; set; }
    /** @description Document type/category */
    @AuraEnabled
    public String docType { get; set; }

    /**
     * @description All-args constructor for creating a document search response DTO
     * @param fileName File name of the document
     * @param description Description of the document
     * @param addWho User who added the document
     * @param addDate Date when the document was added
     * @param notes Notes associated with the document
     * @param docId Document ID from Synergy system
     */
    public RI_SynergyDocumentSearchResponseDto(
        String fileName,
        String description,
        String addWho,
        String addDate,
        String notes,
        String docId
    ) {
        this.fileName = fileName;
        this.description = description;
        this.addWho = addWho;
        this.addDate = addDate;
        this.notes = notes;
        this.docId = docId;
    }
}
