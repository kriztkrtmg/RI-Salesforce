// This is a wrapper for the Incoming Inbound Lead Request coming from
// Insured API
@SuppressWarnings('PMD.VariableNamingConventions,PMD.ExcessivePublicCount,PMD.CognitiveComplexity,PMD.NcssMethodCount,PMD.TooManyFields')
public without sharing class RI_IncomingInboundLeadRequest {
    private static final String INSURANCE_TYPE_PERSONAL = 'PERSONAL';
    private static final String INSURANCE_TYPE_COMMERCIAL = 'COMMERCIAL';
    private static final String SOURCE_WEBSITE = 'Website ';
    private static final String SOURCE_INSURED_CAMPAIGN = 'Inbound Lead Form';
    private static final String ACCOUNT_RT_DEVNAME_PERSONAL = 'Individual_Account_Suspect_Prospect'; 
    private static final String ACCOUNT_RT_DEVNAME_COMMERCIAL = 'Business_Account_Suspect_Prospect';

	private static final Map<String, RecordTypeInfo> ACCOUNT_RT_DEVNAME_TO_RTI = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();
	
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
        
        this.mapInboundLeadForm(account);
        
        this.mapBusiness(account);
		        
        if (null != contact){
            this.mapAccount(account);
            this.mapContact(vrnaContact);
        }
        
        this.mapPolicies(account);
        
        insert account;
        
        vrnaContact.AccountId = account.Id;
        
        insert vrnaContact;
        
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
        
        if (String.isNotBlank(businessName) && insuranceType != INSURANCE_TYPE_PERSONAL) {
            account.Name = businessName;
        } else {
            account.Name = contact.firstName + ' ' + contact.lastName;
        }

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
    
    private void mapPolicies(Account account){
        
        if (opportunities.size() != 0) {
            List<String> productTypesDesc = new List<String>();
            for (RI_OpportunityDetail opportunityDetail : opportunities) {
                //TODO map policies if there are any
                if (String.isNotBlank(opportunityDetail.productType)) {
                    productTypesDesc.add(opportunityDetail.productTypeDesc);
                }
            }
            account.VRNA__Target_LOBs__c = String.join(productTypesDesc, ';');
        }

        
    }
    
    public Account patchAccount(Account account) {
        if (!interestedProducts.isEmpty()) {
            account.VRNA__Target_LOBs__c = String.join(interestedProducts, ';');
        }
        return account;
     }
}