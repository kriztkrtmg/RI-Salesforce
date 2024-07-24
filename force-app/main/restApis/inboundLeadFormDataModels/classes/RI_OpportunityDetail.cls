// This is a wrapper object for the Opportunity Detail object on the Incoming Inbound Lead Request
@isTest
public with sharing class RI_OpportunityDetail {
    public String productType;
    public String productTypeDesc;
    public String effectiveDate;
    public PriorPolicy priorPolicy;
    public RI_AutoOpportunity auto;
    public RI_HomeOpportunity home;
    public RI_TruckingOpportunity trucking;
    public List<Property> properties; 

    public List<Document> documents;

    public class PriorPolicy {
        public Boolean priorPolicyIndicator;
        public String carrierCode,
            expirationDate,
            totalPremium,
            policyTermCode;
    }

    public class Document {
        public String dmsId,
            name,
            type,
            subType,
            label,
            extension,
            downloadUri;
        public Integer size;
    }

    public class Property {
        public RI_Address address; 
    }
}