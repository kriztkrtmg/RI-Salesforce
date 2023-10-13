public with sharing class RI_QuoteHomePolicy {
    public Map<String, RI_QuoteAddress> questionAnswers;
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