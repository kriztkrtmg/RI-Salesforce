/**
 * @description       : Data Model for VDoc Create File Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-10-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocCreateFileResponse extends RI_VDocApiResponse {
	public String status { get; set; }
	public String docId { get; set; }
	public String docPath { get; set; }
	public String docSignature { get; set; }
	public Integer encryptedFileSize { get; set; }

	public RI_VDocCreateFileResponse(String message, Integer statusCode) {
		super(message, statusCode);
	}

	public RI_VDocCreateFileResponse(
		String status,
		String docId,
		String docPath,
		String docSignature,
		Integer encryptedFileSize,
		String message,
		Integer statusCode
	) {
		super(message, statusCode);
		this.status = status;
		this.docId = docId;
		this.docPath = docPath;
		this.docSignature = docSignature;
		this.encryptedFileSize = encryptedFileSize;
	}
}

    public RI_VDocCreateFileResponse(String status, String docId, String docPath
            , String docSignature, Integer encryptedFileSize, String message, Integer statusCode) {
        super(message, statusCode);
        this.status = status;
        this.docId = docId;
        this.docPath = docPath;
        this.docSignature = docSignature;
        this.encryptedFileSize = encryptedFileSize;
    }
}