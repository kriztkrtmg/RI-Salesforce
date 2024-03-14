public with sharing class RI_QuoteHomePriorLoss {
    public Boolean priorClaimIndicator;
    public List<LossInfo> lossInfos;
    public String floodLoss;

    public class LossInfo {
        public String lossDescription;
        public Long lossDate;
        public Double totalPaidAmount;
        public Boolean catastropheLossIndicator;
    }
}