/**
 * @description
 * Data Transfer Object for call request information.
 * Contains all necessary fields for initiating an outbound call.
 */
public with sharing class RI_CallRequestDTO {
    public String accountId;
    public String accountName;
    public String agentId;
    public String callerId;
    public String callSource;
    public String contactNumber;
    public String partnerId;
    public String policyId;
    public String queueId;
    public String taskId;
}
