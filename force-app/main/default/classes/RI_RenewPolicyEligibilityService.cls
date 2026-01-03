/**
 * @description Service class for determining policy eligibility for remarketing
 */
public class RI_RenewPolicyEligibilityService {
    private static final Integer PERSONAL_BENEFITS_THRESHOLD = 90;
    private static final Integer COMMERCIAL_TRUCKING_THRESHOLD = 120;

    private static final Set<String> PERSONAL_BENEFITS_DEPARTMENTS = new Set<String>{ 'Personal', 'Benefits' };

    private static final Set<String> COMMERCIAL_TRUCKING_DEPARTMENTS = new Set<String>{ 'Commercial', 'Trucking' };

    /**
     * @description Determines if a policy is eligible for renewal based on department and days until expiration
     * @param policy The policy to check
     * @return Boolean true if the policy is eligible for renewal, false otherwise
     */
    public Boolean isEligibleForRenewal(VRNA__Policy__c policy) {
        try {
            Integer daysUntilExpired = getDaysUntilExpired(policy);
            String department = policy.VRNA__Department__c;

            Boolean isPersonalBenefits = isPersonalBenefitsEligible(department, daysUntilExpired);
            Boolean isCommercialTrucking = isCommercialTruckingEligible(department, daysUntilExpired);
            Boolean isEligible = isPersonalBenefits || isCommercialTrucking;

            return isEligible;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyEligibilityService.isEligibleForRenewal() - Failed to check eligibility for policy ' +
                    policy.Id +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            return false;
        }
    }

    /**
     * @description Gets days until expired with null safety
     * @param policy The policy to check
     * @return Integer days until expired (0 if null)
     */
    private Integer getDaysUntilExpired(VRNA__Policy__c policy) {
        return policy.VRNA__Days_Until_Expired__c != null ? (Integer) policy.VRNA__Days_Until_Expired__c : 0;
    }

    /**
     * @description Checks if Personal/Benefits department policy is eligible
     * @param department The policy department
     * @param daysUntilExpired Days until policy expires
     * @return Boolean true if eligible
     */
    private Boolean isPersonalBenefitsEligible(String department, Integer daysUntilExpired) {
        return PERSONAL_BENEFITS_DEPARTMENTS.contains(department) && daysUntilExpired <= PERSONAL_BENEFITS_THRESHOLD;
    }

    /**
     * @description Checks if Commercial/Trucking department policy is eligible
     * @param department The policy department
     * @param daysUntilExpired Days until policy expires
     * @return Boolean true if eligible
     */
    private Boolean isCommercialTruckingEligible(String department, Integer daysUntilExpired) {
        return COMMERCIAL_TRUCKING_DEPARTMENTS.contains(department) &&
            daysUntilExpired <= COMMERCIAL_TRUCKING_THRESHOLD;
    }
}
