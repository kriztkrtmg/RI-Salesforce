/**
 * @description       : Data Model for VDoc Create Folder Request
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-08-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocCreateFolderRequest {
	public String folderName { get; set; }
	public String folderAlias { get; set; }
	public String parentFolderId { get; set; }
	public String fileRoomId { get; set; }
	public String cabinetId { get; set; }

	public RI_VDocCreateFolderRequest(
		String folderName,
		String folderAlias,
		String parentFolderId,
		String fileRoomId,
		String cabinetId
	) {
		this.folderName = folderName;
		this.folderAlias = folderAlias;
		this.parentFolderId = parentFolderId;
		this.fileRoomId = fileRoomId;
		this.cabinetId = cabinetId;
	}
}

    public RI_VDocCreateFolderRequest(String folderName, String folderAlias, 
            String parentFolderId, String fileRoomId, String cabinetId) {
        this.folderName = folderName;
        this.folderAlias = folderAlias;
        this.parentFolderId = parentFolderId;
        this.fileRoomId = fileRoomId;
        this.cabinetId = cabinetId;
    }
}