public with sharing class RI_QuotePolicyData {
    public RI_QuoteStatusOfTransaction statusOfTransaction;
    public List<RI_QuoteVehicle> vehicles;
    public List<RI_QuoteDriverVehicle> driverVehicles;
    public List<RI_QuoteDriver> drivers;
    public RI_QuoteAutoDiscount discount;
    public RI_QuoteAutoPolicy policy;
    public List<RI_QuotePriorPolicy> priorPolicies;
    public RI_QuoteInsured insured;
}