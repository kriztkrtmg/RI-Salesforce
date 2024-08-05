/**
 * @description       : Data Model for VDoc Create File Request
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-12-2024
 **/
public without sharing class RI_VDocCreateFileRequest {
	public String cabinetId { get; set; }
	public String file { get; set; }
	public String fileName { get; set; }

	public RI_VDocCreateFileRequest(String cabinetId, String file, String fileName) {
		this.cabinetId = cabinetId;
		this.file = file;
		this.fileName = fileName;
	}
}

    public RI_VDocCreateFileRequest(String cabinetId, String file, String fileName) {
        this.cabinetId = cabinetId;
        this.file = file;
        this.fileName = fileName;
    }
}