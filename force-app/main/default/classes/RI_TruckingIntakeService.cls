/**
 * @description       : Service class for trucking intake operations
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : Policy
 * @last modified on  : 04-25-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public with sharing class RI_TruckingIntakeService {
    public static void updateAccountWithBusinessInfo(Account account, Map<String, Object> businessInfo) {
        account.Business_Name__c = (String)businessInfo.get('businessName');
        account.DBA__c = (String)businessInfo.get('dba');
        account.Phone = (String)businessInfo.get('phoneNumber');
        account.ShippingStreet = (String)businessInfo.get('terminalAddress');
        account.BillingStreet = (String)businessInfo.get('mailingAddress');
        account.Years_in_Business__c = (Decimal)businessInfo.get('yearsInBusiness');
    }

    public static void updateAccountWithOwnerInfo(Account account, Map<String, Object> ownerInfo) {
        account.DOT_Number__c = (String)ownerInfo.get('dotNumber');
        account.MC_Number__c = (String)ownerInfo.get('mcNumber');
        account.VRNA__First_Named_Insured__c = (String)ownerInfo.get('ownerName');
        account.VRNA__Date_of_Birth__c = (Date)ownerInfo.get('ownerDob');
        account.FEIN_Tax_ID__c = (String)ownerInfo.get('feinTaxId');
        account.VRNA__Phone__c = (String)ownerInfo.get('ownerPhoneNumber');
        account.VRNA__Address_1__c = (String)ownerInfo.get('ownerAddress');
        account.Years_of_Experience__c = (Decimal)ownerInfo.get('ownerYearsExperience');
        account.License_Number__c = (String)ownerInfo.get('ownerLicenseNumber');
        account.License_State__c = (String)ownerInfo.get('ownerLicenseState');
    }

    public static VRNA__Policy__c createPolicyWithCoverageInfo(Id accountId, Map<String, Object> coverageInfo) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = accountId;
        policy.Radius_of_Operation__c = (Decimal)coverageInfo.get('radiusOfOperation');
        policy.Unlimited_Coverage__c = (Boolean)coverageInfo.get('unlimitedCoverage');
        policy.Motor_Truck_Cargo_Limit__c = (Decimal)coverageInfo.get('motorTruckCargoLimit');
        policy.Commodities_Hauled__c = (String)coverageInfo.get('commoditiesHauled');
        policy.Trailer_Interchange_Limit__c = (Decimal)coverageInfo.get('trailerInterchangeLimit');
        policy.Non_Owned_Trailer_Limit__c = (Decimal)coverageInfo.get('nonOwnedTrailerLimit');
        policy.General_Liability_Coverage__c = (Decimal)coverageInfo.get('generalLiabilityCoverage');
        return policy;
    }

    public static List<Vehicles__c> createVehicles(Id policyId, List<Map<String, Object>> vehicleList) {
        List<Vehicles__c> vehicles = new List<Vehicles__c>();
        for (Map<String, Object> vehicleData : vehicleList) {
            Vehicles__c vehicle = new Vehicles__c();
            vehicle.Policy__c = policyId;
            vehicle.Type__c = (String)vehicleData.get('type');
            vehicle.Year__c = (Decimal)vehicleData.get('year');
            vehicle.Make__c = (String)vehicleData.get('make');
            vehicle.Model__c = (String)vehicleData.get('model');
            vehicle.VIN__c = (String)vehicleData.get('vin');
            vehicle.Value__c = (Decimal)vehicleData.get('value');
            vehicles.add(vehicle);
        }
        return vehicles;
    }

    public static List<Driver__c> createDrivers(Id policyId, List<Map<String, Object>> driverList) {
        List<Driver__c> drivers = new List<Driver__c>();
        for (Map<String, Object> driverData : driverList) {
            Driver__c driver = new Driver__c();
            driver.Policy__c = policyId;
            driver.Name = (String)driverData.get('name');
            driver.Date_of_Birth__c = (Date)driverData.get('dob');
            driver.Date_of_Hire__c = (Date)driverData.get('doh');
            driver.License_Number__c = (String)driverData.get('licenseNumber');
            driver.License_State__c = (String)driverData.get('licenseState');
            driver.Years_of_Experience__c = (Decimal)driverData.get('yearsExperience');
            drivers.add(driver);
        }
        return drivers;
    }
} 