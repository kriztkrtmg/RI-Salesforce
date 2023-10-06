public with sharing class QuotePriorPolicy {
    public String continuousInsuranceCode,
            insurerName;
    public Long expirationDate;
    public Integer continuousCoverageDuration,
            lengthTimeWithPreviousInsurer;
    public String policyTerminatedCode;
    public Double policyAmount;
    public Map<String, QuoteAnswer> questionAnswers; //Key here is Question Code
}