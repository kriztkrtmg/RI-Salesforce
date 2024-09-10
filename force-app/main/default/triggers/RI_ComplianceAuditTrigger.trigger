/**
 * @description       : Trigger for Compliance_Audit__c object
 * @author            : Ranjan Koirala
 * @last modified on  : 09-05-2024
 **/
trigger RI_ComplianceAuditTrigger on Compliance_Audit__c(after update) {
	RI_Compliance_Audit.execute(Trigger.old, Trigger.new);
}
