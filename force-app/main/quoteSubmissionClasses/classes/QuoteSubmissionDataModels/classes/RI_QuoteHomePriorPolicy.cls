public with sharing class RI_QuoteHomePriorPolicy {
    public String insurerName;
    public Double policyAmount;
    public Long expirationDate;
    public Integer lengthTimeWithPreviousInsurer,
        continuousCoverageDuration;
    public Map<String, RI_QuoteAddress> questionAnswers; //Key here is Question Code
}