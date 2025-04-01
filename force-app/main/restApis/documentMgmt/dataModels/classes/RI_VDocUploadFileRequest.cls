/**
 * @description       : Data Model for VDoc Upload File Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-26-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public without sharing class RI_VDocUploadFileRequest {
    public String accountId { get; set; }
    public String accountName { get; set; }
    public String userId { get; set; }
    public String addWho { get; set; }
    public String fileType { get; set; }
    public String fileTypeDesc { get; set; }
    public String fileDesc { get; set; }
    public String fileCode { get; set; }
    public String fileName { get; set; }
    public String file { get; set; }
    public String policyId { get; set; }
    public String policyName { get; set; }
    public String claimId { get; set; }
    public String contactId { get; set; }
    public String taskId { get; set; }
    public String agencyId { get; set; }
    public String docOutreachId { get; set; }
    public String notes { get; set; }
    public String cabinetId { get; set; }
    public String keywords {get; set;}
    public String proposedCarrierId { get; set; }

    public RI_VDocUploadFileRequest(
        String accountId,
        String accountName,
        String userId,
        String addWho,
        String fileType,
        String fileTypeDesc,
        String fileDesc,
        String fileCode,
        String fileName,
        String file,
        String policyId,
        String policyName,
        String claimId,
        String contactId,
        String agencyId,
        String taskId,
        String docOutreachId,
        String proposedCarrierId,
        String notes,
        String cabinetId,
        String keywords
        ) {
            this.accountId = accountId;
            this.accountName = accountName;
            this.userId = userId;
            this.addWho = addWho;
            this.fileType = fileType;
            this.fileTypeDesc = fileTypeDesc;
            this.fileDesc = fileDesc;
            this.fileCode = fileCode;
            this.fileName = fileName;
            this.file = file;
            this.policyId = policyId;
            this.policyName = policyName;
            this.claimId = claimId;
            this.contactId = contactId;
            this.agencyId = agencyId;
            this.taskId = taskId;
            this.docOutreachId = docOutreachId;
            this.notes = notes;
            this.cabinetId = cabinetId;
            this.keywords = keywords;
            this.proposedCarrierId = proposedCarrierId;
        }
}
