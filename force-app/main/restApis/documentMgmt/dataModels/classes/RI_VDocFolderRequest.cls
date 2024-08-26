/**
 * @description       : Data Model for VDoc Folder Request
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 08-26-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList , PMD.PropertyNamingConventions')
public without sharing class RI_VDocFolderRequest {
	public String FolderAlias { get; set; }
	public String FolderName {get; set; }
	public String CabinetId { get; set; }

	public RI_VDocFolderRequest(String folderAlias, String folderName, String cabinetId) {
		this.FolderAlias = folderAlias;
		this.FolderName = folderName;
		this.cabinetId = cabinetId;
	}
}
