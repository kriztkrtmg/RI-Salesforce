@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public without sharing class RI_SynergyDocumentSearchResponseDto {
    @AuraEnabled
    public String fileName { get; set; }
    @AuraEnabled
    public String description { get; set; }
    @AuraEnabled
    public String addWho { get; set; }
    @AuraEnabled
    public String addDate { get; set; }
    @AuraEnabled
    public String notes { get; set; }
    @AuraEnabled
    public String docId { get; set; }
    @AuraEnabled
    public String docType { get; set; }

    // All Args Constructor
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
