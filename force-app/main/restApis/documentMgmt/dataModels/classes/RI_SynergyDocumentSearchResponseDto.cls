@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public class RI_SynergyDocumentSearchResponseDto {
    private String fileName { get; set; }
    private String description { get; set; }
    private String addWho { get; set; }
    private String addDate { get; set; }
    private String notes { get; set; }
    private String docId { get; set; }

    // All Args Constructor
    public RI_SynergyDocumentSearchResponseDto(String fileName, String description, String addWho, String addDate, String notes, String docId) {
        this.fileName = fileName;
        this.description = description;
        this.addWho = addWho;
        this.addDate = addDate;
        this.notes = notes;
        this.docId = docId;
    }
}