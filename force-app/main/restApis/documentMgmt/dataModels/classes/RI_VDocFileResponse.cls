/**
 * @description       : Data Model for VDoc File Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-29-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public without sharing class RI_VDocFileResponse extends RI_VDocApiResponse {
    public String attachKey { get; set; }
    public String attachClientId { get; set; }
    @AuraEnabled
    public String genCode { get; set; }
    public String custCode { get; set; }
    @AuraEnabled
    public String description { get; set; }
    public String descripId { get; set; }
    @AuraEnabled
    public String notes { get; set; }
    public String data1 { get; set; }
    public String data2 { get; set; }
    public String data3 { get; set; }
    public String data4 { get; set; }
    public String data5 { get; set; }
    public String data6 { get; set; }
    public String data7 { get; set; }
    public String data8 { get; set; }
    public String data9 { get; set; }
    public String data10 { get; set; }
    public String data11 { get; set; }
    public String data12 { get; set; }
    public String data13 { get; set; }
    public String data14 { get; set; }
    public String data15 { get; set; }
    public String data16 { get; set; }
    public String data17 { get; set; }
    public String data18 { get; set; }
    public String data19 { get; set; }
    public String data20 { get; set; }
    @AuraEnabled
    public String docId { get; set; }
    public String docSignature { get; set; }
    public String folderId { get; set; }
    @AuraEnabled
    public String addWho { get; set; }
    public String path { get; set; }
    @AuraEnabled
    public String fileName { get; set; }
    public String fileRoomId { get; set; }
    public String cabinetId { get; set; }
    public String custDesUserName { get; set; }
    @AuraEnabled
    public String editDate { get; set; }
    @AuraEnabled
    public String addDate { get; set; }

    public RI_VDocFileResponse(String message, Integer statusCode) {
        super(message, statusCode);
    }

    public class Builder {
        private RI_VDocFileResponse response;

        public Builder(String message, Integer statusCode) {
            response = new RI_VDocFileResponse(message, statusCode);
        }

        public Builder withAttachKey(String attachKey) {
            response.attachKey = attachKey;
            return this;
        }

        public Builder withAttachClientId(String attachClientId) {
            response.attachClientId = attachClientId;
            return this;
        }

        public Builder withGenCode(String genCode) {
            response.genCode = genCode;
            return this;
        }

        public Builder withCustCode(String custCode) {
            response.custCode = custCode;
            return this;
        }

        public Builder withDescription(String description) {
            response.description = description;
            return this;
        }

        public Builder withDescripId(String descripId) {
            response.descripId = descripId;
            return this;
        }

        public Builder withNotes(String notes) {
            response.notes = notes;
            return this;
        }

        public Builder withData1(String data1) {
            response.data1 = data1;
            return this;
        }

        public Builder withData2(String data2) {
            response.data2 = data2;
            return this;
        }

        public Builder withData3(String data3) {
            response.data3 = data3;
            return this;
        }

        public Builder withData4(String data4) {
            response.data4 = data4;
            return this;
        }

        public Builder withData5(String data5) {
            response.data5 = data5;
            return this;
        }

        public Builder withData6(String data6) {
            response.data6 = data6;
            return this;
        }

        public Builder withData7(String data7) {
            response.data7 = data7;
            return this;
        }

        public Builder withData8(String data8) {
            response.data8 = data8;
            return this;
        }

        public Builder withData9(String data9) {
            response.data9 = data9;
            return this;
        }

        public Builder withData10(String data10) {
            response.data10 = data10;
            return this;
        }

        public Builder withData11(String data11) {
            response.data11 = data11;
            return this;
        }

        public Builder withData12(String data12) {
            response.data12 = data12;
            return this;
        }

        public Builder withData13(String data13) {
            response.data13 = data13;
            return this;
        }

        public Builder withData14(String data14) {
            response.data14 = data14;
            return this;
        }

        public Builder withData15(String data15) {
            response.data15 = data15;
            return this;
        }

        public Builder withData16(String data16) {
            response.data16 = data16;
            return this;
        }

        public Builder withData17(String data17) {
            response.data17 = data17;
            return this;
        }

        public Builder withData18(String data18) {
            response.data18 = data18;
            return this;
        }

        public Builder withData19(String data19) {
            response.data19 = data19;
            return this;
        }

        public Builder withData20(String data20) {
            response.data20 = data20;
            return this;
        }

        public Builder withDocId(String docId) {
            response.docId = docId;
            return this;
        }

        public Builder withDocSignature(String docSignature) {
            response.docSignature = docSignature;
            return this;
        }

        public Builder withFolderId(String folderId) {
            response.folderId = folderId;
            return this;
        }

        public Builder withAddWho(String addWho) {
            response.addWho = addWho;
            return this;
        }

        public Builder withPath(String path) {
            response.path = path;
            return this;
        }

        public Builder withFileName(String fileName) {
            response.fileName = fileName;
            return this;
        }

        public Builder withFileRoomId(String fileRoomId) {
            response.fileRoomId = fileRoomId;
            return this;
        }

        public Builder withCabinetId(String cabinetId) {
            response.cabinetId = cabinetId;
            return this;
        }

        public Builder withCustDesUserName(String custDesUserName) {
            response.custDesUserName = custDesUserName;
            return this;
        }

        public Builder withEditDate(String editDate) {
            response.editDate = editDate;
            return this;
        }

        public Builder withAddDate(String addDate) {
            response.addDate = addDate;
            return this;
        }

        public RI_VDocFileResponse build() {
            return response;
        }
    }
}
