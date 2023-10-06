public with sharing class QuotePolicyData {
    public QuoteStatusOfTransaction statusOfTransaction;
    public List<QuoteVehicle> vehicles;
    public List<QuoteDriverVehicle> driverVehicles;
    public List<QuoteDriver> drivers;
    public QuoteAutoDiscount discount;
    public QuoteAutoPolicy policy;
    public List<QuotePriorPolicy> priorPolicies;
    public QuoteInsured insured;
}