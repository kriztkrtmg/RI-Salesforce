// This is a wrapper for the Incoming Inbound Lead Request coming from
// Insured API
@SuppressWarnings(
    'PMD.VariableNamingConventions,PMD.ExcessivePublicCount,PMD.CognitiveComplexity,PMD.NcssMethodCount,PMD.TooManyFields,PMD.OneDeclarationPerLine, PMD.ApexDoc'
)
/** @description RI_IncomingInboundLeadRequest class */
public without sharing class RI_IncomingInboundLeadRequest {
    private static final String INSURANCE_TYPE_PERSONAL = 'PERSONAL';
    private static final String INSURANCE_TYPE_COMMERCIAL = 'COMMERCIAL';
    private static final String INSURANCE_TYPE_TRUCKING = 'TRUCKING';
    private static final String PRODUCT_TYPE_AUTO = 'AUTO';
    private static final String PRODUCT_TYPE_HOME = 'HOME';
    private static final String SOURCE_WEBSITE = 'Renegade Website';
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
        INSURANCE_TYPE_COMMERCIAL => POLICY_RT_DEVNAME_TO_RTI.get(POLICY_RT_DEVNAME_COMMERCIAL).getRecordTypeId(),
        INSURANCE_TYPE_TRUCKING => POLICY_RT_DEVNAME_TO_RTI.get(POLICY_RT_DEVNAME_COMMERCIAL).getRecordTypeId()
    };

    private static final Map<String, String> POLICY_INSURANCE_TYPE_TO_DEPARTMENT = new Map<String, String>{
        INSURANCE_TYPE_PERSONAL => 'Personal',
        INSURANCE_TYPE_COMMERCIAL => 'Commercial',
        INSURANCE_TYPE_TRUCKING => 'Trucking'
    };

    private static final Map<String, Id> ACCOUNT_INSURANCE_TYPE_TO_RTID = new Map<String, Id>{
        INSURANCE_TYPE_PERSONAL => ACCOUNT_RT_DEVNAME_TO_RTI.get(ACCOUNT_RT_DEVNAME_PERSONAL).getRecordTypeId(),
        INSURANCE_TYPE_COMMERCIAL => ACCOUNT_RT_DEVNAME_TO_RTI.get(ACCOUNT_RT_DEVNAME_COMMERCIAL).getRecordTypeId(),
        INSURANCE_TYPE_TRUCKING => ACCOUNT_RT_DEVNAME_TO_RTI.get(ACCOUNT_RT_DEVNAME_COMMERCIAL).getRecordTypeId()
    };

    private static final Map<String, String> VEHICLE_BODY_TYPE_MAP = new Map<String, String>{
        'TRACTORS_OR_BOX_TRUCKS' => 'Tractor/Box Truck',
        'TRAILER' => 'Trailer'
    };

    /** @description Contact */
    public RI_ContactInfo contact;
    /** @description Opportunities */
    public List<RI_OpportunityDetail> opportunities = new List<RI_OpportunityDetail>();
    /** @description TODO */
    public String agentEmail,
        businessName,
        insuranceType,
        insuredFormId,
        leadId,
        leadDetailsLink,
        flowType,
        email,
        phoneNumber;
    /** @description Outreach request id */
    public String outreachRequestId;

    //Commercial specific attributes
    /** @description Legal entity type */
    public String contactVia, contactTime, doingBusinessAs, legalEntityType;
    /** @description Naics code */
    public NaicsCodeInfo naicsCode;
    /** @description Lines to quote */
    public List<String> linesToQuote = new List<String>();
    /** @description Number of part time employees */
    public Integer numberOfFullTimeEmployees, numberOfPartTimeEmployees;
    /** @description TODO */
    public String description, //Business description
        startedYear,
        website;
    /** @description Yearly payroll */
    public Decimal yearlyRevenue, yearlyPayroll;

    /** @description Interested products */
    public List<String> interestedProducts = new List<String>();

    private Boolean populateAssignedToForLeadBank = false;
    private Boolean forLeadBankIdentifier = false;
    private String objectName;
    private Id policyId;

    /** Map of factTransactionId -> opportunityId (policy Id) for response when processing opportunities. */
    public Map<String, String> factTransactionOpportunityIds = new Map<String, String>();

    public class NaicsCodeInfo {
        public String code, description, title;
    }

    /** @description create Account */
    public Account createAccount() {
        Account account = new Account(RecordTypeId = ACCOUNT_INSURANCE_TYPE_TO_RTID.get(insuranceType));

        account.Type = 'Suspect';

        Inbound_Lead_Form__c inboundLeadForm = mapInboundLeadForm(account);
        User agentUser = mapAccountOwner(account, inboundLeadForm, true);

        if (null != contact) {
            mapAccount(account, agentUser, true, true); // new account: set address from intake form
        }

        if (String.isNotBlank(businessName) && insuranceType != INSURANCE_TYPE_PERSONAL) {
            account.Name = businessName;
            mapBusiness(account);
        } else {
            account.Name = contact.firstName + ' ' + contact.lastName;
        }

        if (null != opportunities && opportunities.size() != 0) {
            mapLOB(account);
        }

        Account insertedAccount = insertOrHandleDuplicateAccount(account);

        if (null != opportunities && !opportunities.isEmpty()) {
            mapAssets(insertedAccount);
            if (String.isNotBlank(leadDetailsLink)) {
                insertedAccount.Summary_Download_Link__c = leadDetailsLink;
            }
            // Re-query so the update sends a full Account row; VRAS.AccountPaymentPreference (BeforeUpdate) NPEs on partial rows.
            Account toUpdate = RI_AccountHelper.getAccountByAccountId(insertedAccount.Id);
            toUpdate.Summary_Download_Link__c = insertedAccount.Summary_Download_Link__c;
            toUpdate.Has_Inbound_Lead_Submitted__c = false;
            setPaymentPreferenceIfNull(toUpdate);
            update toUpdate;
            return toUpdate;
        }

        return insertedAccount;
    }

    /** @description update Lead */
    public Account updateLead() {
        Account account;

        if (leadId != null) {
            Schema.SObjectType sObjectType = ((Id) leadId).getSObjectType();

            if (sObjectType.equals(Schema.Account.SObjectType)) {
                account = RI_AccountHelper.getAccountByAccountId(leadId);
                objectName = 'Account';
            } else if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
                account = RI_AccountHelper.getAccountByPolicyId(leadId);
                objectName = 'VRNA__Policy__c';
                policyId = leadId;
            } else {
                throw new InboundLeadRequestException(
                    'Unsupported record type for leadId: ' + sObjectType.getDescribe().getName()
                );
            }
        } else {
            throw new InboundLeadRequestException(ACCOUNT_MISSING_MESSAGE);
        }

        if (null == account) {
            throw new InboundLeadRequestException(ACCOUNT_MISSING_MESSAGE);
        }

        factTransactionOpportunityIds = new Map<String, String>();

        if (flowType == 'AGENT_ACQUISITION') {
            account = RI_AgentAcquisitionMapper.mapAgentAcquisitionForm(account, this);
            if (String.isNotBlank(outreachRequestId)) {
                updateOutreachRequest();
            }
            return account;
        } else if (flowType == 'RENEWAL_PREPARATION') {
            Risk_Profile__c riskProfile = RI_RiskProfileMapper.mapRiskProfileFromOpportunity(leadId, this);
            if (String.isNotBlank(outreachRequestId) && riskProfile != null) {
                updateOutreachRequest();
            }
            return account;
        }

        if (String.isBlank(account.RecordTypeId) && String.isNotBlank(insuranceType)) {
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

        Inbound_Lead_Form__c inboundLeadForm = mapInboundLeadForm(account);
        // When leadId is a policy (intake form sent for existing policy), do not reassign account/policy
        // to the form sender—preserve existing Primary Producer, Agency, and Branch.
        Boolean isExistingPolicyFlow = (objectName == 'VRNA__Policy__c');
        User agentUser = mapAccountOwner(account, inboundLeadForm, !isExistingPolicyFlow);

        if (null != contact) {
            mapAccount(account, agentUser, false, !isExistingPolicyFlow); // existing account: do not update address, only risk address on policy
        }

        if (String.isNotBlank(businessName) && insuranceType != INSURANCE_TYPE_PERSONAL) {
            account.Name = businessName;
            mapBusiness(account);
        } else {
            account.Name = contact.firstName + ' ' + contact.lastName;
        }

        mapAssets(account);

        account.Has_Inbound_Lead_Submitted__c = true;

        // Re-query and merge our changes so the update sends a full Account row; VRAS.AccountPaymentPreference (BeforeUpdate) NPEs on partial rows.
        Account toUpdate = RI_AccountHelper.getAccountByAccountId(account.Id);
        toUpdate.Has_Inbound_Lead_Submitted__c = true;
        setPaymentPreferenceIfNull(toUpdate);
        if (String.isNotBlank(outreachRequestId)) {
            account.Outreach__c = outreachRequestId;
        } else {
            toUpdate.Outreach__c = null;
            toUpdate.Inbound_Lead_Form__c = insuredFormId;
        }
        try {
            update toUpdate;
        } catch (DmlException e) {
            String msg = e.getMessage();
            Logger.error(msg);
            Logger.saveLog();
        }

        if (String.isNotBlank(outreachRequestId)) {
            updateOutreachRequest();
        }

        return toUpdate;
    }

    /**
     * Set VRAS__Payment_Preference__c to default 'ACH' when null so VRAS.AccountPaymentPreference
     * (BeforeUpdate) does not throw NullPointerException.
     */
    private void setPaymentPreferenceIfNull(Account account) {
        if (account.get('VRAS__Payment_Preference__c') == null) {
            account.put('VRAS__Payment_Preference__c', 'ACH');
        }
    }

    private void mapAccount(
        Account account,
        User agentUser,
        Boolean setAddressFromForm,
        Boolean setAgencyBranchFromAgent
    ) {
        account.VRNA__Gender__c = contact.gender;
        account.VRNA__Email__c = contact.email;
        account.VRNA__Cell_Phone__c = contact.phoneNumber;
        account.Phone = contact.phoneNumber;
        account.VRNA__First_Name__c = contact.firstName;
        account.VRNA__Last_Name__c = contact.lastName;
        account.Creation_Source__c = 'ILF';

        if (String.isNotBlank(contact.dob)) {
            account.VRNA__Birthdate__c = RI_Utils.convertEpochStringToDateWithTimeReset(contact.dob);
        }

        // Only set account address when creating new account (IBLF); for existing account skip so we only update policy risk address.
        if (setAddressFromForm && contact.address != null) {
            account.ShippingStreet = account.BillingStreet = contact.address.line1;
            account.ShippingCity = account.BillingCity = contact.address.city;
            account.ShippingStateCode = account.BillingStateCode = contact.address.stateCode;
            account.ShippingPostalCode = account.BillingPostalCode = contact.address.zipCode;
            account.ShippingCountryCode = account.BillingCountryCode = null != contact.address.countryCode
                ? contact.address.countryCode
                : 'US';
            account.Mailing_County__c = contact.address.county;
        }

        if (String.isNotBlank(leadDetailsLink)) {
            account.Summary_Download_Link__c = leadDetailsLink;
        }

        // When intake form is submitted for an existing policy, do not overwrite Agency/Branch from form sender.
        if (setAgencyBranchFromAgent && agentUser != null) {
            if (!String.isBlank(agentUser.VRNA__Agency__c)) {
                account.Agency__c = agentUser.VRNA__Agency__c;
            } else {
                account.Agency__c = 'Renegade Insurance LLC';
            }
            if (!String.isBlank(agentUser.VRNA__Branch__c)) {
                account.Branch__c = agentUser.VRNA__Branch__c;
            } else {
                account.Branch__c = 'Platform';
            }
        }
    }

    private Inbound_Lead_Form__c mapInboundLeadForm(Account account) {
        if (String.isNotBlank(insuredFormId)) {
            Inbound_Lead_Form__c inboundLeadForm = RI_InboundLeadFormHelper.getInboundLeadFormById(insuredFormId);
            if (inboundLeadForm != null) {
                account.Inbound_Lead_Form__c = inboundLeadForm.Id;
                if (String.isNotBlank(inboundLeadForm.Source__c)) {
                    account.VRNA__Referral_Source__c = inboundLeadForm.Source__c;
                } else {
                    account.VRNA__Referral_Source__c = SOURCE_INSURED_CAMPAIGN;
                }
                if (String.isNotBlank(inboundLeadForm.Partner__c)) {
                    account.Partner__c = inboundLeadForm.Partner__c;
                }
                return inboundLeadForm;
            }
        } else {
            account.VRNA__Referral_Source__c = SOURCE_WEBSITE;
        }
        return null;
    }

    @TestVisible
    private User mapAccountOwner(Account account, Inbound_Lead_Form__c inboundLeadForm, Boolean assignOwnerToAgent) {
        User agentUser;

        if (inboundLeadForm != null && inboundLeadForm.Is_Marketing__c && !String.isBlank(contact.address.stateCode)) {
            List<Website_Lead_Assignment__c> websiteLeadAssignmentSettings = RI_WebsiteLeadAssignmentSelector.getWebsiteLeadAssignmentByState(
                contact.address.stateCode
            );
            if (websiteLeadAssignmentSettings.size() > 0) {
                agentUser = RI_UserHelper.getUserById(websiteLeadAssignmentSettings[0].Lead_Assignee__c);
                this.populateAssignedToForLeadBank = true;
            } else {
                agentUser = RI_UserHelper.getUserByEmailAddress(agentEmail);
            }
            this.forLeadBankIdentifier = true;
        } else if (String.isNotBlank(agentEmail)) {
            agentUser = RI_UserHelper.getUserByEmailAddress(agentEmail);
        }
        if (agentUser != null && assignOwnerToAgent) {
            account.OwnerId = agentUser.Id;
        }
        return agentUser;
    }

    private void updateOutreachRequest() {
        try {
            Outreach__c outreach = new Outreach__c(Id = outreachRequestId, Status__c = 'COMPLETED');
            update outreach;
        } catch (Exception ex) {
            Logger.error(ex.getMessage());
            Logger.saveLog();
        }
    }

    private void mapContact(Contact vrnaContact) {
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

    private Account insertOrHandleDuplicateAccount(Account account) {
        List<Database.Error> errors = new List<Database.Error>();
        Database.UpsertResult ur = Database.upsert(account, false);
        if (ur.isSuccess()) {
            // Newly-inserted account: derive Primary Producer / AM / CSR from the producer's
            // Employee Account so downstream Policy creation in mapAndSavePolicy can copy them.
            // Skipped for the duplicate-match branch below to preserve existing assignments on
            // an established customer's account.
            RI_QuickSubmissionAccountManagerHelper.assignAccountManagerAndCSR(account);
            return account;
        } else {
            errors.addAll(ur.getErrors());
            Id accountId;
            if (ur.getErrors().size() == 1 && ur.getErrors()[0] instanceof Database.DuplicateError) {
                Database.DuplicateError duplicateError = (Database.DuplicateError) ur.getErrors()[0];
                Datacloud.DuplicateResult duplicateResult = duplicateError.getDuplicateResult();
                Datacloud.MatchResult[] matchResults = duplicateResult.getMatchResults();
                Datacloud.MatchResult matchResult = matchResults[0];
                Datacloud.MatchRecord[] matchRecords = matchResult.getMatchRecords();
                ID existingID = matchRecords[0].getRecord().Id;
                if (existingID != null) {
                    accountId = matchRecords[0].getRecord().Id;
                }
            }
            if (accountId != null) {
                return RI_AccountHelper.getAccountByAccountId(accountId);
            }
        }
        Logger.error(errors.toString());
        Logger.saveLog();
        throw new InboundLeadRequestException(errors.toString());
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
        if (email != null) {
            account.VRNA__Email__c = email;
        }
        if (phoneNumber != null) {
            account.Phone = phoneNumber;
        }
    }

    private void mapLOB(Account account) {
        List<String> productTypesDesc = new List<String>();

        for (RI_OpportunityDetail opportunityDetail : opportunities) {
            if (String.isNotBlank(opportunityDetail.productType)) {
                productTypesDesc.add(RI_LOBHelper.getLOB(opportunityDetail.productType));
            }
        }
        account.VRNA__Target_LOBs__c = String.join(productTypesDesc, ';');
    }

    private void mapAssets(Account account) {
        Boolean hasAuto = false;
        if (opportunities.size() != 0) {
            List<String> productTypesDesc = new List<String>();
            List<SObject> objectsToInsert = new List<SObject>();

            for (RI_OpportunityDetail opportunityDetail : opportunities) {
                Boolean hasAssets = false;
                if (String.isNotBlank(opportunityDetail.productType)) {
                    productTypesDesc.add(RI_LOBHelper.getLOB(opportunityDetail.productType));
                    account.Type = 'Prospect';
                    account.Has_Assets__c = true;
                    policyId = mapAndSavePolicy(account, opportunityDetail);
                    if (String.isNotBlank(opportunityDetail.factTransactionId) && policyId != null) {
                        if (factTransactionOpportunityIds == null) {
                            factTransactionOpportunityIds = new Map<String, String>();
                        }
                        factTransactionOpportunityIds.put(
                            opportunityDetail.factTransactionId,
                            String.valueOf(policyId)
                        );
                    }
                    switch on (opportunityDetail.productType) {
                        when 'AUTO' {
                            if (
                                opportunityDetail.auto != null &&
                                opportunityDetail.auto.drivers != null &&
                                !opportunityDetail.auto.drivers.isEmpty()
                            ) {
                                for (RI_Driver autoDriver : opportunityDetail.auto.drivers) {
                                    Driver__c driver = mapDriver(autoDriver);
                                    driver.Account__c = account.Id;
                                    objectsToInsert.add(driver);
                                }
                            }
                            if (
                                opportunityDetail.auto != null &&
                                opportunityDetail.auto.vehicles != null &&
                                !opportunityDetail.auto.vehicles.isEmpty()
                            ) {
                                for (RI_Vehicle autoVehicle : opportunityDetail.auto.vehicles) {
                                    Vehicle__c vehicle = mapVehicle(autoVehicle);
                                    vehicle.Account__c = account.Id;
                                    objectsToInsert.add(vehicle);
                                }
                                hasAssets = true;
                                hasAuto = true;
                            }
                        }
                        when 'HOME' {
                            if (opportunityDetail.home != null) {
                                Property__c property = mapProperty(opportunityDetail.home);
                                property.Account__c = account.Id;
                                objectsToInsert.add(property);
                                hasAssets = true;
                            }
                        }
                        when 'MOTORCYCLE', 'FLOOD', 'UMBRELLA', 'WIND', 'RENTER', 'PET', 'CONDO' {
                            if (opportunityDetail.priorPolicy != null) {
                                hasAssets = true;
                            }
                        }
                        when 'TRUCKING' {
                            if (opportunityDetail.trucking != null) {
                                handleTruckingDrivers(opportunityDetail.trucking.drivers, account, objectsToInsert);
                                handleTruckingVehicles(opportunityDetail.trucking.vehicles, account, objectsToInsert);
                                mapTruckingAccountFields(opportunityDetail.trucking, account);
                                mapTruckCoverage(opportunityDetail.trucking.truckCoverage, account);
                                hasAssets = true;
                            }
                        }
                        when 'BUSINESS_OWNERS_POLICY',
                            'GENERAL_LIABILITY',
                            'ERRORS_AND_OMISSIONS',
                            'WORKERS_COMPENSATION',
                            'CYBER_LIABILITY',
                            'COMMERCIAL_UMBRELLA',
                            'COMMERCIAL_AUTO' {
                            if (opportunityDetail.priorPolicy != null) {
                                hasAssets = true;
                            }
                        }
                        when 'PROPERTY' {
                            if (opportunityDetail.properties != null && !opportunityDetail.properties.isEmpty()) {
                                hasAssets = true;
                            }
                        }
                    }
                }
            }
            if (!objectsToInsert.isEmpty()) {
                insert objectsToInsert;
            }
            if (hasAuto) {
                updatePrimaryDriver(account);
            }
            account.VRNA__Target_LOBs__c = String.join(productTypesDesc, ';');
        }
    }

    private Driver__c mapDriver(RI_Driver autoDriver) {
        Driver__c driver = new Driver__c();
        if (String.isNotBlank(autoDriver.dob)) {
            driver.Date_of_Birth__c = RI_Utils.convertEpochStringToDateWithTimeReset(autoDriver.dob);
        }
        if (policyId != null) {
            driver.Policy__c = policyId;
        }
        driver.Driver_Id_IBLF__c = autoDriver.driverId;
        driver.Driver_License__c = String.isNotBlank(autoDriver.drivingLicenseNumber)
            ? autoDriver.drivingLicenseNumber
            : '';
        driver.License_Status__c = String.isNotBlank(autoDriver.licenseStatus) ? autoDriver.licenseStatus : '';
        if (autoDriver.ageAtFirstLicense != null) {
            driver.Age_at_First_License__c = autoDriver.ageAtFirstLicense;
        }
        driver.Marital_Status__c = String.isNotBlank(autoDriver.maritalStatus) ? autoDriver.maritalStatus : '';
        driver.Gender__c = String.isNotBlank(autoDriver.gender) ? autoDriver.gender : '';
        driver.Occupation__c = String.isNotBlank(autoDriver.occupationClass) ? autoDriver.occupationClass : '';
        driver.Education_Level__c = String.isNotBlank(autoDriver.educationLevel) ? autoDriver.educationLevel : null;
        driver.State__c = String.isNotBlank(autoDriver.licensedState) ? autoDriver.licensedState : '';
        driver.Primary_Driver__c = autoDriver.primaryDriverIndicator != null
            ? autoDriver.primaryDriverIndicator
            : false;
        driver.First_Name__c = String.isNotBlank(autoDriver.firstName) ? autoDriver.firstName : '';
        driver.Last_Name__c = String.isNotBlank(autoDriver.lastName) ? autoDriver.lastName : '';
        if (autoDriver.yearsOfExperience != null) {
            driver.Years_Experience__c = autoDriver.yearsOfExperience;
        }
        if (String.isNotBlank(autoDriver.hiredDate)) {
            driver.Date_of_Hire__c = RI_Utils.convertEpochStringToDateWithTimeReset(autoDriver.hiredDate);
        }
        return driver;
    }

    private Vehicle__c mapVehicle(RI_Vehicle autoVehicle) {
        Vehicle__c vehicle = new Vehicle__c();
        if (policyId != null) {
            vehicle.Policy__c = policyId;
        }
        vehicle.Vehicle_Id_IBLF__c = autoVehicle.vehicleId;
        vehicle.Primary_Driver_IBLF__c = autoVehicle.primaryDriverId;
        vehicle.Make__c = String.isNotBlank(autoVehicle.make) ? autoVehicle.make : '';
        vehicle.Year__c = String.isNotBlank(autoVehicle.year) ? autoVehicle.year : '';
        vehicle.Model__c = String.isNotBlank(autoVehicle.model) ? autoVehicle.model : '';
        vehicle.Vehicle_Type__c = String.isNotBlank(autoVehicle.vehicleTypeCode) ? autoVehicle.vehicleTypeCode : '';
        String bodyType = VEHICLE_BODY_TYPE_MAP.get(autoVehicle.vehicleTypeCode);
        vehicle.Body_Type__c = String.isNotBlank(bodyType) ? bodyType : '';
        if (autoVehicle.value != null) {
            vehicle.Value__c = autoVehicle.value;
        }
        if (String.isNotBlank(autoVehicle.vehicleUsageCode)) {
            vehicle.Vehicle_Usage_Code__c = autoVehicle.vehicleUsageCode;
        }
        vehicle.Ownership_Code__c = String.isNotBlank(autoVehicle.ownershipCode) ? autoVehicle.ownershipCode : '';
        vehicle.New_Vehicle_Indicator__c = autoVehicle.newVehicleIndicator != null
            ? autoVehicle.newVehicleIndicator
            : false;
        vehicle.Ride_Share_Indicator__c = autoVehicle.rideShareIndicator != null
            ? autoVehicle.rideShareIndicator
            : false;
        vehicle.Alternate_Garage__c = autoVehicle.garageAddressIndicator != null
            ? autoVehicle.garageAddressIndicator
            : false;
        vehicle.VIN__c = String.isNotBlank(autoVehicle.vin) ? autoVehicle.vin : '';

        if (autoVehicle.oneWayDistance != null) {
            vehicle.One_Way_Distance__c = autoVehicle.oneWayDistance;
        }
        if (autoVehicle.annualMileage != null) {
            vehicle.Annual_Mileage__c = autoVehicle.annualMileage;
        }
        if (String.isNotBlank(autoVehicle.purchaseDate)) {
            vehicle.Purchase_Date__c = RI_Utils.convertEpochStringToDateWithTimeReset(autoVehicle.purchaseDate);
        }
        if (autoVehicle.garageAddressIndicator != null) {
            vehicle.Vehicle_Address_Line_1__c = String.isNotBlank(autoVehicle.address.line1)
                ? autoVehicle.address.line1
                : '';
        }
        if (autoVehicle.address != null) {
            vehicle.Address1Garage__c = String.isNotBlank(autoVehicle.address.formattedAddress)
                ? autoVehicle.address.formattedAddress
                : '';
            vehicle.Vehicle_Address_Line_1__c = String.isNotBlank(autoVehicle.address.line1)
                ? autoVehicle.address.line1
                : '';
            vehicle.Vehicle_Address_Line_2__c = String.isNotBlank(autoVehicle.address.line2)
                ? autoVehicle.address.line2
                : '';
            vehicle.City__c = String.isNotBlank(autoVehicle.address.city) ? autoVehicle.address.city : '';
            vehicle.County__c = String.isNotBlank(autoVehicle.address.county) ? autoVehicle.address.county : '';
            vehicle.Country_Code__c = String.isNotBlank(autoVehicle.address.countryCode)
                ? autoVehicle.address.countryCode
                : '';
            vehicle.Zip_Code__c = String.isNotBlank(autoVehicle.address.zipCode) ? autoVehicle.address.zipCode : '';
        }
        if (autoVehicle.attributes != null) {
            vehicle.AntiLock__c = String.isNotBlank(autoVehicle.attributes.antiLock)
                ? autoVehicle.attributes.antiLock
                : '';
            vehicle.Body_Type__c = String.isNotBlank(autoVehicle.attributes.bodyType)
                ? autoVehicle.attributes.bodyType
                : String.isNotBlank(bodyType) ? bodyType : '';
            vehicle.AntiTheft__c = String.isNotBlank(autoVehicle.attributes.antiTheft)
                ? autoVehicle.attributes.antiTheft
                : '';
        }

        return vehicle;
    }

    private Id mapAndSavePolicy(Account account, RI_OpportunityDetail opportunityDetail) {
        try {
            VRNA__Policy__c policy;
            Boolean isUpdate = false;

            if (String.isNotBlank(opportunityDetail.opportunityId)) {
                List<VRNA__Policy__c> existing = [
                    SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c
                    FROM VRNA__Policy__c
                    WHERE Id = :opportunityDetail.opportunityId
                    LIMIT 1
                ];
                if (existing.isEmpty()) {
                    throw new InboundLeadRequestException(
                        'Policy not found for opportunityId: ' + opportunityDetail.opportunityId
                    );
                }
                policy = existing[0];
                if (policy.VRNA__Account__c != account.Id) {
                    throw new InboundLeadRequestException('Policy does not belong to the lead account');
                }
                isUpdate = true;
            } else if (objectName == 'VRNA__Policy__c') {
                policy = new VRNA__Policy__c(Id = leadId);
                isUpdate = true;
            } else {
                policy = new VRNA__Policy__c(RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get(insuranceType));
            }

            if (!isUpdate) {
                policy.RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get(insuranceType);
            }
            // Set Policy Type only when creating a new policy (policy.Id null); do not overwrite on update. For trucking, leave null so user selects specific type.
            if (policy.VRNA__Policy_Type__c == null) {
                policy.VRNA__Policy_Type__c = RI_LOBHelper.getLOB(opportunityDetail.productType);
            }
            if (!String.isBlank(opportunityDetail.effectiveDate)) {
                policy.VRNA__Effective_Date__c = RI_Utils.convertEpochStringToDateWithTimeReset(
                    opportunityDetail.effectiveDate
                );
                account.Effective_Date__c = RI_Utils.convertEpochStringToDateWithTimeReset(
                    opportunityDetail.effectiveDate
                );
                policy.VRNA__Expiration_Date__c = RI_Utils.convertEpochStringToDateWithTimeReset(
                        opportunityDetail.effectiveDate
                    )
                    .addDays(365);
            } else if (!isUpdate) {
                policy.VRNA__Effective_Date__c = Date.today();
                policy.VRNA__Expiration_Date__c = Date.today().addDays(365);
            }

            // When updating an existing policy (intake form submitted for existing policy), preserve
            // Primary Producer, Agency, and Branch—do not overwrite with the form sender.
            if (!isUpdate) {
                if (!String.isBlank(account.Agency__c)) {
                    policy.VRNA__Agency__c = account.Agency__c;
                } else {
                    policy.VRNA__Agency__c = 'Renegade Insurance LLC';
                }

                if (!String.isBlank(account.Agency__c)) {
                    policy.VRNA__Branch__c = account.Branch__c;
                } else {
                    policy.VRNA__Branch__c = 'Platform';
                }
            }

            if (this.populateAssignedToForLeadBank != null && this.populateAssignedToForLeadBank) {
                policy.Lead_Assigned_To__c = account.OwnerId;
            }

            // Trucking: billing (contact) → policy mailing; physical address → policy risk address.
            if (insuranceType == INSURANCE_TYPE_TRUCKING && opportunityDetail.trucking != null) {
                mapTruckingPolicyAddresses(policy, account, opportunityDetail.trucking);
            } else {
                // Use intake form address when available (e.g. existing account flow where account address is not updated).
                if (this.contact != null && this.contact.address != null) {
                    policy.VRNA__Address_1__c = contact.address.line1;
                    policy.VRNA__City__c = contact.address.city;
                    policy.VRNA__State_txt__c = contact.address.stateCode;
                    policy.VRNA__Postal_Code__c = contact.address.zipCode;
                    policy.VRNA__Policy_Issuing_State_picklist__c = contact.address.stateCode;
                    policy.Risk_Address__Street__s = contact.address.line1;
                    policy.Risk_Address__City__s = contact.address.city;
                    policy.Risk_Address__StateCode__s = contact.address.stateCode;
                    policy.Risk_Address__PostalCode__s = contact.address.zipCode;
                    policy.Risk_Address__CountryCode__s = String.isNotBlank(contact.address.countryCode)
                        ? contact.address.countryCode
                        : 'US';
                } else {
                    setPolicyAddressFromAccount(policy, account);
                }
            }
            policy.VRNA__Department__c = POLICY_INSURANCE_TYPE_TO_DEPARTMENT.get(insuranceType);
            policy.VRNA__Status__c = 'Pre-Qualification';
            if (!isUpdate) {
                policy.VRNA__Primary_Producer__c = account.OwnerId;
                policy.OwnerId = account.OwnerId;
                policy.VRNA__Account_Manager__c = account.VRNA__Account_Manager__c;
                policy.Customer_Service_Representative__c = account.Customer_Service_Rep__c;
            }
            policy.VRNA__Account__c = account.Id;
            policy.Is_Lead_Bank__c = this.forLeadBankIdentifier != null ? this.forLeadBankIdentifier : false;
            if (String.isNotBlank(opportunityDetail.factTransactionId)) {
                policy.Inbound_Lead_Opportunity_Id__c = opportunityDetail.factTransactionId;
            }

            if (isUpdate) {
                update policy;
            } else {
                insert policy;
            }
            return policy.Id;
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
        return null;
    }

    /**
     * @description For trucking inbound: map billing (contact address) to policy mailing; physical address to policy risk address.
     */
    private void mapTruckingPolicyAddresses(VRNA__Policy__c policy, Account account, RI_TruckingOpportunity trucking) {
        // Physical address → policy risk address
        if (trucking.physicalAddress != null) {
            policy.VRNA__Address_1__c = trucking.physicalAddress.line1;
            policy.VRNA__City__c = trucking.physicalAddress.city;
            policy.VRNA__State_txt__c = trucking.physicalAddress.stateCode;
            policy.VRNA__Postal_Code__c = trucking.physicalAddress.zipCode;
            policy.VRNA__Policy_Issuing_State_picklist__c = trucking.physicalAddress.stateCode;
            policy.Risk_Address__Street__s = trucking.physicalAddress.line1;
            policy.Risk_Address__City__s = trucking.physicalAddress.city;
            policy.Risk_Address__StateCode__s = trucking.physicalAddress.stateCode;
            policy.Risk_Address__PostalCode__s = trucking.physicalAddress.zipCode;
            policy.Risk_Address__CountryCode__s = String.isNotBlank(trucking.physicalAddress.countryCode)
                ? trucking.physicalAddress.countryCode
                : 'US';
        } else if (this.contact != null && this.contact.address != null) {
            policy.Risk_Address__Street__s = contact.address.line1;
            policy.Risk_Address__City__s = contact.address.city;
            policy.Risk_Address__StateCode__s = contact.address.stateCode;
            policy.Risk_Address__PostalCode__s = contact.address.zipCode;
            policy.Risk_Address__CountryCode__s = String.isNotBlank(contact.address.countryCode)
                ? contact.address.countryCode
                : 'US';
        } else {
            policy.Risk_Address__Street__s = account.ShippingStreet;
            policy.Risk_Address__City__s = account.ShippingCity;
            policy.Risk_Address__StateCode__s = account.ShippingStateCode;
            policy.Risk_Address__PostalCode__s = account.ShippingPostalCode;
            policy.Risk_Address__CountryCode__s = String.isNotBlank(account.ShippingCountryCode)
                ? account.ShippingCountryCode
                : 'US';
        }
    }

    private void setPolicyAddressFromAccount(VRNA__Policy__c policy, Account account) {
        policy.VRNA__Address_1__c = account.ShippingStreet;
        policy.VRNA__City__c = account.ShippingCity;
        policy.VRNA__State_txt__c = account.ShippingStateCode;
        policy.VRNA__Postal_Code__c = account.ShippingPostalCode;
        policy.VRNA__Policy_Issuing_State_picklist__c = account.ShippingStateCode;
        policy.Risk_Address__Street__s = account.ShippingStreet;
        policy.Risk_Address__City__s = account.ShippingCity;
        policy.Risk_Address__StateCode__s = account.ShippingStateCode;
        policy.Risk_Address__PostalCode__s = account.ShippingPostalCode;
        policy.Risk_Address__CountryCode__s = String.isNotBlank(account.ShippingCountryCode)
            ? account.ShippingCountryCode
            : 'US';
    }

    private Property__c mapProperty(RI_HomeOpportunity home) {
        System.debug('Home : ' + home);
        Property__c property = new Property__c();
        if (home.purchaseAmount != null) {
            property.Purchase_Amount__c = home.purchaseAmount;
        }
        if (policyId != null) {
            property.Policy__c = policyId;
        }
        property.Purchase_Year__c = String.isNotBlank(home.purchaseYear) ? home.purchaseYear : '';
        property.Trampoline_on_Premises__c = home.trampolineOnPremisesIndicator != null
            ? home.trampolineOnPremisesIndicator
            : false;
        property.Solid_Fuel_Heater__c = home.solidFuelHeaterIndicator != null ? home.solidFuelHeaterIndicator : false;
        property.Swimming_Pool__c = home.swimmingPoolIndicator != null ? home.swimmingPoolIndicator : false;

        if (home.swimmingPool != null) {
            property.Swimming_Pool_Approved_Fence__c = home.swimmingPool.approvedFenceIndicator != null
                ? home.swimmingPool.approvedFenceIndicator
                : false;
            property.Swimming_Pool_Diving_Board__c = home.swimmingPool.divingBoardIndicator != null
                ? home.swimmingPool.divingBoardIndicator
                : false;
        }
        if (home.hotTub != null) {
            property.Hot_Tub_Type__c = String.isNotBlank(home.hotTub.hotTubType) ? home.hotTub.hotTubType : '';
        }
        if (home.address != null) {
            property.Property_Street__c = String.isNotBlank(home.address.line1) ? home.address.line1 : '';
            property.Property_Street_Line_2__c = String.isNotBlank(home.address.line2) ? home.address.line2 : '';
            property.Property_City__c = String.isNotBlank(home.address.city) ? home.address.city : '';
            property.Property_County__c = String.isNotBlank(home.address.county) ? home.address.county : '';
            property.Property_State__c = String.isNotBlank(home.address.stateCode) ? home.address.stateCode : '';
            property.Property_Postal_Code__c = String.isNotBlank(home.address.zipCode) ? home.address.zipCode : '';
            property.Property_Zip_Code__c = String.isNotBlank(home.address.zipCode) ? home.address.zipCode : '';
            property.Property_Country__c = String.isNotBlank(home.address.countryCode) ? home.address.countryCode : '';
        }
        if (home.occupancy != null) {
            property.Dwell_Use__c = String.isNotBlank(home.occupancy.dwellUse) ? home.occupancy.dwellUse : '';
            if (home.occupancy.numberOfRooms != null) {
                property.Number_of_Rooms__c = home.occupancy.numberOfRooms;
            }
        }
        if (home.construction != null) {
            property.Year_Built__c = String.isNotBlank(home.construction.yearBuilt) ? home.construction.yearBuilt : '';
            if (home.construction.buildingArea != null) {
                property.Square_Footage__c = home.construction.buildingArea;
            }
            property.Number_of_Stories__c = String.isNotBlank(home.construction.numberOfStories)
                ? home.construction.numberOfStories
                : '';
            if (home.construction.numberOfFullBaths != null) {
                property.Number_of_Full_Baths__c = home.construction.numberOfFullBaths;
            }
            if (home.construction.numberOfHalfBaths != null) {
                property.Number_of_Half_Baths__c = home.construction.numberOfHalfBaths;
            }
            property.Primary_Heat_Source__c = String.isNotBlank(home.construction.primaryHeatSource)
                ? home.construction.primaryHeatSource
                : '';
            property.Construction_Type__c = String.isNotBlank(home.construction.constructionType)
                ? home.construction.constructionType
                : '';
            property.Construction_Style__c = String.isNotBlank(home.construction.constructionStyle)
                ? home.construction.constructionStyle
                : '';
            property.Foundation_Type__c = String.isNotBlank(home.construction.foundationType)
                ? home.construction.foundationType
                : '';
            property.Roof_Shape_Type__c = String.isNotBlank(home.construction.roofShapeType)
                ? home.construction.roofShapeType
                : '';
            property.Roof_Material_Type__c = String.isNotBlank(home.construction.roofMaterialType)
                ? home.construction.roofMaterialType
                : '';
        }
        if (home.inspectionValuation != null) {
            property.Garage_Type__c = String.isNotBlank(home.inspectionValuation.garageType)
                ? home.inspectionValuation.garageType
                : '';
            if (String.isNotBlank(home.inspectionValuation.numberOfGarages)) {
                property.Number_of_Garages__c = home.inspectionValuation.numberOfGarages;
            }
        }
        if (home.buildingProtection != null) {
            property.Burglar_Protection_Device__c = home.buildingProtection.burglarProtectionDeviceIndicator != null
                ? home.buildingProtection.burglarProtectionDeviceIndicator
                : false;
            property.Fire_Protection_Device__c = home.buildingProtection.fireProtectionDeviceIndicator != null
                ? home.buildingProtection.fireProtectionDeviceIndicator
                : false;
            property.Sprinkler_Protection_Device__c = home.buildingProtection.sprinklerProtectionDeviceIndicator != null
                ? home.buildingProtection.sprinklerProtectionDeviceIndicator
                : false;
            property.Fire_Extinguishers__c = home.buildingProtection.fireExtinguishersIndicator != null
                ? home.buildingProtection.fireExtinguishersIndicator
                : false;
            property.Smoke_Detectors__c = home.buildingProtection.smokeDetectionDeviceIndicator != null
                ? home.buildingProtection.smokeDetectionDeviceIndicator
                : false;
            property.Door_Locks__c = home.buildingProtection.doorLockIndicator != null
                ? home.buildingProtection.doorLockIndicator
                : false;
            property.Fire_Protection_Class_Code__c = home.buildingProtection.fireProtectionClassCode;
            if (home.buildingProtection.numberOfFireDivisions != null) {
                property.Number_of_Fire_Divisions__c = home.buildingProtection.numberOfFireDivisions;
            }
            if (home.buildingProtection.numberOfFireExtinguishers != null) {
                property.Number_of_Fire_Extinguishers__c = home.buildingProtection.numberOfFireExtinguishers;
            }
        }
        if (home.animalExposure != null) {
            property.Animal_Exposure__c = home.animalExposure.animalExposureIndicator != null
                ? home.animalExposure.animalExposureIndicator
                : false;
        }
        if (home.buildingImprovement != null) {
            property.Roofing_Updated__c = home.buildingImprovement.roofingSystemUpdateIndicator != null
                ? home.buildingImprovement.roofingSystemUpdateIndicator
                : false;
            if (String.isNotBlank(home.buildingImprovement.roofingUpdatedType)) {
                property.Roofing_Update__c = home.buildingImprovement.roofingUpdatedType;
            }
            if (String.isNotBlank(home.buildingImprovement.roofingUpdatedYear)) {
                property.Roofing_Update_Year__c = home.buildingImprovement.roofingUpdatedYear;
            }
            property.Heating_System_Updated__c = home.buildingImprovement.heatingSystemUpdateIndicator != null
                ? home.buildingImprovement.heatingSystemUpdateIndicator
                : false;
            if (String.isNotBlank(home.buildingImprovement.heatingUpdatedType)) {
                property.Heating_Update__c = home.buildingImprovement.heatingUpdatedType;
            }
            if (String.isNotBlank(home.buildingImprovement.heatingUpdatedYear)) {
                property.Heating_Update_Year__c = home.buildingImprovement.heatingUpdatedYear;
            }
            property.Electrical_System_Updated__c = home.buildingImprovement.electricalSystemUpdateIndicator != null
                ? home.buildingImprovement.electricalSystemUpdateIndicator
                : false;
            if (String.isNotBlank(home.buildingImprovement.electricalUpdatedType)) {
                property.Electrical_Update__c = home.buildingImprovement.electricalUpdatedType;
            }
            if (String.isNotBlank(home.buildingImprovement.electricalUpdatedYear)) {
                property.Electrical_Update_Year__c = home.buildingImprovement.electricalUpdatedYear;
            }
            property.Plumbing_System_Updated__c = home.buildingImprovement.plumbingSystemUpdateIndicator != null
                ? home.buildingImprovement.plumbingSystemUpdateIndicator
                : false;
            if (String.isNotBlank(home.buildingImprovement.plumbingUpdatedType)) {
                property.Plumbing_Update__c = home.buildingImprovement.plumbingUpdatedType;
            }
            if (String.isNotBlank(home.buildingImprovement.plumbingUpdatedYear)) {
                property.Plumbing_Update_Year__c = home.buildingImprovement.plumbingUpdatedYear;
            }
        }
        return property;
    }

    private static void updatePrimaryDriver(Account account) {
        List<Driver__c> drivers = [SELECT Id, Driver_Id_IBLF__c FROM Driver__c WHERE Account__c = :account.Id];
        List<Vehicle__c> vehicles = [SELECT Id, Primary_Driver_IBLF__c FROM Vehicle__c WHERE Account__c = :account.Id];

        if (!drivers.isEmpty() && !vehicles.isEmpty()) {
            Map<String, Id> driverMap = new Map<String, Id>();
            List<Vehicle__c> vehiclesToUpdate = new List<Vehicle__c>();

            for (Driver__c driver : drivers) {
                if (null != driver.Driver_Id_IBLF__c && driver.Driver_Id_IBLF__c != '') {
                    driverMap.put(driver.Driver_Id_IBLF__c, driver.Id);
                }
            }

            for (Vehicle__c vehicle : vehicles) {
                String primaryDriverIdIBLF = vehicle.Primary_Driver_IBLF__c;
                if (String.isNotBlank(primaryDriverIdIBLF) && driverMap.containsKey(primaryDriverIdIBLF)) {
                    vehicle.Primary_Driver__c = driverMap.get(primaryDriverIdIBLF);
                    vehiclesToUpdate.add(vehicle);
                }
            }

            if (!vehiclesToUpdate.isEmpty()) {
                update vehiclesToUpdate;
            }
        }
    }

    private void handleTruckingDrivers(List<RI_Driver> drivers, Account account, List<SObject> objectsToInsert) {
        if (drivers != null && !drivers.isEmpty()) {
            for (RI_Driver truckingDriver : drivers) {
                Driver__c driver = mapDriver(truckingDriver);
                driver.Account__c = account.Id;
                objectsToInsert.add(driver);
            }
        }
    }

    private void handleTruckingVehicles(List<RI_Vehicle> vehicles, Account account, List<SObject> objectsToInsert) {
        if (vehicles != null && !vehicles.isEmpty()) {
            for (RI_Vehicle truckingVehicle : vehicles) {
                Vehicle__c vehicle = mapVehicle(truckingVehicle);
                vehicle.Account__c = account.Id;
                objectsToInsert.add(vehicle);
            }
        }
    }

    private void mapTruckingAccountFields(RI_TruckingOpportunity trucking, Account account) {
        if (trucking.driverLicenseNumber != null) {
            account.VRNA__Drivers_License__c = trucking.driverLicenseNumber;
        }
        if (trucking.driverLicenseState != null) {
            account.VRNA__License_State__c = trucking.driverLicenseState;
        }
        if (String.isNotBlank(trucking.fein)) {
            account.VRNA__Federal_TaxID__c = trucking.fein;
        }
        if (String.isNotBlank(trucking.dotNumber)) {
            account.DOT_Number__c = trucking.dotNumber;
        }
        if (String.isNotBlank(trucking.motorCarrierNumber)) {
            account.MC_Number__c = trucking.motorCarrierNumber;
        }
        if (trucking.physicalAddress != null) {
            account.ShippingStreet = trucking.physicalAddress.line1;
            account.ShippingCity = trucking.physicalAddress.city;
            account.ShippingStateCode = trucking.physicalAddress.stateCode;
            account.ShippingPostalCode = trucking.physicalAddress.zipCode;
            account.ShippingCountryCode = String.isNotBlank(trucking.physicalAddress.countryCode)
                ? trucking.physicalAddress.countryCode
                : 'US';
            account.Mailing_County__c = trucking.physicalAddress.county;
        }
    }

    private void mapTruckCoverage(RI_TruckingOpportunity.RI_TruckCoverage coverage, Account account) {
        if (String.isNotBlank(coverage.radiusOfOperation)) {
            account.Radius_of_Operation__c = coverage.radiusOfOperation;
        }
        if (String.isNotBlank(coverage.commoditiesHauled)) {
            account.Commodities_Hauled__c = coverage.commoditiesHauled;
        }
        if (coverage.motorTruckCargoLimit != null) {
            account.Motor_Truck_Cargo_Limit__c = coverage.motorTruckCargoLimit;
        }
        if (coverage.trailerInterchangeLimit != null) {
            account.Trailer_Interchange_Limit__c = coverage.trailerInterchangeLimit;
        }
        if (coverage.nonOwnedTrailerLimit != null) {
            account.Non_Owned_Trailer_Limit__c = coverage.nonOwnedTrailerLimit;
        }
        if (coverage.generalLiabilityCoverage != null) {
            account.GeneralLiability__c = coverage.generalLiabilityCoverage;
        }
        if (coverage.combinedSingleLimit != null) {
            account.Combined_Single_Limit__c = coverage.combinedSingleLimit;
        }
    }

    /** @description patch Account */
    public Account patchAccount() {
        Account account;
        if (String.isNotBlank(leadId) && !interestedProducts.isEmpty()) {
            account = RI_AccountHelper.getAccountByAccountId(leadId);
            account.VRNA__Target_LOBs__c = ';' + String.join(RI_LOBHelper.getLOBs(interestedProducts), ';');
            account.Has_Interested_Products__c = true;
            update account;
        } else {
            throw new InboundLeadRequestException(ACCOUNT_MISSING_MESSAGE);
        }
        return account;
    }

    /** @description InboundLeadRequestException class */
    public class InboundLeadRequestException extends Exception {
    }
}
