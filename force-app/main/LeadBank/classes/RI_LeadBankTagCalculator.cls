/**
 * @description Utility class for calculating Lead Bank tags based on business rules
 * @author Renegade AI
 * @group Lead Bank
 */
public class RI_LeadBankTagCalculator {
    private static final Integer NEW_LEAD_DAYS = 5;
    private static final Integer URGENT_DAYS = 5;
    private static final Integer LATE_DAYS = 6;
    private static final Set<String> INITIAL_STATUSES = new Set<String>{ 'Pre-Qualification', 'Quoting' };
    private static final Set<String> HIGH_INTENT_SOURCES = new Set<String>{'Referral Partner','Customer Referral','Agency Website'};

    /**
     * @description Wrapper class for tag rules parameters
     */
    public class TagRulesParams {
        /** @description List to add tags to */
        public List<String> tags { get; set; }
        /** @description Whether lead is new */
        public Boolean isNewLead { get; set; }
        /** @description Whether lead is urgent */
        public Boolean isUrgent { get; set; }
        /** @description Whether lead is late */
        public Boolean isLate { get; set; }
        /** @description Whether lead is bundle */
        public Boolean isBundleLead { get; set; }
        /** @description Whether lead is high intent */
        public Boolean isHighIntent { get; set; }
    }

    /**
     * @description Calculates Lead Bank tags for a policy
     * @param policy Policy record
     * @param accountHasMultiplePolicies Map indicating if accounts have multiple policies
     * @return String Comma-separated list of tags
     */
    public static String calculateTag(
        VRNA__Policy__c policy,
        Map<Id, Boolean> accountHasMultiplePolicies
    ) {
        List<String> tags = new List<String>();
        Date today = Date.today();
        Date createdDate = extractDateFromDateTime(policy.CreatedDate);

        Boolean isNewLead = checkNewLead(createdDate, today);
        Boolean isUrgent = checkUrgent(policy.VRNA__Effective_Date__c, today);
        Boolean isLate = checkLate(createdDate, policy.VRNA__Status__c, today);
        Boolean isBundleLead = checkBundleLead(policy.VRNA__Account__c, accountHasMultiplePolicies);
        Boolean isHighIntent = checkHighIntent(policy.VRNA__Account__r?.VRNA__Referral_Source__c);

        TagRulesParams tagParams = new TagRulesParams();
        tagParams.tags = tags;
        tagParams.isNewLead = isNewLead;
        tagParams.isUrgent = isUrgent;
        tagParams.isLate = isLate;
        tagParams.isBundleLead = isBundleLead;
        tagParams.isHighIntent = isHighIntent;
        applyTagRules(tagParams);

        return String.join(tags, ', ');
    }

    /**
     * @description Extracts Date from DateTime
     * @param dateTimeValue DateTime value
     * @return Date Extracted date
     */
    private static Date extractDateFromDateTime(DateTime dateTimeValue) {
        if (dateTimeValue == null) {
            return null;
        }
        return Date.newInstance(dateTimeValue.year(), dateTimeValue.month(), dateTimeValue.day());
    }

    /**
     * @description Checks if lead is new (created within NEW_LEAD_DAYS)
     * @param createdDate Lead creation date
     * @param today Today's date
     * @return Boolean True if lead is new
     */
    private static Boolean checkNewLead(Date createdDate, Date today) {
        if (createdDate == null) {
            return false;
        }
        Integer daysSinceCreation = createdDate.daysBetween(today);
        return daysSinceCreation <= NEW_LEAD_DAYS;
    }

    /**
     * @description Checks if lead is urgent (effective date within URGENT_DAYS)
     * @param effectiveDate Policy effective date
     * @param today Today's date
     * @return Boolean True if lead is urgent
     */
    private static Boolean checkUrgent(Date effectiveDate, Date today) {
        if (effectiveDate == null) {
            return false;
        }
        Integer daysUntilEffective = today.daysBetween(effectiveDate);
        return daysUntilEffective >= 0 && daysUntilEffective < URGENT_DAYS;
    }

    /**
     * @description Checks if lead is late (created LATE_DAYS+ ago and still in initial status)
     * @param createdDate Lead creation date
     * @param status Policy status
     * @param today Today's date
     * @return Boolean True if lead is late
     */
    private static Boolean checkLate(Date createdDate, String status, Date today) {
        if (createdDate == null) {
            return false;
        }
        Integer daysSinceCreation = createdDate.daysBetween(today);
        if (daysSinceCreation >= LATE_DAYS) {
            return INITIAL_STATUSES.contains(status);
        }
        return false;
    }

    /**
     * @description Checks if lead is a bundle lead (account has multiple policies)
     * @param accountId Account ID
     * @param accountHasMultiplePolicies Map indicating if accounts have multiple policies
     * @return Boolean True if lead is bundle
     */
    private static Boolean checkBundleLead(Id accountId, Map<Id, Boolean> accountHasMultiplePolicies) {
        if (accountId == null || accountHasMultiplePolicies == null) {
            return false;
        }
        return accountHasMultiplePolicies.get(accountId) == true;
    }

    /**
     * @description Checks if lead is high intent (from specific referral sources)
     * @param referralSource Account referral source
     * @return Boolean True if lead is high intent
     */
    private static Boolean checkHighIntent(String referralSource) {
        if (referralSource == null) {
            return false;
        }
        return HIGH_INTENT_SOURCES.contains(referralSource);
    }

    /**
     * @description Applies tag priority rules and adds tags to list
     * @param params TagRulesParams containing tag rule details
     */
    private static void applyTagRules(TagRulesParams params) {
        // Priority: New/Urgent (mutually exclusive), then Late, then Bundle, then High Intent
        if (params.isNewLead && !params.isUrgent) {
            params.tags.add('New');
        } else if (params.isUrgent) {
            params.tags.add('Urgent');
        }

        if (params.isLate) {
            params.tags.add('Late');
        }

        if (params.isBundleLead) {
            params.tags.add('Bundle Lead');
        }

        if (params.isHighIntent) {
            params.tags.add('High Intent');
        }
    }
}