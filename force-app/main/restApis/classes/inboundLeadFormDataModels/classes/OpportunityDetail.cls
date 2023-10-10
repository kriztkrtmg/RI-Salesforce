// This is a wrapper object for the Opportunity Detail object on the Incoming Inbound Lead Request
public with sharing class OpportunityDetail {
    public String productType;
    public String productTypeDesc;
    public String effectiveDate;
    public PriorPolicy priorPolicy;
    public AutoOpportunity auto;
    public HomeOpportunity home;
    public TruckingOpportunity trucking;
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
        public Address address; 
    }
}