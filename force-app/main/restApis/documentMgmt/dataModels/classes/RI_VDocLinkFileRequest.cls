/**
 * @description       : Data Model for VDoc Link File Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-26-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public without sharing class RI_VDocLinkFileRequest {
    public String attachKey { get; set; }
    public String attachClientId { get; set; }
    public String genCode { get; set; }
    public String custCode { get; set; }
    public String description { get; set; }
    public String descripId { get; set; }
    public String notes { get; set; }
    public String data1 { get; set; }
    public String data2 { get; set; }
    public String data3 { get; set; }
    public String data4 { get; set; }
    public String data5 { get; set; }
    public String data11 { get; set; }
    public String data14 { get; set; }
    public String docId { get; set; }
    public String docSignature { get; set; }
    public String folderId { get; set; }
    public String addWho { get; set; }
    public String path { get; set; }
    public String fileName { get; set; }
    public String fileRoomId { get; set; }
    public String cabinetId { get; set; }
    public String custDesUserName { get; set; }
    public String keywords {get; set;}

    public RI_VDocLinkFileRequest(
        String attachKey,
        String attachClientId,
        String genCode,
        String custCode,
        String description,
        String descripId,
        String notes,
        String data1,
        String data2,
        String data3,
        String data4,
        String data5,
        String data11,
        String data14,
        String docId,
        String docSignature,
        String folderId,
        String addWho,
        String path,
        String fileName,
        String fileRoomId,
        String cabinetId,
        String custDesUserName,
        String keywords
    ) {
        this.attachKey = attachKey;
        this.attachClientId = attachClientId;
        this.genCode = genCode;
        this.custCode = custCode;
        this.description = description;
        this.descripId = descripId;
        this.notes = notes;
        this.data1 = data1;
        this.data2 = data2;
        this.data3 = data3;
        this.data4 = data4;
        this.data5 = data5;
        this.data11 = data11;
        this.data14 = data14;
        this.docId = docId;
        this.docSignature = docSignature;
        this.folderId = folderId;
        this.addWho = addWho;
        this.path = path;
        this.fileName = fileName;
        this.fileRoomId = fileRoomId;
        this.cabinetId = cabinetId;
        this.custDesUserName = custDesUserName;
        this.keywords = keywords;
    }
}
