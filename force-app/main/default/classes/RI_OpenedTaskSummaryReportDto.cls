/**
 * @description DTO class for Task Notification parameters
 * @author Sumee
 * @date 2025-12-10
 */
public class RI_OpenedTaskSummaryReportDto {
    public Map<Id, List<Task>> userTaskMap { get; set; }
    public Map<Id, Account> accountMap { get; set; }
    public Map<Id, VRNA__Policy__c> policyMap { get; set; }
    public Map<Id, String> policyBranchManagerEmailMap { get; set; }

    public RI_OpenedTaskSummaryReportDto() {
        this.userTaskMap = new Map<Id, List<Task>>();
        this.accountMap = new Map<Id, Account>();
        this.policyMap = new Map<Id, VRNA__Policy__c>();
        this.policyBranchManagerEmailMap = new Map<Id, String>();
    }
}
