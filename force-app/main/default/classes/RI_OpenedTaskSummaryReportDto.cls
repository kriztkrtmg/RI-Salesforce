/**
 * @description DTO class for Task Notification parameters
 * @author Sumee
 * @date 2025-12-10
 */
public class RI_OpenedTaskSummaryReportDto {
    /**
     * @description Map of User IDs to their associated Task lists
     */
    public Map<Id, List<Task>> userTaskMap { get; set; }

    /**
     * @description Map of Account IDs to Account records
     */
    public Map<Id, Account> accountMap { get; set; }

    /**
     * @description Map of Policy IDs to Policy records
     */
    public Map<Id, VRNA__Policy__c> policyMap { get; set; }

    /**
     * @description Map of Policy IDs to Branch Manager email addresses
     */
    public Map<Id, String> policyBranchManagerEmailMap { get; set; }

    /**
     * @description Default constructor that initializes all maps to empty collections
     */
    public RI_OpenedTaskSummaryReportDto() {
        this.userTaskMap = new Map<Id, List<Task>>();
        this.accountMap = new Map<Id, Account>();
        this.policyMap = new Map<Id, VRNA__Policy__c>();
        this.policyBranchManagerEmailMap = new Map<Id, String>();
    }
}
