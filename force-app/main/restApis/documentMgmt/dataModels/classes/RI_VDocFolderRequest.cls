/**
 * @description       : Data Model for VDoc Folder Request
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 08-26-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocFolderRequest {
	public String folderAlias { get; set; }
	public String folderName {get; set; }
	public String cabinetId { get; set; }

	public RI_VDocFolderRequest(String folderAlias, String folderName, String cabinetId) {
		this.folderAlias = folderAlias;
		this.folderName = folderName;
		this.cabinetId = cabinetId;
	}
    
    // Method to convert the class to JSON with capitalized keys
    public String toCapitalizedJson() {
        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();
        gen.writeStringField('FolderAlias', folderAlias);
        gen.writeStringField('FolderName', folderName);
        gen.writeStringField('CabinetId', cabinetId);
        gen.writeEndObject();
        return gen.getAsString();
    }
}
