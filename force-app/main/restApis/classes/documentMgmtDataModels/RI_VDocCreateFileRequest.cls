/**
 * @description       : Data Model for VDoc Create File Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-10-2024
**/
public without sharing class RI_VDocCreateFileRequest {
    public String cabinetId { get; set; }
    public Blob fileData { get; set; }

    public RI_VDocCreateFileRequest(String cabinetId, Blob fileData) {
        this.cabinetId = cabinetId;
        this.fileData = fileData;
    }
}