/**
 * @description       : Data Model for VDoc Upload File Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-10-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocUploadFileRequest {
    public String accountId { get; set; }
    public String accountName { get; set; }
    public String userId { get; set; }
    public String fileType { get; set; }
    public String fileCode { get; set; }
    public String fileName { get; set; }
    public String file { get; set; }
    public String policyId { get; set; }
    public String policyName { get; set; }
    public String notes { get; set; }

    public RI_VDocUploadFileRequest(
        String accountId,
        String accountName,
        String userId,
        String fileType,
        String fileCode,
        String fileName,
        String file,
        String policyId,
        String policyName,
        String notes
        ) {
            this.accountId = accountId;
            this.accountName = accountName;
            this.userId = userId;
            this.fileType = fileType;
            this.fileCode = fileCode;
            this.fileName = fileName;
            this.file = file;
            this.policyId = policyId;
            this.policyName = policyName;
            this.notes = notes;
        }
}
