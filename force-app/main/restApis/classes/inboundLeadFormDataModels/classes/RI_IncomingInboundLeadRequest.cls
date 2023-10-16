// This is a wrapper for the Incoming Inbound Lead Request coming from
// Insured API
@SuppressWarnings('PMD.VariableNamingConventions,PMD.ExcessivePublicCount,PMD.CognitiveComplexity,PMD.NcssMethodCount,PMD.TooManyFields')
public without sharing class RI_IncomingInboundLeadRequest {
    private static final String INSURANCE_TYPE_PERSONAL = 'PERSONAL';
    private static final String INSURANCE_TYPE_COMMERCIAL = 'COMMERCIAL';
    private static final String SOURCE_WEBSITE = 'Website';
    private static final String SOURCE_INSURED_CAMPAIGN = 'Inbound Lead Form';
    private static final String ACCOUNT_RT_DEVNAME_PERSONAL = 'Individual_Account_Suspect_Prospect'; 
    private static final String ACCOUNT_RT_DEVNAME_COMMERCIAL = 'Business_Account_Suspect_Prospect';
    private static final String POLICY_RT_DEVNAME_PERSONAL = 'Prospective_PL'; 
    private static final String POLICY_RT_DEVNAME_COMMERCIAL = 'Prospective_P_C';
    private static final String ACCOUNT_MISSING_MESSAGE = 'Account is missing!';

	private static final Map<String, RecordTypeInfo> ACCOUNT_RT_DEVNAME_TO_RTI = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();
    private static final Map<String, RecordTypeInfo> POLICY_RT_DEVNAME_TO_RTI = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName();

    private static final Map<String, Id> POLICY_INSURANCE_TYPE_TO_RTID = new Map<String, Id>{
        INSURANCE_TYPE_PERSONAL => POLICY_RT_DEVNAME_TO_RTI.get(POLICY_RT_DEVNAME_PERSONAL).getRecordTypeId(),
        INSURANCE_TYPE_COMMERCIAL => POLICY_RT_DEVNAME_TO_RTI.get(POLICY_RT_DEVNAME_COMMERCIAL).getRecordTypeId()
    };
        
    private static final Map<String, Id> ACCOUNT_INSURANCE_TYPE_TO_RTID = new Map<String, Id>{
        INSURANCE_TYPE_PERSONAL => ACCOUNT_RT_DEVNAME_TO_RTI.get(ACCOUNT_RT_DEVNAME_PERSONAL).getRecordTypeId(),
        INSURANCE_TYPE_COMMERCIAL => ACCOUNT_RT_DEVNAME_TO_RTI.get(ACCOUNT_RT_DEVNAME_COMMERCIAL).getRecordTypeId()
    }; 

    public RI_ContactInfo contact;
    public List<RI_OpportunityDetail> opportunities = new List<RI_OpportunityDetail>();
    public String agentEmail,
        businessName,
        insuranceType,
        insuredFormId,
        leadId,
        leadDetailsLink;
    public String outreachRequestId;

    //Commercial specific attributes 
    public String contactVia, 
        contactTime, 
        doingBusinessAs, 
        legalEntityType;
    public NaicsCodeInfo naicsCode;
    public List<String> linesToQuote = new List<String>();
    public Integer numberOfFullTimeEmployees,
        numberOfPartTimeEmployees;
    public String description, //Business description
        startedYear,
        website;
    public Decimal yearlyRevenue,
        yearlyPayroll;

    public List<String> interestedProducts = new List<String>();

    public class NaicsCodeInfo {
        public String code,
            description,
            title;
    }
    
    public Account createAccount() {
        
        Account account = new Account(RecordTypeId = ACCOUNT_INSURANCE_TYPE_TO_RTID.get(insuranceType));
        Contact vrnaContact = new Contact();
        
        account.Type = 'Suspect';
        
        if (String.isNotBlank(agentEmail)) {
            User agentUser = RI_UserHelper.getUserByEmailAddress(agentEmail);
            if (agentUser != null) {
                account.OwnerId = agentUser.Id;
            }
        }
        
        mapInboundLeadForm(account);
        
        if (String.isNotBlank(businessName) && insuranceType != INSURANCE_TYPE_PERSONAL) {
            account.Name = businessName;
            mapBusiness(account);
        } else {
            account.Name = contact.firstName + ' ' + contact.lastName;
        }
		        
        if (null != contact){
            mapAccount(account);
            mapContact(vrnaContact);
        }
        
        if (null != opportunities && opportunities.size() != 0) {
            mapLOB(account);
        }
        
        insert account;
        
        vrnaContact.AccountId = account.Id;
        
        insert vrnaContact;
        
        
        return account;

    }

    public Account updateAccount() {

        Account account;

        if (String.isNotBlank(leadId)) {
            account = RI_AccountHelper.getAccountByAccountId(leadId);
        } else {
            throw new InboundLeadRequestException(ACCOUNT_MISSING_MESSAGE);
        }

        if (null == account) {
            throw new InboundLeadRequestException(ACCOUNT_MISSING_MESSAGE);
        }
        
        if(String.isNotBlank(insuranceType)){
            account.RecordTypeId = ACCOUNT_INSURANCE_TYPE_TO_RTID.get(insuranceType);
        }

        /**
         * Need to decide if we update contact or not
        List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(new List<Id>{leadId});
        Contact vrnaContact;
        if (!contacts.isEmpty()) {
            vrnaContact = contacts.get(0);
        } else {
            vrnaContact = new Contact();
        }
        */
                
        if (String.isNotBlank(agentEmail)) {
            User agentUser = RI_UserHelper.getUserByEmailAddress(agentEmail);
            if (agentUser != null) {
                account.OwnerId = agentUser.Id;
            }
        }
        
        mapInboundLeadForm(account);
        
        if (String.isNotBlank(businessName) && insuranceType != INSURANCE_TYPE_PERSONAL) {
            account.Name = businessName;
            mapBusiness(account);
        } else {
            account.Name = contact.firstName + ' ' + contact.lastName;
        }
		        
        if (null != contact){
            mapAccount(account);
        }
        
        mapAssets(account);
        
        update account;        
        
        return account;

    }
    
    private void mapAccount(Account account){
        account.VRNA__Gender__c  = contact.gender;
        account.VRNA__Email__c  = contact.email;
        account.VRNA__Cell_Phone__c = contact.phoneNumber;
        account.Phone = contact.phoneNumber;
        
        if (String.isNotBlank(contact.dob)) {
            account.VRNA__Birthdate__c = RI_Utils.convertEpochStringToDateWithTimeReset(contact.dob);
        }
        
        if (contact.address != null) {
            account.ShippingStreet = contact.address.line1;
            account.ShippingCity = contact.address.city;
            account.ShippingStateCode = contact.address.stateCode;
            account.ShippingPostalCode = contact.address.zipCode;
            account.ShippingCountryCode = null != contact.address.countryCode? contact.address.countryCode : 'US';
        }
    }
    
    private void mapInboundLeadForm(Account account){
		if (String.isNotBlank(insuredFormId)) {
            Inbound_Lead_Form__c inboundLeadForm = RI_InboundLeadFormHelper.getInboundLeadFormById(insuredFormId);
            if (inboundLeadForm != null) {
                account.Inbound_Lead_Form__c = inboundLeadForm.Id;
                account.VRNA__Referral_Source__c  = SOURCE_INSURED_CAMPAIGN;
                if (String.isNotBlank(inboundLeadForm.Partner__c)) {
                    account.Partner__c = inboundLeadForm.Partner__c;
                }
            }
        } else {
            account.VRNA__Referral_Source__c = SOURCE_WEBSITE;
        }
    }
    
    private void mapContact(Contact vrnaContact){        
        vrnaContact.FirstName = contact.firstName;
        vrnaContact.LastName = contact.lastName;
        vrnaContact.Email = contact.email;
        vrnaContact.Phone = contact.phoneNumber;
        vrnaContact.MobilePhone = contact.phoneNumber;
        //vrnaContact.GenderIdentity = contact.gender;
        
        if (String.isNotBlank(contact.dob)) {
            vrnaContact.Birthdate = RI_Utils.convertEpochStringToDateWithTimeReset(contact.dob);
        }
    }
    
    private void mapBusiness(Account account) {

        if (numberOfFullTimeEmployees != null) {
            account.VRNA__FT_Employees__c = String.valueOf(numberOfFullTimeEmployees);
        }

        if (String.isNotBlank(doingBusinessAs)) {
            account.VRNA__D_B_A__c = doingBusinessAs;
        }

        if (String.isNotBlank(legalEntityType)) {
            account.VRNA__Organization_Type__c = legalEntityType;
        }

        if (String.isNotBlank(description)) {
            account.VRNA__Business_Description__c = description;
        }

        if (yearlyRevenue != null) {
            account.AnnualRevenue = yearlyRevenue.setScale(0);
        }

        if (String.isNotBlank(startedYear)) {
            account.VRNA__Date_Business_Started__c = RI_Utils.convertYearToDate(Integer.valueOf(startedYear));
        }

        if (yearlyPayroll != null) {
            account.VRNA__Estimated_Payroll__c = yearlyPayroll.setScale(2);
        }

        if (naicsCode != null && String.isNotBlank(naicsCode.code)) {
            account.VRNA__NAICS_Code__c = naicsCode.code;
        }
    }
    
    private void mapLOB(Account account){
        List<String> productTypesDesc = new List<String>();
        
        for (RI_OpportunityDetail opportunityDetail : opportunities) {
            if (String.isNotBlank(opportunityDetail.productType)) {
                productTypesDesc.add(RI_LOBHelper.getLOB(opportunityDetail.productType));
            }
        }
        account.VRNA__Target_LOBs__c = String.join(productTypesDesc, ';');
    }
    
    private void mapAssets(Account account){
        
        if (opportunities.size() != 0) {
            List<String> productTypesDesc = new List<String>();
            List<SObject> objectsToInsert = new List<SObject>();

            for (RI_OpportunityDetail opportunityDetail : opportunities) {
                Boolean hasAssets = false;
                if (String.isNotBlank(opportunityDetail.productType)) {
                    productTypesDesc.add(RI_LOBHelper.getLOB(opportunityDetail.productType));
                }
                if (opportunityDetail.auto != null) {
                    //Updating check array of details since it's passing an empty object on create
                    
                    if (null != opportunityDetail.auto.drivers && !opportunityDetail.auto.drivers.isEmpty()){
                        for (RI_Driver autoDriver : opportunityDetail.auto.drivers) {
                            Driver__c driver = mapDriver(autoDriver);
                            driver.Account__c = account.Id;
                            objectsToInsert.add(driver);
                        }
                    }
                    if (null != opportunityDetail.auto.vehicles && !opportunityDetail.auto.vehicles.isEmpty()){
                        for (RI_Vehicle autoVehicle : opportunityDetail.auto.vehicles) {
                            Vehicle__c vehicle = this.mapVehicle(autoVehicle);
                            vehicle.Account__c = account.Id;
                            objectsToInsert.add(vehicle);
                            hasAssets = true;
                        }  
                    }     
                }
                if(hasAssets){
                    account.Type = 'Prospect';
                    account.Has_Assets__c = true;
                    mapAndSavePolicy(account, opportunityDetail);
                }
            }
            if (!objectsToInsert.isEmpty()) {
                insert objectsToInsert;
            }
                
            account.VRNA__Target_LOBs__c = String.join(productTypesDesc, ';');
        }  
    }

    private Driver__c mapDriver(RI_Driver autoDriver) {
        Driver__c driver = new Driver__c();
        if (String.isNotBlank(autoDriver.dob)) {
            driver.Date_of_Birth__c = RI_Utils.convertEpochStringToDateWithTimeReset(autoDriver.dob);
        }
        driver.Driver_Id_IBLF__c = autoDriver.driverId;
        driver.Driver_License__c = String.isNotBlank(autoDriver.drivingLicenseNumber) ? autoDriver.drivingLicenseNumber : '';
        driver.License_Status__c = String.isNotBlank(autoDriver.licenseStatus) ? autoDriver.licenseStatus : '';
        if (autoDriver.ageAtFirstLicense != null) {
            driver.Age_at_First_License__c = autoDriver.ageAtFirstLicense;
        }
        driver.Marital_Status__c = String.isNotBlank(autoDriver.maritalStatus) ? autoDriver.maritalStatus : '';
        driver.Gender__c = String.isNotBlank(autoDriver.gender) ? autoDriver.gender : '';
        driver.Occupation__c = String.isNotBlank(autoDriver.occupationClass) ? autoDriver.occupationClass : '';
        driver.State__c = String.isNotBlank(autoDriver.licensedState) ? autoDriver.licensedState : '';
        driver.Primary_Driver__c = autoDriver.primaryDriverIndicator != null ? autoDriver.primaryDriverIndicator : false;
        driver.First_Name__c = String.isNotBlank(autoDriver.firstName) ? autoDriver.firstName : '';
        driver.Last_Name__c = String.isNotBlank(autoDriver.lastName) ? autoDriver.lastName : '';

        String nameString = autoDriver.firstName + ' ' + autoDriver.lastName;
        if (nameString.length() <= 80) {
            driver.Name = nameString;
        } else {
            driver.Name = nameString.substring(0, 80);
        }

        return driver;
    }

    private Vehicle__c mapVehicle(RI_Vehicle autoVehicle) {
        Vehicle__c vehicle = new Vehicle__c();
        vehicle.Vehicle_Id_IBLF__c = autoVehicle.vehicleId;
        vehicle.Primary_Driver_IBLF__c  = autoVehicle.primaryDriverId;
        vehicle.Make__c = String.isNotBlank(autoVehicle.make) ? autoVehicle.make : '';
        vehicle.Year__c = String.isNotBlank(autoVehicle.year) ? autoVehicle.year : '';
        vehicle.Model__c = String.isNotBlank(autoVehicle.model) ? autoVehicle.model : '';
        if (String.isNotBlank(autoVehicle.vehicleUsageCode)) {
            vehicle.Vehicle_Usage_Code__c = autoVehicle.vehicleUsageCode;
        }
        vehicle.Ownership_Code__c = String.isNotBlank(autoVehicle.ownershipCode) ? autoVehicle.ownershipCode : '';
        vehicle.New_Vehicle_Indicator__c = autoVehicle.newVehicleIndicator != null ? autoVehicle.newVehicleIndicator : false;
        vehicle.Ride_Share_Indicator__c = autoVehicle.rideShareIndicator != null ? autoVehicle.rideShareIndicator : false;
        vehicle.VIN__c = String.isNotBlank(autoVehicle.vin) ? autoVehicle.vin : '';

        if (autoVehicle.oneWayDistance != null) {
            vehicle.One_Way_Distance__c = autoVehicle.oneWayDistance;
        }
        if (autoVehicle.annualMileage != null) {
            vehicle.Annual_Mileage__c = autoVehicle.annualMileage;
        }
        if (String.isNotBlank(autoVehicle.purchaseDate)) {
            vehicle.Purchase_Date__c = Date.valueOf(autoVehicle.purchaseDate);
        }
        if (autoVehicle.address != null) {
            vehicle.Vehicle_Address_Line_1__c = String.isNotBlank(autoVehicle.address.line1) ? autoVehicle.address.line1 : '';
            vehicle.Vehicle_Address_Line_2__c = String.isNotBlank(autoVehicle.address.line2) ? autoVehicle.address.line2 : '';
            vehicle.City__c = String.isNotBlank(autoVehicle.address.city) ? autoVehicle.address.city : '';
            vehicle.County__c = String.isNotBlank(autoVehicle.address.county) ? autoVehicle.address.county : '';
            vehicle.Country_Code__c = String.isNotBlank(autoVehicle.address.countryCode) ? autoVehicle.address.countryCode : '';
            vehicle.Zip_Code__c = String.isNotBlank(autoVehicle.address.zipCode) ? autoVehicle.address.zipCode : '';

        }
        if (autoVehicle.attributes != null) {
            vehicle.AntiLock__c = String.isNotBlank(autoVehicle.attributes.antiLock) ? autoVehicle.attributes.antiLock : '';
            vehicle.Body_Type__c = String.isNotBlank(autoVehicle.attributes.bodyType) ? autoVehicle.attributes.bodyType : '';
            vehicle.AntiTheft__c = String.isNotBlank(autoVehicle.attributes.antiTheft) ? autoVehicle.attributes.antiTheft : '';

        }

        return vehicle;
    }
    
    private void mapAndSavePolicy(Account account, RI_OpportunityDetail opportunityDetail) {
         try{
             VRNA__Policy__c policy = new VRNA__Policy__c(RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get(insuranceType));
             policy.VRNA__Policy_Type__c = RI_LOBHelper.getLOB(opportunityDetail.productType);
             if (!String.isBlank(opportunityDetail.effectiveDate)){
                policy.VRNA__Effective_Date__c = RI_Utils.convertEpochStringToDateWithTimeReset(opportunityDetail.effectiveDate);
             }
             policy.VRNA__Status__c = 'Pre-Qualification';
             policy.VRNA__Primary_Producer__c = account.OwnerId;
             policy.VRNA__Account__c = account.Id;
         
             insert policy;
         }
         catch(Exception ex){
             Logger.error(ex.getMessage(), ex);
             Logger.saveLog();
         }
    }
        
    public void patchAccount(Account account) {
        if (!interestedProducts.isEmpty()) {
            account.VRNA__Target_LOBs__c = ';' + String.join(interestedProducts, ';');
            update account;
        }
     }
    
    public class InboundLeadRequestException extends Exception {}

}