/**
 * @description       : Utility class for adding filter conditions to renewal pipeline SOQL queries
 * @author            : Kishan
 * @group             : Renewal Pipeline
 * @last modified on  : 07-21-2025
 * @last modified by  : Sumee
 **/
public class RI_RenewalPipelineQueryFilters {
    // Constants for risk flag filters
    private static final String CARRIER_NON_RENEWAL = 'Carrier Non Renewal';
    private static final String PRICE_INCREASE = 'Price Increase';

    // Constants for billing type filters
    private static final String BILLING_TYPE_DIRECT = 'Direct';
    private static final String BILLING_TYPE_AGENCY_BILL = 'Agency';
    private static final String BILLING_TYPE_BROKER = 'Broker';

    // Field name constants
    private static final String FIELD_RECORD_TYPE = 'RecordType.DeveloperName';
    private static final String FIELD_STATUS = 'VRNA__Status__c';
    private static final String FIELD_RENEWAL_STAGE = 'Renewal_Stage__c';
    private static final String FIELD_CARRIER_RISK = 'VRNA__Prior_Expired_Policy__r.Carrier_Related_Risk__c';
    private static final String FIELD_PAYMENT_RISK = 'VRNA__Prior_Expired_Policy__r.Payment_Related_Risk__c';

    /**
     * @description Adds stage filter conditions to the SOQL query conditions list
     * @param stageFilters List of selected stage filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addStageFilters(List<String> stageFilters, List<String> conditions) {
        if (isEmpty(stageFilters)) {
            return;
        }

        Set<String> statusFilters = buildStatusFilters(stageFilters);
        List<String> recordTypesList = getRecordTypesForStages(stageFilters);

        addConditionIfNotEmpty(conditions, FIELD_RECORD_TYPE, recordTypesList);
        addConditionIfNotEmpty(conditions, FIELD_STATUS, new List<String>(statusFilters));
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

        if (riskFilterSet.contains(CARRIER_NON_RENEWAL)) {
            orConditions.add(FIELD_CARRIER_RISK + ' INCLUDES (\'Carrier_Non_Renewal\')');
        }

        if (riskFilterSet.contains(PRICE_INCREASE)) {
            List<String> priceIncreaseValues = new List<String>{
                'Premium_Increase_0_to_14',
                'Premium_Increase_15_to_24',
                'Premium_Increase_Greater_Than_25',
                'Premium_Increase_Without_Endorsement'
            };
            orConditions.add(FIELD_PAYMENT_RISK + ' INCLUDES (\'' + String.join(priceIncreaseValues, '\',\'') + '\')');
        }

        if (!orConditions.isEmpty()) {
            conditions.add('(' + String.join(orConditions, ' OR ') + ')');
        }
    }

    /**
     * @description Adds billing type filter conditions to the SOQL query conditions list
     * Filters by the Expiring Policy's Billing Type (Prior_Expired_Policy)
     * @param billingTypeFilters List of selected billing type filter values ('Direct', 'Agency', 'Broker')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addBillingTypeFilters(List<String> billingTypeFilters, List<String> conditions) {
        if (isEmpty(billingTypeFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, 'VRNA__Prior_Expired_Policy__r.VRNA__Billing_Type__c', billingTypeFilters);
    }

    /**
     * @description Adds expiration date filter conditions to the SOQL query conditions list
     * @param expirationDateFilters List of selected expiration date filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addExpirationDateFilters(List<String> expirationDateFilters, List<String> conditions) {
        if (isEmpty(expirationDateFilters)) {
            return;
        }
        for (String filter : expirationDateFilters) {
            if (filter == 'Last 30 Days') {
                conditions.add(
                    'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c >= LAST_N_DAYS:30 AND VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= TODAY'
                );
            } else if (filter == 'Next 7 Days') {
                conditions.add(
                    'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c >= TOMORROW AND VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= NEXT_N_DAYS:7'
                );
            } else if (filter == 'Next 15 Days') {
                conditions.add(
                    'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c >= TOMORROW AND VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= NEXT_N_DAYS:15'
                );
            } else if (filter == 'Next 30 Days') {
                conditions.add(
                    'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c >= TOMORROW AND VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= NEXT_N_DAYS:30'
                );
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
     * Filters by the Expiring Policy's Payment Mode (Prior_Expired_Policy)
     * @param paymodeFilters List of selected paymode filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addPaymodeFilters(List<String> paymodeFilters, List<String> conditions) {
        if (isEmpty(paymodeFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, 'VRNA__Prior_Expired_Policy__r.Pay_Mode__c', paymodeFilters);
    }

    /**
     * @description Adds due bucket filter conditions to the SOQL query conditions list
     * Maps Due Today, Overdue, Future Due to Follow-Up Date conditions, and Renewed to Renewal Stage
     * @param dueBucketFilters List of selected due bucket filter values ('Due Today', 'Overdue', 'Future Due', 'Renewed')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addDueBucketFilters(List<String> dueBucketFilters, List<String> conditions) {
        if (isEmpty(dueBucketFilters)) {
            return;
        }

        List<String> dateConditions = new List<String>();

        // Map Due Today, Overdue, Future Due to Follow-Up Date conditions
        if (dueBucketFilters.contains('Due Today')) {
            dateConditions.add('Policy_Follow_Up_Date__c = TODAY');
        }
        if (dueBucketFilters.contains('Overdue')) {
            dateConditions.add('Policy_Follow_Up_Date__c < TODAY');
        }
        if (dueBucketFilters.contains('Future Due')) {
            dateConditions.add('Policy_Follow_Up_Date__c > TODAY');
        }

        // Add date conditions with OR logic if multiple are selected
        if (!dateConditions.isEmpty()) {
            if (dateConditions.size() == 1) {
                conditions.add(dateConditions[0]);
            } else {
                conditions.add('(' + String.join(dateConditions, ' OR ') + ')');
            }
        }

        // Map Renewed to Renewal Stage = 'Renewed' (or Status = 'Renewal')
        if (dueBucketFilters.contains('Renewed')) {
            // Check if Renewal_Stage__c field exists, otherwise use Status
            conditions.add('VRNA__Status__c = \'Renewal\'');
        }
    }

    /**
     * @description Adds downloadable carrier filter conditions to the SOQL query conditions list
     * Filters by policies where the Prior Expired Policy's Issuing Carrier has Download_Enabled__c = true/false
     * @param downloadableCarrierFilters List of selected downloadable carrier filter values ('Yes', 'No')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addDownloadableCarrierFilters(List<String> downloadableCarrierFilters, List<String> conditions) {
        if (isEmpty(downloadableCarrierFilters)) {
            return;
        }

        // Check if 'Yes' is selected - carrier has Download_Enabled__c = true
        if (downloadableCarrierFilters.contains('Yes')) {
            conditions.add('VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Download_Enabled__c = true');
        } else if (downloadableCarrierFilters.contains('No')) {
            // Filter for carriers where Download_Enabled__c = false or null
            conditions.add(
                '(VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Download_Enabled__c = false OR VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Download_Enabled__c = null)'
            );
        }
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
