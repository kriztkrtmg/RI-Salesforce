/**
 * @description       : Data Model for VDoc File Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-29-2024
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public without sharing class RI_VDocFileResponse extends RI_VDocApiResponse {
    /**
     * @description The attach key.
     */
    public String attachKey { get; set; }
    /**
     * @description The attach client ID.
     */
    public String attachClientId { get; set; }
    /**
     * @description The gen code.
     */
    @AuraEnabled
    public String genCode { get; set; }
    /**
     * @description The cust code.
     */
    public String custCode { get; set; }
    /**
     * @description The description.
     */
    @AuraEnabled
    public String description { get; set; }
    /**
     * @description The description ID.
     */
    public String descripId { get; set; }
    /**
     * @description The notes.
     */
    @AuraEnabled
    public String notes { get; set; }
    /**
     * @description The data1.
     */
    public String data1 { get; set; }
    /**
     * @description The data2.
     */
    public String data2 { get; set; }
    /**
     * @description The data3.
     */
    public String data3 { get; set; }
    /**
     * @description The data4.
     */
    public String data4 { get; set; }
    /**
     * @description The data5.
     */
    public String data5 { get; set; }
    /**
     * @description The data6.
     */
    public String data6 { get; set; }
    /**
     * @description The data7.
     */
    public String data7 { get; set; }
    /**
     * @description The data8.
     */
    public String data8 { get; set; }
    /**
     * @description The data9.
     */
    public String data9 { get; set; }
    /**
     * @description The data10.
     */
    public String data10 { get; set; }
    /**
     * @description The data11.
     */
    public String data11 { get; set; }
    /**
     * @description The data12.
     */
    public String data12 { get; set; }
    /**
     * @description The data13.
     */
    public String data13 { get; set; }
    /**
     * @description The data14.
     */
    public String data14 { get; set; }
    /**
     * @description The data15.
     */
    public String data15 { get; set; }
    /**
     * @description The data16.
     */
    public String data16 { get; set; }
    /**
     * @description The data17.
     */
    public String data17 { get; set; }
    /**
     * @description The data18.
     */
    public String data18 { get; set; }
    /**
     * @description The data19.
     */
    public String data19 { get; set; }
    /**
     * @description The data20.
     */
    public String data20 { get; set; }
    /**
     * @description The doc ID.
     */
    @AuraEnabled
    public String docId { get; set; }
    /**
     * @description The doc signature.
     */
    public String docSignature { get; set; }
    /**
     * @description The folder ID.
     */
    public String folderId { get; set; }
    /**
     * @description The add who.
     */
    @AuraEnabled
    public String addWho { get; set; }
    /**
     * @description The path.
     */
    public String path { get; set; }
    /**
     * @description The file name.
     */
    @AuraEnabled
    public String fileName { get; set; }
    /**
     * @description The file room ID.
     */
    public String fileRoomId { get; set; }
    /**
     * @description The cabinet ID.
     */
    public String cabinetId { get; set; }
    /**
     * @description The customer design user name.
     */
    public String custDesUserName { get; set; }
    /**
     * @description The edit date.
     */
    @AuraEnabled
    public String editDate { get; set; }
    /**
     * @description The add date.
     */
    @AuraEnabled
    public String addDate { get; set; }

    /**
     * @description Constructor for RI_VDocFileResponse
     * @param message The message.
     * @param statusCode The status code.
     */
    public RI_VDocFileResponse(String message, Integer statusCode) {
        super(message, statusCode);
    }
}
