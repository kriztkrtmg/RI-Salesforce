trigger RI_NIPLineOfAuthorityrigger on NIPR_Line_of_Authority__c(before insert) {
	RI_NIPR_Line_of_Authority.execute(Trigger.old, Trigger.new);

}
