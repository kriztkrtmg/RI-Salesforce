public with sharing class QuoteHomePolicy {
    public Map<String, QuoteAnswer> questionAnswers;
    public Boolean packageIndicator;
    public FinancialInterest financialInterest;

    public class FinancialInterest {
        public Boolean firstMortgageeIndicator,
            secondMortgageeIndicator,
            thirdMortgageeIndicator,
            coSignerIndicator,
            equityLineOfCreditIndicator;
        public Integer numberOfOtherInterests;
    }
}