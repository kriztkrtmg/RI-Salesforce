// This is the wrapper object for Trucking Opportunity on the Incoming Inbound Lead Request
// from Insured API
@SuppressWarnings('PMD.OneDeclarationPerLine')
@isTest
public with sharing class RI_TruckingOpportunity {
    public String dotNumber, motorCarrierNumber;
    public Integer numberOfTrucks, numberOfTrailers;
    public String driverLicenseNumber, driverLicenseState, fein;

    public RI_TruckCoverage truckCoverage;

    public List<RI_Driver> drivers;
    public List<RI_Vehicle> vehicles;

    public RI_Address physicalAddress;

    public class RI_TruckCoverage {
        public Decimal motorTruckCargoLimit, trailerInterchangeLimit, nonOwnedTrailerLimit;
        public String commoditiesHauled, radiusOfOperation, combinedSingleLimit;
        public Decimal generalLiabilityCoverage;
    }
}
