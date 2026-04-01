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
    /** @description Contact number */
    public String contactNumber;
    /** @description Partner id */
    public String partnerId;
    /** @description Policy id */
    public String policyId;
    /** @description Queue id */
    public String queueId;
    /** @description Task id */
    public String taskId;
}
