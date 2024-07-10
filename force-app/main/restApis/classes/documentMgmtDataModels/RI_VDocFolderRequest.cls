/**
 * @description       : Data Model for VDoc Folder Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-11-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocFolderRequest {
    public String folderAlias { get; set; }
    public String fileRoomId { get; set; }
    public String cabinetId { get; set; }
    
    public RI_VDocFolderRequest(String folderAlias, String fileRoomId, String cabinetId ) {
        this.folderAlias = folderAlias;
        this.fileRoomId = fileRoomId;
        this.cabinetId = cabinetId;
    }
}