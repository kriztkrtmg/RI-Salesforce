@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdateAssetsBatch implements Database.Batchable<sObject>, Database.Stateful {
    Map<String, Id> accountMap = new Map<String, Id>();
    Map<String, Id> driverMap = new Map<String, Id>();
    Map<String, Id> vehicleMap = new Map<String, Id>();
    Map<String, Id> propertyMap = new Map<String, Id>();

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query for Account records where Legacy_AccountId__c is not null
        return Database.getQueryLocator('SELECT Id, Legacy_AccountId__c FROM Account WHERE Legacy_AccountId__c != null');
    }

    public void execute(Database.BatchableContext bc, List<Account> scope) {
        // Populate accountMap with Account records based on Legacy_AccountId__c
        for (Account acc : scope) {
            if(acc.Legacy_AccountId__c != null){
            accountMap.put(acc.Legacy_AccountId__c, acc.Id);
            }
        }

        // Query for Driver__c records where Legacy_AccountId__c is in the accountMap keys
        List<Driver__c> drivers = [SELECT Id, Legacy_DriverId__c, Account__c, Legacy_AccountId__c FROM Driver__c WHERE Legacy_AccountId__c IN :accountMap.keySet()];

        // Update Driver__c records with the corresponding Account Id
        for (Driver__c driver : drivers) {
            if (driver.Legacy_AccountId__c != null){
            driver.Account__c = accountMap.get(driver.Legacy_AccountId__c);
            driverMap.put(driver.Legacy_DriverId__c, driver.Id);
            }
        }
        update drivers; // Update Driver__c records

        // Query for Vehicle__c records where Legacy_AccountId__c is in the accountMap keys
        List<Vehicle__c> vehicles = [SELECT Id, Legacy_VehicleId__c, Account__c, Legacy_AccountId__c, Primary_Driver__c, Legacy_Primary_DriverId__c FROM Vehicle__c WHERE Legacy_AccountId__c IN :accountMap.keySet()];

        // Update Vehicle__c records with the corresponding Account and Primary_Driver Ids
        for (Vehicle__c vehicle : vehicles) {
            if (vehicle.Legacy_AccountId__c != null){
            vehicle.Account__c = accountMap.get(vehicle.Legacy_AccountId__c);
            vehicle.Primary_Driver__c = driverMap.get(vehicle.Legacy_Primary_DriverId__c);
            vehicleMap.put(vehicle.Legacy_VehicleId__c, vehicle.Id);
            }
        }
        update vehicles; // Update Vehicle__c records

        // Query for Property__c records where Legacy_AccountId__c is in the accountMap keys
        List<Property__c> properties = [SELECT Id, Legacy_PropertyId__c, Account__c, Legacy_AccountId__c FROM Property__c WHERE Legacy_AccountId__c IN :accountMap.keySet()];

        // Update Property__c records with the corresponding Account Id
        for (Property__c property : properties) {
            if (property.Legacy_AccountId__c != null){
            property.Account__c = accountMap.get(property.Legacy_AccountId__c);
            propertyMap.put(property.Legacy_PropertyId__c, property.Id);
            }
        }
        update properties; // Update Property__c records
    }
    public void finish(Database.BatchableContext bc) {
        //do nothing
        }
}