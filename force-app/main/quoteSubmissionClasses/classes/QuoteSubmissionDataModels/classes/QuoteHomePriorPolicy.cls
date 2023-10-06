public with sharing class QuoteHomePriorPolicy {
    public String insurerName;
    public Double policyAmount;
    public Long expirationDate;
    public Integer lengthTimeWithPreviousInsurer,
        continuousCoverageDuration;
    public Map<String, QuoteAnswer> questionAnswers; //Key here is Question Code
}