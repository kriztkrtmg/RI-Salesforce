/**
 * @description       : Data Model for VDoc Folder Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-11-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocFolderResponse extends RI_VDocApiResponse {
	public String folderId { get; set; }
	public String folderName { get; set; }
	public String folderAlias { get; set; }
	public String parentFolderId { get; set; }
	public String fileRoomId { get; set; }
	public String cabinetId { get; set; }
	public String status { get; set; }

	public RI_VDocFolderResponse(String message, Integer statusCode) {
		super(message, statusCode);
	}

	public RI_VDocFolderResponse(
		String folderId,
		String folderName,
		String folderAlias,
		String parentFolderId,
		String fileRoomId,
		String cabinetId,
		String status,
		String message,
		Integer statusCode
	) {
		super(message, statusCode);
		this.folderId = folderId;
		this.folderName = folderName;
		this.folderAlias = folderAlias;
		this.parentFolderId = parentFolderId;
		this.fileRoomId = fileRoomId;
		this.cabinetId = cabinetId;
		this.status = status;
	}
}

    public RI_VDocFolderResponse(String folderId, String folderName, String folderAlias, 
            String parentFolderId, String fileRoomId, String cabinetId, String status, String message, Integer statusCode) {
        super(message, statusCode);
        this.folderId = folderId;
        this.folderName = folderName;
        this.folderAlias = folderAlias;
        this.parentFolderId = parentFolderId;
        this.fileRoomId = fileRoomId;
        this.cabinetId = cabinetId;
        this.status = status;
    }
}