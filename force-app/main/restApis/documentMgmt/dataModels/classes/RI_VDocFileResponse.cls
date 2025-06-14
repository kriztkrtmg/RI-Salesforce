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
    @AuraEnabled
    public String genCode { get; set; }
    /**
     * @description The cust code.
     */
    public String custCode { get; set; }
    @AuraEnabled
    /**
     * @description The description.
     */
    public String description { get; set; }
    /**
     * @description The description ID.
     */
    public String descripId { get; set; }
    @AuraEnabled
    /**
     * @description The notes.
     */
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

    /**
     * @description Builder class for RI_VDocFileResponse
     */
    public class Builder {
        private RI_VDocFileResponse response;

        /**
         * @description Constructor for Builder
         * @param message The message.
         * @param statusCode The status code.
         */
        public Builder(String message, Integer statusCode) {
            response = new RI_VDocFileResponse(message, statusCode);
        }

        /**
         * @description With attach key.
         * @param attachKey The attach key.
         * @return The builder.
         */
        public Builder withAttachKey(String attachKey) {
            response.attachKey = attachKey;
            return this;
        }

        /**
         * @description With attach client ID.
         * @param attachClientId The attach client ID.
         * @return The builder.
         */
        public Builder withAttachClientId(String attachClientId) {
            response.attachClientId = attachClientId;
            return this;
        }

        /**
         * @description With gen code.
         * @param genCode The gen code.
         * @return The builder.
         */
        public Builder withGenCode(String genCode) {
            response.genCode = genCode;
            return this;
        }

        /**
         * @description With cust code.
         * @param custCode The cust code.
         * @return The builder.
         */
        public Builder withCustCode(String custCode) {
            response.custCode = custCode;
            return this;
        }

        /**
         * @description With description.
         * @param description The description.
         * @return The builder.
         */
        public Builder withDescription(String description) {
            response.description = description;
            return this;
        }

        /**
         * @description With description ID.
         * @param descripId The description ID.
         * @return The builder.
         */
        public Builder withDescripId(String descripId) {
            response.descripId = descripId;
            return this;
        }

        /**
         * @description With notes.
         * @param notes The notes.
         * @return The builder.
         */
        public Builder withNotes(String notes) {
            response.notes = notes;
            return this;
        }

        /**
         * @description With data1.
         * @param data1 The data1.
         * @return The builder.
         */
        public Builder withData1(String data1) {
            response.data1 = data1;
            return this;
        }

        /**
         * @description With data2.
         * @param data2 The data2.
         * @return The builder.
         */
        public Builder withData2(String data2) {
            response.data2 = data2;
            return this;
        }

        /**
         * @description With data3.
         * @param data3 The data3.
         * @return The builder.
         */
        public Builder withData3(String data3) {
            response.data3 = data3;
            return this;
        }

        /**
         * @description With data4.
         * @param data4 The data4.
         * @return The builder.
         */
        public Builder withData4(String data4) {
            response.data4 = data4;
            return this;
        }

        /**
         * @description With data5.
         * @param data5 The data5.
         * @return The builder.
         */
        public Builder withData5(String data5) {
            response.data5 = data5;
            return this;
        }

        /**
         * @description With data6.
         * @param data6 The data6.
         * @return The builder.
         */
        public Builder withData6(String data6) {
            response.data6 = data6;
            return this;
        }

        /**
         * @description With data7.
         * @param data7 The data7.
         * @return The builder.
         */
        public Builder withData7(String data7) {
            response.data7 = data7;
            return this;
        }

        /**
         * @description With data8.
         * @param data8 The data8.
         * @return The builder.
         */
        public Builder withData8(String data8) {
            response.data8 = data8;
            return this;
        }

        /**
         * @description With data9.
         * @param data9 The data9.
         * @return The builder.
         */
        public Builder withData9(String data9) {
            response.data9 = data9;
            return this;
        }

        /**
         * @description With data10.
         * @param data10 The data10.
         * @return The builder.
         */
        public Builder withData10(String data10) {
            response.data10 = data10;
            return this;
        }

        /**
         * @description With data11.
         * @param data11 The data11.
         * @return The builder.
         */
        public Builder withData11(String data11) {
            response.data11 = data11;
            return this;
        }

        /**
         * @description With data12.
         * @param data12 The data12.
         * @return The builder.
         */
        public Builder withData12(String data12) {
            response.data12 = data12;
            return this;
        }

        /**
         * @description With data13.
         * @param data13 The data13.
         * @return The builder.
         */
        public Builder withData13(String data13) {
            response.data13 = data13;
            return this;
        }

        /**
         * @description With data14.
         * @param data14 The data14.
         * @return The builder.
         */
        public Builder withData14(String data14) {
            response.data14 = data14;
            return this;
        }

        /**
         * @description With data15.
         * @param data15 The data15.
         * @return The builder.
         */
        public Builder withData15(String data15) {
            response.data15 = data15;
            return this;
        }

        /**
         * @description With data16.
         * @param data16 The data16.
         * @return The builder.
         */
        public Builder withData16(String data16) {
            response.data16 = data16;
            return this;
        }

        /**
         * @description With data17.
         * @param data17 The data17.
         * @return The builder.
         */
        public Builder withData17(String data17) {
            response.data17 = data17;
            return this;
        }

        /**
         * @description With data18.
         * @param data18 The data18.
         * @return The builder.
         */
        public Builder withData18(String data18) {
            response.data18 = data18;
            return this;
        }

        /**
         * @description With data19.
         * @param data19 The data19.
         * @return The builder.
         */
        public Builder withData19(String data19) {
            response.data19 = data19;
            return this;
        }

        /**
         * @description With data20.
         * @param data20 The data20.
         * @return The builder.
         */
        public Builder withData20(String data20) {
            response.data20 = data20;
            return this;
        }

        /**
         * @description With doc ID.
         * @param docId The doc ID.
         * @return The builder.
         */
        public Builder withDocId(String docId) {
            response.docId = docId;
            return this;
        }

        /**
         * @description With doc signature.
         * @param docSignature The doc signature.
         * @return The builder.
         */
        public Builder withDocSignature(String docSignature) {
            response.docSignature = docSignature;
            return this;
        }

        /**
         * @description With folder ID.
         * @param folderId The folder ID.
         * @return The builder.
         */
        public Builder withFolderId(String folderId) {
            response.folderId = folderId;
            return this;
        }

        /**
         * @description With add who.
         * @param addWho The add who.
         * @return The builder.
         */
        public Builder withAddWho(String addWho) {
            response.addWho = addWho;
            return this;
        }

        /**
         * @description With path.
         * @param path The path.
         * @return The builder.
         */
        public Builder withPath(String path) {
            response.path = path;
            return this;
        }

        /**
         * @description With file name.
         * @param fileName The file name.
         * @return The builder.
         */
        public Builder withFileName(String fileName) {
            response.fileName = fileName;
            return this;
        }

        /**
         * @description With file room ID.
         * @param fileRoomId The file room ID.
         * @return The builder.
         */
        public Builder withFileRoomId(String fileRoomId) {
            response.fileRoomId = fileRoomId;
            return this;
        }

        /**
         * @description With cabinet ID.
         * @param cabinetId The cabinet ID.
         * @return The builder.
         */
        public Builder withCabinetId(String cabinetId) {
            response.cabinetId = cabinetId;
            return this;
        }

        /**
         * @description With customer design user name.
         * @param custDesUserName The customer design user name.
         * @return The builder.
         */
        public Builder withCustDesUserName(String custDesUserName) {
            response.custDesUserName = custDesUserName;
            return this;
        }

        /**
         * @description With edit date.
         * @param editDate The edit date.
         * @return The builder.
         */
        public Builder withEditDate(String editDate) {
            response.editDate = editDate;
            return this;
        }

        /**
         * @description With add date.
         * @param addDate The add date.
         * @return The builder.
         */
        public Builder withAddDate(String addDate) {
            response.addDate = addDate;
            return this;
        }

        /**
         * @description Build the response.
         * @return The response.
         */
        public RI_VDocFileResponse build() {
            return response;
        }
    }
}
