// This is the wrapper object for Trucking Opportunity on the Incoming Inbound Lead Request
// from Insured API
@SuppressWarnings('PMD.OneDeclarationPerLine')
@isTest
public with sharing class RI_TruckingOpportunity {
	public String dotNumber, motorCarrierNumber, ownerName, driverLicenseNumber, driverLicenseState, ownerDob;
	public Integer numberOfTrucks, numberOfTrailers, yearsInBusiness, yearsOfExperience;
	public List<RI_Driver> drivers;
	public List<RI_Vehicle> vehicles;
	public RI_Address terminalAddress, mailingAddress;
}
