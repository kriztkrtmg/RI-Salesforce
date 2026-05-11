/**
 * @description       : Utility class for adding filter conditions to renewal pipeline SOQL queries
 * @author            : Kishan
 * @group             : Renewal Pipeline
 * @last modified on  : 07-21-2025
 * @last modified by  : Sumee
 **/
public class RI_RenewalPipelineQueryFilters {
    /**
     * @description AND conditions on the superseding policy so "Renewed" counts match Goal Setting /
     *              renewal-rate logic (non-CCV shell; no test users on creator / producer / AM / CSR).
     */
    public static List<String> getRenewedSupersedingShellQualityConditions() {
        return new List<String>{
            'VRNA__Superseded_By__r.CCV_Policy__c = false',
            'VRNA__Superseded_By__r.CreatedBy.Is_Test_User__c = false',
            'VRNA__Superseded_By__r.VRNA__Primary_Producer__r.Is_Test_User__c = false',
            'VRNA__Superseded_By__r.VRNA__Account_Manager__r.Is_Test_User__c = false',
            'VRNA__Superseded_By__r.Customer_Service_Representative__r.Is_Test_User__c = false'
        };
    }

    // Constants for risk flag filters
    private static final String CARRIER_NON_RENEWAL = 'Carrier Non Renewal';
    private static final String DEPOPULATION = 'Carrier De-Population';
    private static final String PRICE_INCREASE = 'Price Increase';
    private static final String RECENT_CLAIMS = 'Recent_Claims_Filed';

    // Constants for billing type filters
    private static final String BILLING_TYPE_DIRECT = 'Direct';
    private static final String BILLING_TYPE_AGENCY_BILL = 'Agency';
    private static final String BILLING_TYPE_BROKER = 'Broker';

    // Field name constants
    private static final String FIELD_RECORD_TYPE = 'RecordType.DeveloperName';
    private static final String FIELD_STATUS = 'VRNA__Status__c';
    private static final String FIELD_RENEWAL_STAGE = 'Renewal_Stage__c';
    // Risk Flag fields - on Expiring Policy (current policy record)
    private static final String FIELD_CARRIER_RISK = 'Carrier_Related_Risk__c';
    private static final String FIELD_PAYMENT_RISK = 'Payment_Related_Risk__c';
    private static final String FIELD_CLAIMS_RISK = 'Claims_Related_Risk__c';
    private static final String FIELD_ENGAGEMENT_RISK = 'Engagement_Related_Risk__c';

    /**
     * @description Adds stage filter conditions to the SOQL query conditions list
     * Filters by Superseding Policy (VRNA__Superseded_By__r) Status and RecordType
     * Handles "No Renewal Shell" as policies where VRNA__Superseded_By__c = null
     * @param stageFilters List of selected stage filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addStageFilters(List<String> stageFilters, List<String> conditions) {
        if (isEmpty(stageFilters)) {
            return;
        }

        Boolean hasNoRenewalShell = stageFilters.contains('No Renewal Shell');
        Boolean hasCCVRenewalShell = stageFilters.contains('CCV Renewal Shell');
        List<String> otherStages = new List<String>();
        for (String stage : stageFilters) {
            if (stage != 'No Renewal Shell' && stage != 'CCV Renewal Shell') {
                otherStages.add(stage);
            }
        }

        List<String> orConditions = new List<String>();

        // Handle "No Renewal Shell" - policies without Superseding Policy
        if (hasNoRenewalShell) {
            orConditions.add('VRNA__Superseded_By__c = null');
        }

        // Handle "CCV Renewal Shell" - policies with a CCV Superseding Policy
        if (hasCCVRenewalShell) {
            orConditions.add('(VRNA__Superseded_By__c != null AND VRNA__Superseded_By__r.CCV_Policy__c = true)');
        }

        // Handle other stages - filter on Superseding Policy
        if (!otherStages.isEmpty()) {
            String supersedingCondition = 'VRNA__Superseded_By__c != null';
            Set<String> statusFilters = buildStatusFilters(otherStages);
            List<String> recordTypesList = getRecordTypesForStages(otherStages);

            List<String> supersedingConditions = new List<String>{ supersedingCondition };

            // CCV shells belong in the "CCV Renewal Shell" stage, not in any status-based stage
            supersedingConditions.add('VRNA__Superseded_By__r.CCV_Policy__c = false');

            // Filter on Superseding Policy status, but current policy record type
            if (!recordTypesList.isEmpty()) {
                supersedingConditions.add(
                    'RecordType.DeveloperName IN (\'' + String.join(recordTypesList, '\',\'') + '\')'
                );
            }
            if (!statusFilters.isEmpty()) {
                List<String> quotedStatuses = new List<String>();
                for (String status : statusFilters) {
                    quotedStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
                }
                supersedingConditions.add(
                    'VRNA__Superseded_By__r.VRNA__Status__c IN (' + String.join(quotedStatuses, ',') + ')'
                );
            }

            if (supersedingConditions.size() > 1) {
                orConditions.add('(' + String.join(supersedingConditions, ' AND ') + ')');
            } else {
                orConditions.add(supersedingCondition);
            }
        }

        // Combine conditions with OR if both No Renewal Shell and other stages are selected
        if (orConditions.size() == 1) {
            conditions.add(orConditions[0]);
        } else if (orConditions.size() > 1) {
            conditions.add('(' + String.join(orConditions, ' OR ') + ')');
        }
    }

    /**
     * @description Builds status filters from stage filters using the mapping
     * @param stageFilters List of selected stage filter values
     * @return Set<String> Unique status values
     */
    private static Set<String> buildStatusFilters(List<String> stageFilters) {
        Set<String> statusFilters = new Set<String>();

        for (String stage : stageFilters) {
            if (RI_RenewalPipelineConstants.STAGE_TO_STATUS_MAP.containsKey(stage)) {
                statusFilters.addAll(RI_RenewalPipelineConstants.STAGE_TO_STATUS_MAP.get(stage));
            } else {
                statusFilters.add(stage);
            }
        }

        return statusFilters;
    }

