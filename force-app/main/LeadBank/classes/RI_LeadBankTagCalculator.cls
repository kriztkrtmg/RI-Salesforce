/**
 * @description Utility class for calculating Lead Bank tags based on business rules
 * @author Renegade AI
 * @group Lead Bank
 * @deprecated This class is no longer used. Tag calculation is now handled by the Lead_Bank_Tag__c formula field on Policy.
 * All methods have been commented out as the functionality has been moved to a formula field.
 */
public class RI_LeadBankTagCalculator {
    // This class is deprecated - tag calculation is now done by Lead_Bank_Tag__c formula field
    // All methods have been removed as they are no longer needed
    
    /*
    private static final Integer NEW_LEAD_DAYS = 5;
    private static final Integer URGENT_DAYS = 5;
    private static final Integer LATE_DAYS = 6;
    private static final Set<String> INITIAL_STATUSES = new Set<String>{ 'Pre-Qualification', 'Quoting' };
    private static final Set<String> HIGH_INTENT_SOURCES = new Set<String>{'Referral Partner','Customer Referral','Agency Website'};

    public class TagRulesParams {
        public List<String> tags { get; set; }
        public Boolean isNewLead { get; set; }
        public Boolean isUrgent { get; set; }
        public Boolean isLate { get; set; }
        public Boolean isBundleLead { get; set; }
        public Boolean isHighIntent { get; set; }
    }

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

    private static Date extractDateFromDateTime(DateTime dateTimeValue) {
        if (dateTimeValue == null) {
            return null;
        }
        return Date.newInstance(dateTimeValue.year(), dateTimeValue.month(), dateTimeValue.day());
    }

    private static Boolean checkNewLead(Date createdDate, Date today) {
        if (createdDate == null) {
            return false;
        }
        Integer daysSinceCreation = createdDate.daysBetween(today);
        return daysSinceCreation <= NEW_LEAD_DAYS;
    }

    private static Boolean checkUrgent(Date effectiveDate, Date today) {
        if (effectiveDate == null) {
            return false;
        }
        Integer daysUntilEffective = today.daysBetween(effectiveDate);
        return daysUntilEffective >= 0 && daysUntilEffective < URGENT_DAYS;
    }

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

    private static Boolean checkBundleLead(Id accountId, Map<Id, Boolean> accountHasMultiplePolicies) {
        if (accountId == null || accountHasMultiplePolicies == null) {
            return false;
        }
        return accountHasMultiplePolicies.get(accountId) == true;
    }

    private static Boolean checkHighIntent(String referralSource) {
        if (referralSource == null) {
            return false;
        }
        return HIGH_INTENT_SOURCES.contains(referralSource);
    }

    private static void applyTagRules(TagRulesParams params) {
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
    */
}
