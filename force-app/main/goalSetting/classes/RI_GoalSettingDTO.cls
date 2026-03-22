/**
 * @description Central home for all Goal Setting data-transfer objects, shared constants,
 *              and the getDaysInMonth calendar utility used across the goalSetting module.
 *              Referenced by RI_GoalSettingController, RI_GoalActualsScheduler,
 *              RI_NbPremiumGoalService, and RI_RenewalRateGoalService.
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
public without sharing class RI_GoalSettingDTO {

    // ── Role constant ────────────────────────────────────────────────────────
    public static final String AGENCY_MANAGER = 'Agency Manager';

    // ── Close rate constants ─────────────────────────────────────────────────
    /** Written policy record type developer names used in NB bound premium and close rate calculations. */
    public static final List<String> WRITTEN_RECORD_TYPES = new List<String>{
        'Written_PL',
        'Written_P_and_C',
        'Written_Benefits'
    };

    /** Prospective record type developer names used in the close rate total opportunities query. */
    public static final List<String> PROSPECTIVE_RECORD_TYPES = new List<String>{
        'Prospective_PL',
        'Prospective_P_C',
        'Prospective_Basic_Benefits'
    };

    /** Pre-combined Written + Prospective list used in the close rate total opportunities query. */
    public static final List<String> ALL_OPPORTUNITY_RECORD_TYPES = new List<String>{
        'Written_PL',
        'Written_P_and_C',
        'Written_Benefits',
        'Prospective_PL',
        'Prospective_P_C',
        'Prospective_Basic_Benefits'
    };

    // ── Renewal rate constants ───────────────────────────────────────────────
    /** Written policy record type names used in renewal rate calculations. */
    public static final List<String> RENEWAL_RECORD_TYPE_NAMES = new List<String>{
        'Written PL',
        'Written CL',
        'Written Benefits'
    };

    /** Policy statuses that qualify a policy as part of the renewal base pool. */
    public static final List<String> RENEWAL_BASE_STATUSES = new List<String>{
        'New',
        'Renewal',
        'Non-Renewed',
        'Rewritten',
        'Expired'
    };

    /** Superseding policy statuses that indicate a policy was successfully renewed. */
    public static final List<String> RENEWED_SUPERSEDING_STATUSES = new List<String>{
        'Renewal',
        'New',
        'Pending Cancellation',
        'Rewritten',
        'Non-Renewed'
    };

    // ── Calendar helper ──────────────────────────────────────────────────────

    /**
     * @description Returns the number of days in the given month/year, accounting for leap years.
     *              Shared by RI_GoalSettingController.getDashboardData and RI_NbPremiumGoalService
     *              so the leap-year logic lives in exactly one place.
     * @param       year  The 4-digit calendar year (e.g. 2026).
     * @param       month The calendar month as an integer (1 = January … 12 = December).
     * @return      Integer — total days in the specified month.
     */
    public static Integer getDaysInMonth(Integer year, Integer month) {
        Integer[] dpm = new Integer[]{ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
        Boolean isLeap = (Math.mod(year, 4) == 0 && Math.mod(year, 100) != 0) || Math.mod(year, 400) == 0;
        if (isLeap) {
            dpm[1] = 29;
        }
        return dpm[month - 1];
    }

    // ── DTOs ─────────────────────────────────────────────────────────────────

    /**
     * @description Returned by getUserInfo — identifies whether the user is an Agency Manager.
     */
    public class UserInfoDTO {
        @AuraEnabled
        public Boolean isAdmin;
        @AuraEnabled
        public String agencyId;
        @AuraEnabled
        public String agencyName;
    }

    /**
     * @description Represents a single producer member row returned by getAgencyMembers.
     */
    public class AgencyMemberDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String userId;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String role;
    }

    /**
     * @description Input payload for saveGoals — one entry per producer per month.
     *              targetRenewalRate is the agency-wide renewal rate stored in the LWC
     *              and passed through the payload so the same value is stamped on every
     *              producer Goal__c record for the month without a separate server call.
     */
    public class GoalInputDTO {
        @AuraEnabled
        public String agencyMemberId;
        @AuraEnabled
        public String goalDate;
        @AuraEnabled
        public Decimal targetBoundPremium;
        @AuraEnabled
        public Decimal targetCloseRate;
        /** Agency-wide renewal rate set by the manager; stamped on every producer record. */
        @AuraEnabled
        public Decimal targetRenewalRate;
    }

    /**
     * @description A single producer row inside DashboardDTO, including actuals and on_track status.
     */
    public class ProducerRowDTO {
        @AuraEnabled
        public String memberId;
        @AuraEnabled
        public String memberName;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public Decimal targetBoundPremium;
        @AuraEnabled
        public Decimal actualBoundPremium;
        @AuraEnabled
        public Decimal targetRenewalRate;
        @AuraEnabled
        public Decimal actualRenewalRate;
        @AuraEnabled
        public Decimal targetCloseRate;
        @AuraEnabled
        public Decimal actualCloseRate;
    }

    /**
     * @description Full dashboard payload returned by getDashboardData.
     */
    public class DashboardDTO {
        @AuraEnabled
        public Decimal totalBoundPremium;
        @AuraEnabled
        public Decimal totalTargetBoundPremium;
        @AuraEnabled
        public Decimal overallRenewalRate;
        @AuraEnabled
        public Decimal overallTargetRenewalRate;
        @AuraEnabled
        public Decimal overallCloseRate;
        @AuraEnabled
        public Decimal overallTargetCloseRate;
        @AuraEnabled
        public Integer producersOnTrack;
        @AuraEnabled
        public Integer producersBehind;
        @AuraEnabled
        public List<ProducerRowDTO> rows;
        @AuraEnabled
        public Integer daysInMonth;
        @AuraEnabled
        public Integer currentDayOfMonth;
    }
}
