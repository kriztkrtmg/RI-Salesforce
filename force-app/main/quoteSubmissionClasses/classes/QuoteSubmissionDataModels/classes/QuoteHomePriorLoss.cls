public with sharing class QuoteHomePriorLoss {
    public Boolean priorClaimIndicator;
    public List<LossInfo> lossInfos;

    public class LossInfo {
        public String lossDescription;
        public Long lossDate;
        public Double totalPaidAmount;
        public Boolean catastropheLossIndicator;
    }
}