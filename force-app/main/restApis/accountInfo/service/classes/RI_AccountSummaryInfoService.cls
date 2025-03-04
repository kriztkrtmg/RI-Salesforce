/**
 * @description : Service class for fetching Account Summary Information
 * @author      : ArijeetC
 * @last modified on : 03-02-2025
 **/
public without sharing class RI_AccountSummaryInfoService {
    
    @AuraEnabled
    public static RI_AccountInfoResponse getAccountSummaryInfo(String accountId) {
        RI_AccountInfoResponse response = new RI_AccountInfoResponse();
        
        try {
            // Check CRUD permissions first
            if (!Schema.sObjectType.Account.isAccessible()) {
                Logger.error('User does not have access to Account object');
                return null;
            }
            
            // Fetch account information
            Account acc = [SELECT Id, 
                    Name,   
                    BillingStreet, 
                    BillingCity, 
                    BillingState, 
                    BillingPostalCode, 
                    BillingCountry,
                    VRNA__Birthdate__c, 
                    VRNA__Primary_Producer__r.name, 
                    VRNA__Account_Manager__r.Name
                           FROM Account 
                           WHERE Id = :accountId 
                           LIMIT 1];            
            if (acc != null && acc.Id != accountId) {
                Logger.debug('Account found in RI_AccountInfoResponse');
                response.account = populateAccountInfo(acc);
                
                // Fetch policies
                response.account.policies = getPolicies(accountId);
            }
        } catch (Exception e) {
            Logger.error('Error in getting Account information: ' + e);
            return null;
        }
        finally{
            Logger.saveLog();
        }        
        return response;
    }
    
    private static RI_AccountInfoResponse.Account populateAccountInfo(Account acc) {
        RI_AccountInfoResponse.Account accountInfo = new RI_AccountInfoResponse.Account();
        
        // Use a helper method to handle null checks
        accountInfo.name = getStringValue(acc.Name);
        accountInfo.street = getStringValue(acc.BillingStreet);
        accountInfo.city = getStringValue(acc.BillingCity);
        accountInfo.state = getStringValue(acc.BillingState);
        accountInfo.zip = getStringValue(acc.BillingPostalCode);
        accountInfo.country = getStringValue(acc.BillingCountry);
        accountInfo.dateOfBirth = acc.VRNA__Birthdate__c;
        accountInfo.producer = getStringValue(acc.VRNA__Primary_Producer__r.name);
        accountInfo.accountManager = getStringValue(acc.VRNA__Account_Manager__r.Name);
        
        return accountInfo;
    }
    
    // Helper method to handle null strings
    private static String getStringValue(String value) {
        return value != null ? value : '';
    }
    
    private static List<RI_AccountInfoResponse.Policy> getPolicies(String accountId) {
        List<RI_AccountInfoResponse.Policy> policyResponses = new List<RI_AccountInfoResponse.Policy>();
        
        // Check CRUD permissions
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            Logger.error('User does not have access to Policy object');
            return policyResponses;
        }
        
        List<VRNA__Policy__c> policies = [SELECT Id, Name, 
                                            VRNA__Expiration_Date__c, 
                                            VRNA__Policy_Number__c,
                                            VRNA__Primary_Producer__r.name, 
                                            VRNA__Account_Manager__r.Name,  
                                            VRNA__Status__c  
                                        FROM VRNA__Policy__c 
                                        WHERE VRNA__Account__c = :accountId];
        
        for (VRNA__Policy__c pol : policies) {
            Logger.debug('Policies found in RI_AccountInfoResponse');
            RI_AccountInfoResponse.Policy policyResponse = new RI_AccountInfoResponse.Policy();
            policyResponse.name = getStringValue(pol.Name);
            policyResponse.expirationDate = pol.VRNA__Expiration_Date__c;
            policyResponse.policyNumber = getStringValue(pol.VRNA__Policy_Number__c);
            policyResponse.producer = getStringValue(pol.VRNA__Primary_Producer__r.name);
            policyResponse.accountManager = getStringValue(pol.VRNA__Account_Manager__r.Name);
            policyResponse.status = getStringValue(pol.VRNA__Status__c);
            policyResponse.properties = getLocations(pol.Id);
            policyResponse.drivers = getDrivers(pol.Id);
            policyResponse.quotes = getQuotes(pol.Id);
            policyResponses.add(policyResponse);
            policyResponse.completedTasks = getCompletedTasks(pol.Id);
        }
        
        return policyResponses;
    }

    private static List<RI_AccountInfoResponse.Quote> getQuotes(String policyId) {
        // Check CRUD permissions for Proposed_Carrier__c
        if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            Logger.error('User does not have access to Quotes object');
            return new List<RI_AccountInfoResponse.Quote>();
        }

        List<Proposed_Carrier__c> quotes = [
            SELECT 
                Id,
                Carrier_Name__r.Name,
                Policy_Term__c,
                Premium__c,
                Status__c
                FROM Proposed_Carrier__c
            WHERE Policy__c =:policyId 
            ORDER BY LastModifiedDate DESC];
        List<RI_AccountInfoResponse.Quote> proposedQuotes = new List<RI_AccountInfoResponse.Quote>();
        
        for(Proposed_Carrier__c quote : quotes) {
            RI_AccountInfoResponse.Quote proposedQuote = new RI_AccountInfoResponse.Quote();
            proposedQuote.issuingCarrier = getStringValue(quote.Carrier_Name__r.Name);
            proposedQuote.term = getStringValue(quote.Policy_Term__c);
            proposedQuote.premium = quote.Premium__c;
            proposedQuote.status = getStringValue(quote.Status__c);
            
            proposedQuotes.add(proposedQuote);
        }        
        return proposedQuotes;
    }

    private static List<RI_AccountInfoResponse.Driver> getDrivers(String policyId) {
        // Check CRUD permissions for PL_Schedule__c
        if (!Schema.sObjectType.VRNA__PL_Schedule__c.isAccessible()) {
            Logger.error('User does not have access to Driver object');
            return new List<RI_AccountInfoResponse.Driver>();
        }        

        List<VRNA__PL_Schedule__c> driverSchedules = [
            SELECT 
                Id,
                Name,
                Driver_FullName__c,
                Unique_Key__c,
                VRNA__Driver_LicensedDate__c,
                VRNA__Driver_BirthDate__c,
                VRNA__Driver_GivenName__c,
                VRNA__Driver_GenderCode__c,
                VRNA__Driver_GoodDriverIndicator__c,
                VRNA__Driver_Surname__c,
                VRNA__Driver_LicenseNumberIdentifier__c,
                VRNA__Driver_MatureDriverIndicator__c,
                VRNA__Driver_OtherGivenNameInitial__c,
                VRNA__Driver_Occupation__c,
                VRNA__Driver_LicensedStateOrProvinceCode__c
            FROM VRNA__PL_Schedule__c
            WHERE VRNA__Policy__c = :policyId 
            AND RecordType.Name = 'PL Drivers'
            ORDER BY LastModifiedDate DESC];

        List<RI_AccountInfoResponse.Driver> drivers = new List<RI_AccountInfoResponse.Driver>();
        
        for(VRNA__PL_Schedule__c schedule : driverSchedules) {
            RI_AccountInfoResponse.Driver driver = new RI_AccountInfoResponse.Driver();
            driver.id = schedule.Id;
            driver.name = getStringValue(schedule.Name);
            driver.fullName = getStringValue(schedule.Driver_FullName__c);
            driver.uniqueKey = getStringValue(schedule.Unique_Key__c);
            driver.licensedDate = schedule.VRNA__Driver_LicensedDate__c;
            driver.birthDate = schedule.VRNA__Driver_BirthDate__c;
            driver.givenName = getStringValue(schedule.VRNA__Driver_GivenName__c);
            driver.gender = getStringValue(schedule.VRNA__Driver_GenderCode__c);
            driver.goodDriverIndicator = schedule.VRNA__Driver_GoodDriverIndicator__c;
            driver.surname = getStringValue(schedule.VRNA__Driver_Surname__c);
            driver.licenseNumber = getStringValue(schedule.VRNA__Driver_LicenseNumberIdentifier__c);
            driver.matureDriverIndicator = schedule.VRNA__Driver_MatureDriverIndicator__c;
            driver.middleInitial = getStringValue(schedule.VRNA__Driver_OtherGivenNameInitial__c);
            driver.occupation = getStringValue(schedule.VRNA__Driver_Occupation__c);
            driver.licensedState = getStringValue(schedule.VRNA__Driver_LicensedStateOrProvinceCode__c);
            
            drivers.add(driver);
        }        
        return drivers;
    }

    private static List<RI_AccountInfoResponse.Location> getLocations(String policyId) {
        // Check CRUD permissions for PL_Schedule__c
        if (!Schema.sObjectType.VRNA__PL_Schedule__c.isAccessible()) {
            Logger.error('User does not have access to Location object');
            return new List<RI_AccountInfoResponse.Location>();
        }

        List<VRNA__PL_Schedule__c> locationSchedules = [
            SELECT 
                Id,
                Unique_Key__c,
                VRNA__Location_PhysicalAddress_CityName__c,
                VRNA__Location_PhysicalAddress_LineOne__c,
                VRNA__Location_PhysicalAddress_PostalCode__c,
                VRNA__Location_PhysicalAddress_StateOrProvince__c,
                VRNA__Location_PhysicalAddress_CountyName__c,
                VRNA__Policy__c FROM VRNA__PL_Schedule__c
            WHERE VRNA__Policy__c =:policyId 
            AND  RecordType.Name = 'Locations' 
            ORDER BY LastModifiedDate DESC];
        List<RI_AccountInfoResponse.Location> locations = new List<RI_AccountInfoResponse.Location>();
        
        for(VRNA__PL_Schedule__c schedule : locationSchedules) {
            RI_AccountInfoResponse.Location location = new RI_AccountInfoResponse.Location();
            location.id = schedule.Id;
            location.uniqueKey = getStringValue(schedule.Unique_Key__c);
            location.city = getStringValue(schedule.VRNA__Location_PhysicalAddress_CityName__c);
            location.streetAddress = getStringValue(schedule.VRNA__Location_PhysicalAddress_LineOne__c);
            location.postalCode = getStringValue(schedule.VRNA__Location_PhysicalAddress_PostalCode__c);
            location.state = getStringValue(schedule.VRNA__Location_PhysicalAddress_StateOrProvince__c);
            location.county = getStringValue(schedule.VRNA__Location_PhysicalAddress_CountyName__c);
            location.policyId = getStringValue(schedule.VRNA__Policy__c);
            
            locations.add(location);
        }        
        return locations;
    }

    private static List<RI_AccountInfoResponse.Task> getCompletedTasks(String policyId) {
        // Check CRUD permissions for PL_Schedule__c
        if (!Schema.sObjectType.Task.isAccessible()) {
            Logger.error('User does not have access to Task object');
            return new List<RI_AccountInfoResponse.Task>();
        }

        List<Task> tasksOnPolicy = [
            SELECT id,
                Status, 
                Subject, 
                Sub_Type__c, 
                Priority,  
                CompletedDateTime, 
                CreatedDate, 
                Owner.Name 
            FROM Task
            WHERE Policy__c =:policyId 
            AND Status = 'Completed' 
            ORDER BY LastModifiedDate DESC];
        List<RI_AccountInfoResponse.Task> tasks = new List<RI_AccountInfoResponse.Task>();
        
        for(Task taskOnPolicy : tasksOnPolicy) {
            RI_AccountInfoResponse.Task task = new RI_AccountInfoResponse.Task();
            task.status = getStringValue(taskOnPolicy.Status);
            task.type = getStringValue(taskOnPolicy.Subject);
            task.subType = getStringValue(taskOnPolicy.Sub_Type__c);
            task.priority = getStringValue(taskOnPolicy.Priority);
            task.completionDate = taskOnPolicy.CompletedDateTime;
            task.createdDate = taskOnPolicy.CreatedDate;
            task.owner = getStringValue(taskOnPolicy.Owner.Name);
            
            tasks.add(task);
        }        
        return tasks;
    }
}