    /**
     * @description Returns a list of record type developer names for the given stage filters
     * @param stageFilters List of selected stage filter values
     * @return List<String> List of record type developer names
     */
    private static List<String> getRecordTypesForStages(List<String> stageFilters) {
        Set<String> recordTypes = new Set<String>();

        for (String stage : stageFilters) {
            if (RI_RenewalPipelineConstants.STAGE_TO_RECORDTYPES_MAP.containsKey(stage)) {
                recordTypes.addAll(RI_RenewalPipelineConstants.STAGE_TO_RECORDTYPES_MAP.get(stage));
            }
        }

        return new List<String>(recordTypes);
    }

    /**
     * @description Adds tag filter conditions to the SOQL query conditions list
     * @param tagFilters List of selected tag filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addTagFilters(List<String> tagFilters, List<String> conditions) {
        if (isEmpty(tagFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, FIELD_RENEWAL_STAGE, tagFilters);
    }

    /**
     * @description Adds risk flag filter conditions to the SOQL query conditions list
     * @param riskFlagFilters List of selected risk flag filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addRiskFlagFilters(List<String> riskFlagFilters, List<String> conditions) {
        if (isEmpty(riskFlagFilters)) {
            return;
        }

        Set<String> riskFilterSet = new Set<String>(riskFlagFilters);
        List<String> orConditions = new List<String>();

        // Carrier Non Renewal — picklist value retired; filter on the dedicated Boolean field.
        if (riskFilterSet.contains(CARRIER_NON_RENEWAL)) {
            orConditions.add('Carrier_Non_Renewal__c = TRUE');
        }

        // Depopulation
        if (riskFilterSet.contains(DEPOPULATION)) {
            orConditions.add(FIELD_CARRIER_RISK + ' INCLUDES (\'Carrier_De_Population\')');
        }

        // Price Increase — categorical Premium_Increase_* flags retired with the
        // Payment Related Risk picklist cleanup. The replacement (Renewal_Price_Increase_Pct__c
        // formula compared against Branch_Settings__mdt.Price_Increase_Threshold__c)
        // ships under VRNA-11534. Until then this filter is intentionally a no-op:
        // selecting the chip adds no clause, so it does not narrow results.
        if (riskFilterSet.contains(PRICE_INCREASE)) {
            // re-enable original block below once replacement lands
            /*
            List<String> priceIncreaseValues = new List<String>{
                'Premium_Increase_0_to_14',
                'Premium_Increase_15_to_24',
                'Premium_Increase_Greater_Than_25',
                'Premium_Increase_Without_Endorsement'
            };
            orConditions.add(FIELD_PAYMENT_RISK + ' INCLUDES (\'' + String.join(priceIncreaseValues, '\',\'') + '\')');
            */
        }

        // Recent Claims
        if (riskFilterSet.contains(RECENT_CLAIMS)) {
            orConditions.add(FIELD_CLAIMS_RISK + ' INCLUDES (\'Recent_Claims_Filed\')');
        }

        if (!orConditions.isEmpty()) {
            conditions.add('(' + String.join(orConditions, ' OR ') + ')');
        }
    }

    /**
     * @description Adds billing type filter conditions to the SOQL query conditions list
     * Filters by the Expiring Policy's Billing Type (current policy record)
     * @param billingTypeFilters List of selected billing type filter values ('Direct', 'Agency', 'Broker')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addBillingTypeFilters(List<String> billingTypeFilters, List<String> conditions) {
        if (isEmpty(billingTypeFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, 'VRNA__Billing_Type__c', billingTypeFilters);
    }

    /**
     * @description Adds expiration date filter conditions to the SOQL query conditions list
     * Filters by the Expiring Policy's Expiration Date (current policy record)
     * @param expirationDateFilters List of selected expiration date filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addExpirationDateFilters(List<String> expirationDateFilters, List<String> conditions) {
        if (isEmpty(expirationDateFilters)) {
            return;
        }
        for (String filter : expirationDateFilters) {
            if (filter == 'Last 30 Days') {
                conditions.add('VRNA__Expiration_Date__c >= LAST_N_DAYS:30 AND VRNA__Expiration_Date__c <= TODAY');
            } else if (filter == 'Next 7 Days') {
                conditions.add('VRNA__Expiration_Date__c >= TOMORROW AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:7');
            } else if (filter == 'Next 15 Days') {
                conditions.add('VRNA__Expiration_Date__c >= TOMORROW AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:15');
            } else if (filter == 'Next 30 Days') {
                conditions.add('VRNA__Expiration_Date__c >= TOMORROW AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:30');
            }
        }
    }

    /**
     * @description Adds tier filter conditions to the SOQL query conditions list
     * @param tierFilters List of selected tier filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addTierFilters(List<String> tierFilters, List<String> conditions) {
        if (isEmpty(tierFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, 'VRNA__Account__r.Customer_Tier__c', tierFilters);
    }

    /**
     * @description Adds paymode filter conditions to the SOQL query conditions list
     * Filters by the Expiring Policy's Payment Mode (current policy record)
     * @param paymodeFilters List of selected paymode filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addPaymodeFilters(List<String> paymodeFilters, List<String> conditions) {
        if (isEmpty(paymodeFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, 'Pay_Mode__c', paymodeFilters);
    }

    /**
     * @description Adds due bucket filter conditions to the SOQL query conditions list
     * Filters by Superseding Policy (VRNA__Superseded_By__r) Follow-Up Date and Renewal Stage
     * Maps Due Today, Overdue, Future Due to Follow-Up Date conditions, and Renewed to Renewal Stage
     * @param dueBucketFilters List of selected due bucket filter values ('Due Today', 'Overdue', 'Future Due', 'Renewed')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addDueBucketFilters(List<String> dueBucketFilters, List<String> conditions) {
        if (isEmpty(dueBucketFilters)) {
            return;
        }

        List<String> dateConditions = new List<String>();

        // Map Due Today, Overdue, Future Due to Follow-Up Date conditions on Superseding Policy
        if (dueBucketFilters.contains('Due Today')) {
            dateConditions.add('VRNA__Superseded_By__r.Policy_Follow_Up_Date__c = TODAY');
        }
        if (dueBucketFilters.contains('Overdue')) {
            dateConditions.add('VRNA__Superseded_By__r.Policy_Follow_Up_Date__c < TODAY');
        }
        if (dueBucketFilters.contains('Future Due')) {
            dateConditions.add('VRNA__Superseded_By__r.Policy_Follow_Up_Date__c > TODAY');
        }

        // Map Renewed, Pending, and Lost to Status conditions on Superseding Policy
        // Use OR logic since a policy can only have one status
        List<String> statusConditions = new List<String>();

        if (dueBucketFilters.contains('Renewed')) {
            List<String> renewedStatusList = new List<String>{
                'Renewal',
                'New',
                'Pending Cancellation',
                'Rewritten',
                'Non-Renewed'
            };
            List<String> quotedRenewedStatuses = new List<String>();
            for (String status : renewedStatusList) {
                quotedRenewedStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            statusConditions.add(
                '(VRNA__Superseded_By__r.VRNA__Status__c IN (' +
                    String.join(quotedRenewedStatuses, ',') +
                    ') AND VRNA__Superseded_By__r.CCV_Policy__c = false)'
            );
        }

        if (dueBucketFilters.contains('Pending')) {
            List<String> pendingStatusList = new List<String>{
                'Renewal Prep',
                'Pending',
                'Proposal',
                'Quoting',
                'Submission to Carrier(s)',
                'Renewal Quote',
                'Policy Review',
                'No Renewal Shell'
            };
            List<String> quotedPendingStatuses = new List<String>();
            for (String status : pendingStatusList) {
                quotedPendingStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            // Include policies with these statuses OR policies without a superseded policy OR superseded policy with no status
            statusConditions.add(
                '(VRNA__Superseded_By__r.VRNA__Status__c IN (' +
                    String.join(quotedPendingStatuses, ',') +
                    ') OR VRNA__Superseded_By__c = null)'
            );
        }

        if (dueBucketFilters.contains('Lost')) {
            List<String> lostStatusList = new List<String>{
                'Not Written (Not Sold)',
                'Cancelled',
                'Flat Cancelled',
                'Expired'
            };
            List<String> quotedLostStatuses = new List<String>();
            for (String status : lostStatusList) {
                quotedLostStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            // Only count as Lost when superseding policy is lost status AND not CCV-checked
            statusConditions.add(
                '(VRNA__Superseded_By__r.VRNA__Status__c IN (' +
                    String.join(quotedLostStatuses, ',') +
                    ') AND VRNA__Superseded_By__r.CCV_Policy__c = false)'
            );
        }

        // Combine all Due Bucket conditions (date + status) with OR logic
        List<String> allDueBucketConditions = new List<String>();
        allDueBucketConditions.addAll(dateConditions);
        allDueBucketConditions.addAll(statusConditions);

        if (!allDueBucketConditions.isEmpty()) {
            if (allDueBucketConditions.size() == 1) {
                conditions.add(allDueBucketConditions[0]);
            } else {
                conditions.add('(' + String.join(allDueBucketConditions, ' OR ') + ')');
            }
        }
    }

    /**
     * @description Adds downloadable carrier filter conditions to the SOQL query conditions list
     * Filters by the Expiring Policy's TBD Download Enable field (current policy record)
     * Yes = TBD_Download_Enable__c = true, No = TBD_Download_Enable__c = false
     * @param downloadableCarrierFilters List of selected downloadable carrier filter values ('Yes', 'No', 'All')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addDownloadableCarrierFilters(List<String> downloadableCarrierFilters, List<String> conditions) {
        if (isEmpty(downloadableCarrierFilters) || downloadableCarrierFilters.contains('All')) {
            return;
        }

        // Check if 'Yes' is selected - TBD Download Enable is true on Expiring Policy (current policy)
        if (downloadableCarrierFilters.contains('Yes')) {
            conditions.add('VRNA__Issuing_Carrier__r.Download_Enabled__c = true');
        } else if (downloadableCarrierFilters.contains('No')) {
            // Filter for policies where TBD Download Enable is false
            conditions.add('VRNA__Issuing_Carrier__r.Download_Enabled__c = false');
        }
    }

    /**
     * @description Adds renewal payment confirmed filter conditions to the SOQL query conditions list
     * Filters by the Superseding Policy's Renewal_Payment_Confirmed__c (renewal policy)
     * Yes = payment confirmed (true), No = not confirmed or no superseding policy (false/null)
     * @param renewalPaymentFilters List of selected renewal payment filter values ('Yes', 'No', 'All')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addRenewalPaymentFilters(List<String> renewalPaymentFilters, List<String> conditions) {
        if (isEmpty(renewalPaymentFilters) || renewalPaymentFilters.contains('All')) {
            return;
        }

        if (renewalPaymentFilters.contains('Yes')) {
            conditions.add('VRNA__Superseded_By__r.Renewal_Payment_Confirmed__c = true');
        } else if (renewalPaymentFilters.contains('No')) {
            conditions.add(
                '(VRNA__Superseded_By__c = null OR VRNA__Superseded_By__r.Renewal_Payment_Confirmed__c = false)'
            );
        }
    }

    /**
     * @description Adds support type filter conditions to the SOQL query conditions list
     * @param supportTypeFilters List of selected support type values ('Quote Assist', 'Referral Handoff')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addSupportTypeFilters(List<String> supportTypeFilters, List<String> conditions) {
        if (isEmpty(supportTypeFilters)) {
            return;
        }

        List<String> escaped = new List<String>();
        for (String val : supportTypeFilters) {
            escaped.add('\'' + String.escapeSingleQuotes(val) + '\'');
        }
        conditions.add('Support_Type__c IN (' + String.join(escaped, ', ') + ')');
    }

    /**
     * @description Helper method to check if a list is null or empty
     * @param values List to check
     * @return Boolean true if list is null or empty
     */
    private static Boolean isEmpty(List<String> values) {
        return values == null || values.isEmpty();
    }

    /**
     * @description Helper method to add IN condition if values list is not empty
     * @param conditions List of conditions to add to
     * @param fieldName Field name for the condition
     * @param values Values for the IN clause
     */
    private static void addConditionIfNotEmpty(List<String> conditions, String fieldName, List<String> values) {
        if (!isEmpty(values)) {
            conditions.add(fieldName + ' IN (\'' + String.join(values, '\',\'') + '\')');
        }
    }
}
