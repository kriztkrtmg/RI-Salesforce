/**
 * @description Data Transfer Object (DTO) for holding aggregated policy details
 * including vehicles, schedules, coverages, properties, and related policy types.
 * Used for building coverage gap analysis requests.
 * @author Davleen Kaur
 * @date 2025-09-18
 */
public with sharing class RI_PolicyDetailsResponse {
	public List<VRNA__PL_Vehicle__c> vehicles;
	public VRNA__Policy__c policy;
	public List<VRNA__PL_Schedule__c> schedules;
	public List<VRNA__PL_Coverage_Options__c> coverages;
	public List<VRNA__Policy__c> policies;
	public List<VRNA__Change_Request_Endorsement__c> policyChanges;
	public List<Property__c> properties;
	public Map<String, Object> relatedPolicyTypes;
}
