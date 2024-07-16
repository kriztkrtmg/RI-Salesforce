/**
 * @description       : Data Model for VDoc GenCode Map Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-16-2024
**/
public without sharing class RI_VDocGenCodeMapResponse extends RI_VDocApiResponse {
    public Map<String, String> codes { get; set; }

    public RI_VDocGenCodeMapResponse ( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocGenCodeMapResponse(Map<String, String> codes
        , String message, Integer statusCode) {
        super(message, statusCode);
        this.codes = codes;
    }
}