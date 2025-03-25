/**
 * @description       : Data Model for VDoc File Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-29-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public without sharing class RI_VDocFileResponse extends RI_VDocApiResponse {
	public String attachKey { get; set; }
	public String attachClientId { get; set; }
	@AuraEnabled
	public String genCode { get; set; }
	public String custCode { get; set; }
	@AuraEnabled
	public String description { get; set; }
	public String descripId { get; set; }
	@AuraEnabled
	public String notes { get; set; }
	public String data1 { get; set; }
	public String data2 { get; set; }
	public String data3 { get; set; }
	public String data4 { get; set; }
	public String data5 { get; set; }
	public String data6 { get; set; }
	public String data7 { get; set; }
	public String data8 { get; set; }
	public String data9 { get; set; }
	public String data10 { get; set; }
	public String data11 { get; set; }
	public String data12 { get; set; }
	public String data14 { get; set; }
	@AuraEnabled
	public String docId { get; set; }
	public String docSignature { get; set; }
	public String folderId { get; set; }
	@AuraEnabled
	public String addWho { get; set; }
	public String path { get; set; }
	@AuraEnabled
	public String fileName { get; set; }
	public String fileRoomId { get; set; }
	public String cabinetId { get; set; }
	public String custDesUserName { get; set; }
	@AuraEnabled
	public String editDate { get; set; }
	@AuraEnabled
	public String addDate { get; set; }

	public RI_VDocFileResponse(String message, Integer statusCode) {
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
		String data3,
		String data4,
		String data5,
		String data6,
		String data7,
		String data8,
		String data9,
		String data10,
		String data11,
		String data12,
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
		String editDate,
		String addDate,
		String message,
		Integer statusCode
	) {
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
		this.data3 = data3;
		this.data4 = data4;
		this.data5 = data5;
		this.data6 = data6;
		this.data7 = data7;
		this.data8 = data8;
		this.data9 = data9;
		this.data10 = data10;
		this.data11 = data11;
		this.data12 = data12;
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
		this.editDate = editDate;
		this.addDate = addDate;
	}
}
