/**
 * @description       : 
 * @author            : Binod
 * @group             : 
 * @last modified on  : 10-14-2024
**/
public with sharing class RI_PolicyDetailsResponse {
	public List<VRNA__PL_Vehicle__c> vehicles;
	public VRNA__Policy__c policy;
	public List<VRNA__PL_Schedule__c> schedules;
	public List<VRNA__PL_Coverage_Options__c> coverages;
	public List<VRNA__Policy__c> policies;
	public List<VRNA__Change_Request_Endorsement__c> policyChanges;
	public List<VRNA__Additional_Interest_PL_Schedule_Junction__c> additionalInterests;
}
