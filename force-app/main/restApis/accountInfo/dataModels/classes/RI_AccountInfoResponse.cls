/**
 * @description : Data Model for Account Info Response
 * @author      : ArijeetC
 * @last modified on : 03-04-2025
 **/
public class RI_AccountInfoResponse {
    @AuraEnabled public Account account { get; set; }
    public class Account {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String street { get; set; }
        @AuraEnabled public String city { get; set; }
        @AuraEnabled public String state { get; set; }
        @AuraEnabled public String zip { get; set; }
        @AuraEnabled public String country { get; set; }
        @AuraEnabled public Date dateOfBirth { get; set; }
        @AuraEnabled public String riskStatus { get; set; }
        @AuraEnabled public String producer { get; set; }
        @AuraEnabled public String accountManager { get; set; }
        @AuraEnabled public List<Policy> policies { get; set; }
    }

    public class Policy {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public Date expirationDate { get; set; }
        @AuraEnabled public String policyNumber { get; set; }
        @AuraEnabled public String producer { get; set; }
        @AuraEnabled public String accountManager { get; set; }
        @AuraEnabled public String status { get; set; }    
        @AuraEnabled public String supercedingPolicy { get; set; } 
        @AuraEnabled public List<Quote> quotes { get; set; }
        @AuraEnabled public List<Location> properties { get; set;}
        @AuraEnabled public List<Driver> drivers { get; set;}
        @AuraEnabled public List<Task> completedTasks { get; set; }

    }

    public class Quote{
        @AuraEnabled public String issuingCarrier { get; set; }
        @AuraEnabled public String term { get; set; }
        @AuraEnabled public Decimal premium { get; set; }
        @AuraEnabled public String status { get; set; }
    }

    public class Driver {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String fullName { get; set; }
        @AuraEnabled public String uniqueKey { get; set; }
        @AuraEnabled public Date licensedDate { get; set; }
        @AuraEnabled public Date birthDate { get; set; }
        @AuraEnabled public String givenName { get; set; }
        @AuraEnabled public String gender { get; set; }
        @AuraEnabled public Boolean goodDriverIndicator { get; set; }
        @AuraEnabled public String surname { get; set; }
        @AuraEnabled public String licenseNumber { get; set; }
        @AuraEnabled public Boolean matureDriverIndicator { get; set; }
        @AuraEnabled public String middleInitial { get; set; }
        @AuraEnabled public String occupation { get; set; }
        @AuraEnabled public String licensedState { get; set; }
    }

    public class Location {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String uniqueKey { get; set; }
        @AuraEnabled public String city { get; set; }
        @AuraEnabled public String streetAddress { get; set; }
        @AuraEnabled public String postalCode { get; set; }
        @AuraEnabled public String state { get; set; }
        @AuraEnabled public String county { get; set; }
        @AuraEnabled public String policyId { get; set; }
    }

    public class Task{
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String status { get; set;}
        @AuraEnabled public String type { get; set; }
        @AuraEnabled public String subType { get; set; }
        @AuraEnabled public String priority { get; set; }
        @AuraEnabled public DateTime createdDate { get; set; }
        @AuraEnabled public DateTime completionDate { get; set; }
        @AuraEnabled public String owner { get; set; }
    }
    
    public RI_AccountInfoResponse() {
        this.account = new Account();
    }
}