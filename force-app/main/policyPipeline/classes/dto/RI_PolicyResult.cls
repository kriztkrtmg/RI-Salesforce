/**
 * @description       : DTO class for individual policy results in bulk actions
 * @author            : Kishan
 * @group             : Policy Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
 **/

public class RI_PolicyResult {
    /**
     * @description Unique identifier of the policy
     */
    @AuraEnabled
    public String policyId { get; set; }

    /**
     * @description Name of the policy
     */
    @AuraEnabled
    public String policyName { get; set; }

    /**
     * @description Name of the associated account
     */
    @AuraEnabled
    public String accountName { get; set; }

    /**
     * @description Indicates whether the operation was successful for this policy
     */
    @AuraEnabled
    public Boolean success { get; set; }

    /**
     * @description Technical error message if the operation failed
     */
    @AuraEnabled
    public String errorMessage { get; set; }

    /**
     * @description Human-readable reason for success or failure
     */
    @AuraEnabled
    public String reason { get; set; }

    /**
     * @description Constructor that initializes a policy result with basic information
     * @param policyId Unique identifier of the policy
     * @param policyName Name of the policy
     * @param accountName Name of the associated account
     */
    public RI_PolicyResult(String policyId, String policyName, String accountName) {
        this.policyId = policyId;
        this.policyName = policyName;
        this.accountName = accountName;
        this.success = false;
        this.errorMessage = '';
        this.reason = '';
    }
}
