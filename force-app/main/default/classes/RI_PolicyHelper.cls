/**
 * @description       : Helper class for creating and managing policies
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : Policy
 * @last modified on  : 04-25-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public with sharing class RI_PolicyHelper {
    @AuraEnabled
    public static String createPolicy(Map<String, Object> policyData) {
        try {
            // Get the account
            Account account = [SELECT Id, Name FROM Account WHERE Id = :(String)policyData.get('accountId')];
            
            // Create the policy record
            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.VRNA__Account__c = account.Id;
            
            // Set business information
            Map<String, Object> businessInfo = (Map<String, Object>)policyData.get('businessInfo');
            policy.Business_Name__c = (String)businessInfo.get('businessName');
            policy.DBA__c = (String)businessInfo.get('dba');
            policy.Phone_Number__c = (String)businessInfo.get('phoneNumber');
            policy.Terminal_Address__c = (String)businessInfo.get('terminalAddress');
            policy.Mailing_Address__c = (String)businessInfo.get('mailingAddress');
            policy.Years_in_Business__c = (Decimal)businessInfo.get('yearsInBusiness');
            
            // Set owner information
            Map<String, Object> ownerInfo = (Map<String, Object>)policyData.get('ownerInfo');
            policy.DOT_Number__c = (String)ownerInfo.get('dotNumber');
            policy.MC_Number__c = (String)ownerInfo.get('mcNumber');
            policy.Owner_Name__c = (String)ownerInfo.get('ownerName');
            policy.Owner_DOB__c = (Date)ownerInfo.get('ownerDob');
            policy.FEIN_Tax_ID__c = (String)ownerInfo.get('feinTaxId');
            policy.Owner_Phone_Number__c = (String)ownerInfo.get('ownerPhoneNumber');
            policy.Owner_Address__c = (String)ownerInfo.get('ownerAddress');
            policy.Owner_Years_Experience__c = (Decimal)ownerInfo.get('ownerYearsExperience');
            policy.Owner_License_Number__c = (String)ownerInfo.get('ownerLicenseNumber');
            policy.Owner_License_State__c = (String)ownerInfo.get('ownerLicenseState');
            
            // Set coverage information
            Map<String, Object> coverageInfo = (Map<String, Object>)policyData.get('coverageInfo');
            policy.Radius_of_Operation__c = (Decimal)coverageInfo.get('radiusOfOperation');
            policy.Unlimited_Coverage__c = (Boolean)coverageInfo.get('unlimitedCoverage');
            policy.Motor_Truck_Cargo_Limit__c = (Decimal)coverageInfo.get('motorTruckCargoLimit');
            policy.Commodities_Hauled__c = (String)coverageInfo.get('commoditiesHauled');
            policy.Trailer_Interchange_Limit__c = (Decimal)coverageInfo.get('trailerInterchangeLimit');
            policy.Non_Owned_Trailer_Limit__c = (Decimal)coverageInfo.get('nonOwnedTrailerLimit');
            policy.General_Liability_Coverage__c = (Decimal)coverageInfo.get('generalLiabilityCoverage');
            
            insert policy;
            
            // Create vehicle records
            List<Vehicles__c> vehicles = new List<Vehicles__c>();
            List<Map<String, Object>> vehicleList = (List<Map<String, Object>>)policyData.get('vehicles');
            for (Map<String, Object> vehicleData : vehicleList) {
                Vehicles__c vehicle = new Vehicles__c();
                vehicle.Policy__c = policy.Id;
                vehicle.Type__c = (String)vehicleData.get('type');
                vehicle.Year__c = (Decimal)vehicleData.get('year');
                vehicle.Make__c = (String)vehicleData.get('make');
                vehicle.Model__c = (String)vehicleData.get('model');
                vehicle.VIN__c = (String)vehicleData.get('vin');
                vehicle.Value__c = (Decimal)vehicleData.get('value');
                vehicles.add(vehicle);
            }
            insert vehicles;
            
            // Create driver records
            List<Driver__c> drivers = new List<Driver__c>();
            List<Map<String, Object>> driverList = (List<Map<String, Object>>)policyData.get('drivers');
            for (Map<String, Object> driverData : driverList) {
                Driver__c driver = new Driver__c();
                driver.Policy__c = policy.Id;
                driver.Name = (String)driverData.get('name');
                driver.Date_of_Birth__c = (Date)driverData.get('dob');
                driver.Date_of_Hire__c = (Date)driverData.get('doh');
                driver.License_Number__c = (String)driverData.get('licenseNumber');
                driver.License_State__c = (String)driverData.get('licenseState');
                driver.Years_of_Experience__c = (Decimal)driverData.get('yearsExperience');
                drivers.add(driver);
            }
            insert drivers;
            
            return policy.Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
} 