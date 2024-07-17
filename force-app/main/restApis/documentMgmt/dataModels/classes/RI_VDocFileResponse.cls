/**
 * @description       : Data Model for VDoc File Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-17-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocFileResponse extends RI_VDocApiResponse {
    private String attachKey { get; set; }
    private String attachClientId { get; set; }
    private String genCode { get; set; }
    private String custCode { get; set; }
    private String description { get; set; }
    private String descripId { get; set; }
    private String notes { get; set; }
    private String data1 { get; set; }
    private String data2 { get; set; }
    private String docId { get; set; }
    private String docSignature { get; set; }
    private String folderId { get; set; }
    private String addWho { get; set; }
    private String path { get; set; }
    private String fileName { get; set; }
    private String fileRoomId { get; set; }
    private String cabinetId { get; set; }
    private String custDesUserName { get; set; }

    public RI_VDocFileResponse( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocFileResponse(
        String attachKey,
        String attachClientId,
        String genCode,
        String custCode,
        String description,
        String descripId,
        String notes,
        String data1,
        String data2,
        String docId,
        String docSignature,
        String folderId,
        String addWho,
        String path,
        String fileName,
        String fileRoomId,
        String cabinetId,
        String custDesUserName, 
        String message, 
        Integer statusCode) {
            super(message, statusCode);
            this.attachKey = attachKey;
            this.attachClientId = attachClientId;
            this.genCode = genCode;
            this.custCode = custCode;
            this.description = description;
            this.descripId = descripId;
            this.notes = notes;
            this.data1 = data1;
            this.data2 = data2;
            this.docId = docId;
            this.docSignature = docSignature;
            this.folderId = folderId;
            this.addWho = addWho;
            this.path = path;
            this.fileName = fileName;
            this.fileRoomId = fileRoomId;
            this.cabinetId = cabinetId;
            this.custDesUserName = custDesUserName;
    }
}
