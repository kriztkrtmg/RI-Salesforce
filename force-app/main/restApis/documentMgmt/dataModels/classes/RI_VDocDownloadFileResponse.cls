/**
 * @description       : Data Model for VDoc Download File Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-12-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocDownloadFileResponse extends RI_VDocApiResponse{
    public String fileData { get; set; }

    public RI_VDocDownloadFileResponse ( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocDownloadFileResponse(String fileData, String message, Integer statusCode) {
        super(message, statusCode);
        this.fileData = fileData;
    }
}