public with sharing class RI_QuotePriorPolicy {
    public String continuousInsuranceCode,
            insurerName;
    public Long expirationDate;
    public Integer continuousCoverageDuration,
            lengthTimeWithPreviousInsurer;
    public String policyTerminatedCode;
    public Double policyAmount;
    public Map<String, RI_QuoteAddress> questionAnswers; //Key here is Question Code
}