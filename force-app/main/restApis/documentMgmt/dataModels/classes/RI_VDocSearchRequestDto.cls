/**
 * @description       : Data Model for VDoc Search Request using Builder Pattern
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 06-11-2025
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.EmptyStatementBlock, PMD.ExcessivePublicCount')
public with sharing class RI_VDocSearchRequestDto {
    /**
     * @description The client ID associated with the document attachment
     */
    @AuraEnabled
    public String attachClientId { get; set; }

    /**
     * @description The ID of the cabinet where the document is stored
     */
    @AuraEnabled
    public String cabinetId { get; set; }

    /**
     * @description The Account ID associated with the document (data1)
     */
    @AuraEnabled
    public String data1 { get; set; }

    /**
     * @description The Policy ID associated with the document (data2)
     */
    @AuraEnabled
    public String data2 { get; set; }

    /**
     * @description The Claim ID associated with the document (data3)
     */
    @AuraEnabled
    public String data3 { get; set; }

    /**
     * @description The Task ID associated with the document (data4)
     */
    @AuraEnabled
    public String data4 { get; set; }

    /**
     * @description The Contact ID associated with the document (data5)
     */
    @AuraEnabled
    public String data5 { get; set; }

    /**
     * @description The Contact ID associated with the document (data6)
     */
    @AuraEnabled
    public String data6 { get; set; }

    /**
     * @description The Agency ID associated with the document (data7)
     */
    @AuraEnabled
    public String data7 { get; set; }

    /**
     * @description The Note ID associated with the document (data8)
     */
    @AuraEnabled
    public String data8 { get; set; }

    /**
     * @description The Note ID associated with the document (data9)
     */
    @AuraEnabled
    public String data9 { get; set; }

    /**
     * @description The Note ID associated with the document (data10)
     */
    @AuraEnabled
    public String data10 { get; set; }

    /**
     * @description The Document Request ID associated with the document (data11)
     */
    @AuraEnabled
    public String data11 { get; set; }

    /**
     * @description The Proposed Carrier ID associated with the document (data12)
     */
    @AuraEnabled
    public String data12 { get; set; }

    /**
     * @description The Document ID associated with the document (data13)
     */
    @AuraEnabled
    public String data13 { get; set; }

    /**
     * @description The Note ID associated with the document (data14)
     */
    @AuraEnabled
    public String data14 { get; set; }

    /**
     * @description The Document ID associated with the document (data15)
     */
    @AuraEnabled
    public String data15 { get; set; }

    /**
     * @description The Note ID associated with the document (data16)
     */
    @AuraEnabled
    public String data16 { get; set; }

    /**
     * @description The Note ID associated with the document (data17)
     */
    @AuraEnabled
    public String data17 { get; set; }

    /**
     * @description The Document ID associated with the document (data18)
     */
    @AuraEnabled
    public String data18 { get; set; }

    /**
     * @description The Document ID associated with the document (data19)
     */
    @AuraEnabled
    public String data19 { get; set; }

    /**
     * @description The Document ID associated with the document (data20)
     */
    @AuraEnabled
    public String data20 { get; set; }

    /**
     * @description The generation code for the document type (genCode)
     */
    @AuraEnabled
    public String genCode { get; set; }

    /**
     * @description Keywords for searching the document
     */
    @AuraEnabled
    public String keywords { get; set; }

    /**
     * @description Private constructor to force use of Builder pattern
     */
    private RI_VDocSearchRequestDto() {
        // private constructor to force use of Builder
    }

    /**
     * @description Builder class for constructing RI_VDocSearchRequestDto instances
     */
    public class Builder {
        private RI_VDocSearchRequestDto instance;

        /**
         * @description Constructor for the Builder class
         */
        public Builder() {
            instance = new RI_VDocSearchRequestDto();
        }

        /**
         * @description Sets the attachClientId field
         * @param val The client ID to set
         * @return Builder instance for method chaining
         */
        public Builder withAttachClientId(String val) {
            instance.attachClientId = val;
            return this;
        }

        /**
         * @description Sets the cabinetId field
         * @param val The cabinet ID to set
         * @return Builder instance for method chaining
         */
        public Builder withCabinetId(String val) {
            instance.cabinetId = val;
            return this;
        }

        /**
         * @description Sets the data1 field (Account ID)
         * @param val The Account ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData1(String val) {
            instance.data1 = val;
            return this;
        }

        /**
         * @description Sets the data2 field (Policy ID)
         * @param val The Policy ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData2(String val) {
            instance.data2 = val;
            return this;
        }

        /**
         * @description Sets the data3 field (Claim ID)
         * @param val The Claim ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData3(String val) {
            instance.data3 = val;
            return this;
        }

        /**
         * @description Sets the data4 field (Task ID)
         * @param val The Task ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData4(String val) {
            instance.data4 = val;
            return this;
        }

        /**
         * @description Sets the data5 field (Contact ID)
         * @param val The Contact ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData5(String val) {
            instance.data5 = val;
            return this;
        }

        /**
         * @description Sets the data6 field (Contact ID)
         * @param val The Contact ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData6(String val) {
            instance.data6 = val;
            return this;
        }

        /**
         * @description Sets the data7 field (Agency ID)
         * @param val The Agency ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData7(String val) {
            instance.data7 = val;
            return this;
        }

        /**
         * @description Sets the data8 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData8(String val) {
            instance.data8 = val;
            return this;
        }

        /**
         * @description Sets the data9 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData9(String val) {
            instance.data9 = val;
            return this;
        }

        /**
         * @description Sets the data10 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData10(String val) {
            instance.data10 = val;
            return this;
        }

        /**
         * @description Sets the data11 field (Document Request ID)
         * @param val The Document Request ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData11(String val) {
            instance.data11 = val;
            return this;
        }

        /**
         * @description Sets the data12 field (Proposed Carrier ID)
         * @param val The Proposed Carrier ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData12(String val) {
            instance.data12 = val;
            return this;
        }

        /**
         * @description Sets the data13 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData13(String val) {
            instance.data13 = val;
            return this;
        }

        /**
         * @description Sets the data14 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData14(String val) {
            instance.data14 = val;
            return this;
        }

        /**
         * @description Sets the data15 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData15(String val) {
            instance.data15 = val;
            return this;
        }

        /**
         * @description Sets the data16 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData16(String val) {
            instance.data16 = val;
            return this;
        }

        /**
         * @description Sets the data17 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData17(String val) {
            instance.data17 = val;
            return this;
        }

        /**
         * @description Sets the data18 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData18(String val) {
            instance.data18 = val;
            return this;
        }

        /**
         * @description Sets the data19 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData19(String val) {
            instance.data19 = val;
            return this;
        }

        /**
         * @description Sets the data20 field (Note ID)
         * @param val The Note ID to set
         * @return Builder instance for method chaining
         */
        public Builder withData20(String val) {
            instance.data20 = val;
            return this;
        }

        /**
         * @description Sets the genCode field
         * @param val The generation code to set
         * @return Builder instance for method chaining
         */
        public Builder withGenCode(String val) {
            instance.genCode = val;
            return this;
        }

        /**
         * @description Sets the keywords field
         * @param val The keywords to set
         * @return Builder instance for method chaining
         */
        public Builder withKeywords(String val) {
            instance.keywords = val;
            return this;
        }

        /**
         * @description Builds and returns the RI_VDocSearchRequestDto instance
         * @return The constructed RI_VDocSearchRequestDto instance
         */
        public RI_VDocSearchRequestDto build() {
            return instance;
        }
    }

    /**
     * @description Converts this request to a RI_VDocSearchRequestDto
     * @return RI_VDocSearchRequestDto The converted DTO
     */
    public RI_VDocSearchRequestDto toDto() {
        RI_VDocSearchRequestDto dto = new RI_VDocSearchRequestDto();
        dto.genCode = this.genCode;
        dto.keywords = this.keywords;
        dto.attachClientId = this.attachClientId;
        dto.cabinetId = this.cabinetId;
        dto.data1 = this.data1;
        dto.data2 = this.data2;
        dto.data3 = this.data3;
        dto.data4 = this.data4;
        dto.data5 = this.data5;
        dto.data6 = this.data6;
        dto.data7 = this.data7;
        dto.data8 = this.data8;
        dto.data9 = this.data9;
        dto.data10 = this.data10;
        dto.data11 = this.data11;
        dto.data12 = this.data12;
        dto.data13 = this.data13;
        dto.data14 = this.data14;
        dto.data15 = this.data15;
        dto.data16 = this.data16;
        dto.data17 = this.data17;
        dto.data18 = this.data18;
        dto.data19 = this.data19;
        dto.data20 = this.data20;
        return dto;
    }
}
