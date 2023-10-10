// This is a wrapper for the Incoming Inbound Lead Request coming from
// Insured API
@SuppressWarnings('PMD.VariableNamingConventions,PMD.ExcessivePublicCount,PMD.CognitiveComplexity,PMD.NcssMethodCount,PMD.TooManyFields')
public without sharing class RI_IncomingInboundLeadRequest {
    private static final String INSURANCE_TYPE_PERSONAL = 'PERSONAL';
    private static final String INSURANCE_TYPE_COMMERCIAL = 'COMMERCIAL';
    private static final String INSURANCE_TYPE_TRUCKING = 'TRUCKING';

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
        legalEntityType; //should map to a picklist
    public NaicsCodeInfo naicsCode;
    public List<String> linesToQuote = new List<String>();
    public Integer numberOfFullTimeEmployees,
        numberOfPartTimeEmployees;
    public String description, //Business description?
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

        Account account = new Account();

        if (String.isNotBlank(agentEmail)) {
            User agentUser = RI_UserHelper.getUserByEmailAddress(agentEmail);
            if (agentUser != null) {
               account.OwnerId = agentUser.Id;
            }
        }

        if (String.isNotBlank(businessName) && insuranceType != INSURANCE_TYPE_PERSONAL) {
            account.Name = businessName;
        } else {
            account.Name = contact.firstName + ' ' + contact.lastName;
        }
          insert account;
          
          return account;

    }
    
}