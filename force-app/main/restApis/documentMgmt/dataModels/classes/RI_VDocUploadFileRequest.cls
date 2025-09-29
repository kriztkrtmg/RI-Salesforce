/**
 * @description       : Data Model for VDoc Upload File Request using Builder Pattern
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 09-05-2025
 **/
@SuppressWarnings('PMD.EmptyStatementBlock, PMD.ExcessivePublicCount')
public without sharing class RI_VDocUploadFileRequest {
    /**
     * @description Account ID
     */
    public String accountId { get; set; }
    /**
     * @description Account Name
     */
    public String accountName { get; set; }
    /**
     * @description User ID
     */
    public String userId { get; set; }
    /**
     * @description File Type
     */
    public String fileType { get; set; }
    /**
     * @description File Type Description
     */
    public String fileTypeDesc { get; set; }
    /**
     * @description File Description
     */
    public String fileDesc { get; set; }
    /**
     * @description File Code
     */
    public String fileCode { get; set; }

    /**
     * @description File Name
     */
    public String fileName { get; set; }
    /**
     * @description File
     */
    public String file { get; set; }
    /**
     * @description Policy ID
     */
    public String policyId { get; set; }
    /**
     * @description Policy Name
     */
    public String policyName { get; set; }
    /**
     * @description Claim ID
     */
    public String claimId { get; set; }
    /**
     * @description Contact ID
     */
    public String contactId { get; set; }
    /**
     * @description Note ID
     */
    public String noteId { get; set; }
    /**
     * @description Task ID
     */
    public String taskId { get; set; }
    /**
     * @description Agency ID
     */
    public String agencyId { get; set; }
    /**
     * @description Doc Outreach ID
     */
    public String docOutreachId { get; set; }
    /**
     * @description Notes
     */
    public String notes { get; set; }

    /**
     * @description Add Who
     */
    public String addWho { get; set; }

    /**
     * @description Keywords
     */
    public String keywords { get; set; }
    /**
     * @description Proposed Carrier ID
     */
    public String proposedCarrierId { get; set; }
    /**
     * @description Cabinet ID
     */
    public String cabinetId { get; set; }
    /**
     * @description Gen Code
     */
    public String genCode { get; set; }
    /**
     * @description Data 13
     */
    public String underwritingSubmissionId { get; set; }
    /**
     * @description Constructor for RI_VDocUploadFileRequest
     */
    public RI_VDocUploadFileRequest() {
        //  constructor to force use of builder
    }
    /**
     * @description Builder class for RI_VDocUploadFileRequest
     */
    @SuppressWarnings('PMD.ExcessivePublicCount')
    public class Builder {
        /**
         * @description Instance of RI_VDocUploadFileRequest
         */
        public RI_VDocUploadFileRequest instance;
        /**
         * @description Constructor for Builder
         */
        public Builder() {
            instance = new RI_VDocUploadFileRequest();
        }

        /**
         * @description With Account ID
         * @param accountId The account ID
         * @return The builder
         */
        public Builder withAccountId(String accountId) {
            instance.accountId = accountId;
            return this;
        }

        /**
         * @description With Account Name
         * @param accountName The account name
         * @return The builder
         */
        public Builder withAccountName(String accountName) {
            instance.accountName = accountName;
            return this;
        }

        /**
         * @description With User ID
         * @param userId The user ID
         * @return The builder
         */
        public Builder withUserId(String userId) {
            instance.userId = userId;
            return this;
        }

        /**
         * @description With Add Who
         * @param addWho The add who
         * @return The builder
         */
        public Builder withAddWho(String addWho) {
            instance.addWho = addWho;
            return this;
        }

        /**
         * @description With File Type
         * @param fileType The file type
         * @return The builder
         */
        public Builder withFileType(String fileType) {
            instance.fileType = fileType;
            return this;
        }

        /**
         * @description With File Type Description
         * @param fileTypeDesc The file type description
         * @return The builder
         */
        public Builder withFileTypeDesc(String fileTypeDesc) {
            instance.fileTypeDesc = fileTypeDesc;
            return this;
        }

        /**
         * @description With File Description
         * @param fileDesc The file description
         * @return The builder
         */
        public Builder withFileDesc(String fileDesc) {
            instance.fileDesc = fileDesc;
            return this;
        }

        /**
         * @description With File Code
         * @param fileCode The file code
         * @return The builder
         */
        public Builder withFileCode(String fileCode) {
            instance.fileCode = fileCode;
            return this;
        }

        /**
         * @description With File Name
         * @param fileName The file name
         * @return The builder
         */
        public Builder withFileName(String fileName) {
            instance.fileName = fileName;
            return this;
        }

        /**
         * @description With File
         * @param file The file
         * @return The builder
         */
        public Builder withFile(String file) {
            instance.file = file;
            return this;
        }

        /**
         * @description With Policy ID
         * @param policyId The policy ID
         * @return The builder
         */
        public Builder withPolicyId(String policyId) {
            instance.policyId = policyId;
            return this;
        }

        /**
         * @description With Policy Name
         * @param policyName The policy name
         * @return The builder
         */
        public Builder withPolicyName(String policyName) {
            instance.policyName = policyName;
            return this;
        }

        /**
         * @description With Claim ID
         * @param claimId The claim ID
         * @return The builder
         */
        public Builder withClaimId(String claimId) {
            instance.claimId = claimId;
            return this;
        }

        /**
         * @description With Contact ID
         * @param contactId The contact ID
         * @return The builder
         */
        public Builder withContactId(String contactId) {
            instance.contactId = contactId;
            return this;
        }

        /**
         * @description With Task ID
         * @param taskId The task ID
         * @return The builder
         */
        public Builder withTaskId(String taskId) {
            instance.taskId = taskId;
            return this;
        }

        /**
         * @description With Agency ID
         * @param agencyId The agency ID
         * @return The builder
         */
        public Builder withAgencyId(String agencyId) {
            instance.agencyId = agencyId;
            return this;
        }

        /**
         * @description With Doc Outreach ID
         * @param docOutreachId The doc outreach ID
         * @return The builder
         */
        public Builder withDocOutreachId(String docOutreachId) {
            instance.docOutreachId = docOutreachId;
            return this;
        }

        /**
         * @description With Notes
         * @param notes The notes
         * @return The builder
         */
        public Builder withNotes(String notes) {
            instance.notes = notes;
            return this;
        }

        /**
         * @description With Cabinet ID
         * @param cabinetId The cabinet ID
         * @return The builder
         */
        public Builder withCabinetId(String cabinetId) {
            instance.cabinetId = cabinetId;
            return this;
        }

        /**
         * @description With Keywords
         * @param keywords The keywords
         * @return The builder
         */
        public Builder withKeywords(String keywords) {
            instance.keywords = keywords;
            return this;
        }

        /**
         * @description With Proposed Carrier ID
         * @param proposedCarrierId The proposed carrier ID
         * @return The builder
         */
        public Builder withProposedCarrierId(String proposedCarrierId) {
            instance.proposedCarrierId = proposedCarrierId;
            return this;
        }

        /**
         * @description Build the RI_VDocUploadFileRequest
         * @return The RI_VDocUploadFileRequest
         */
        public RI_VDocUploadFileRequest build() {
            return instance;
        }

        /**
         * @description With Note ID
         * @param noteId The note ID
         * @return The builder
         */
        public Builder withNoteId(String noteId) {
            instance.noteId = noteId;
            return this;
        }

        /**
         * @description With Gen Code
         * @param genCode The gen code
         * @return The builder
         */
        public Builder withGenCode(String genCode) {
            instance.genCode = genCode;
            return this;
        }

        /**
         * @description With Underwriting Submission ID
         * @param underwritingSubmissionId The underwriting submission ID
         * @return The builder
         */
        public Builder withUnderwritingSubmissionId(String underwritingSubmissionId) {
            instance.underwritingSubmissionId = underwritingSubmissionId;
            return this;
        }
    }
}
