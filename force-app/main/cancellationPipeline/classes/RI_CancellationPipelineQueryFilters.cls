/**
 * @description       : Utility class for adding filter conditions to cancellation pipeline SOQL queries
 * @author            : Renegade AI
 * @group             : Cancellation Pipeline
 * @last modified on  : 12-19-2024
 * @last modified by  : Renegade AI
 **/
@SuppressWarnings('PMD.CyclomaticComplexity')
public class RI_CancellationPipelineQueryFilters {
    // Field name constants
    private static final String FIELD_RECORD_TYPE = 'RecordType.DeveloperName';
    private static final String FIELD_STATUS = 'VRNA__Status__c';
    private static final String FIELD_TAG = 'Cancellation_Tag__c';
    private static final String FIELD_LATEST_CANCELLATION_REASON = 'Latest_Cancellation_Reason__c';
    private static final String FIELD_CLIENT_TIER = 'VRNA__Account__r.Customer_Tier__c';
    private static final String FIELD_BILLING_TYPE = 'VRNA__Billing_Type__c';
    private static final String FIELD_CANCELLATION_DATE = 'VRNA__Cancellation_Date__c';
    private static final String FIELD_AGENCY_BUSINESS_TYPE = 'VRNA__Agency_Business_Type__c';
    private static final String FIELD_DAYS_BETWEEN = 'Days_Between_Effective_and_Cancellation__c';
    private static final String FIELD_PAYMODE = 'Pay_Mode__c';

    /**
     * @description Adds type filter conditions to the SOQL query conditions list
     * @param typeFilters List of selected type filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addTypeFilters(List<String> typeFilters, List<String> conditions) {
        if (isEmpty(typeFilters)) {
            return;
        }

        Set<String> reasonFilters = buildReasonFilters(typeFilters);
        addConditionIfNotEmpty(conditions, FIELD_LATEST_CANCELLATION_REASON, new List<String>(reasonFilters));
    }

    /**
     * @description Builds reason filters from type filters using the mapping
     * @param typeFilters List of selected type filter values
     * @return Set<String> Unique reason values
     */
    private static Set<String> buildReasonFilters(List<String> typeFilters) {
        Set<String> reasonFilters = new Set<String>();

        for (String typeFilter : typeFilters) {
            if (RI_CancellationPipelineConstants.TYPE_TO_REASON_MAP.containsKey(typeFilter)) {
                reasonFilters.addAll(RI_CancellationPipelineConstants.TYPE_TO_REASON_MAP.get(typeFilter));
            } else {
                reasonFilters.add(typeFilter);
            }
        }

        return reasonFilters;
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

        addConditionIfNotEmpty(conditions, FIELD_TAG, tagFilters);
    }

    /**
     * @description Adds status filter conditions to the SOQL query conditions list
     * @param statusFilters List of selected status filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addStatusFilters(List<String> statusFilters, List<String> conditions) {
        if (isEmpty(statusFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, FIELD_STATUS, statusFilters);
    }

    /**
     * @description Adds cancellation reason filter conditions to the SOQL query conditions list
     * @param cancellationReasonFilters List of selected cancellation reason filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addCancellationReasonFilters(List<String> cancellationReasonFilters, List<String> conditions) {
        if (isEmpty(cancellationReasonFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, FIELD_LATEST_CANCELLATION_REASON, cancellationReasonFilters);
    }

    /**
     * @description Adds client tier filter conditions to the SOQL query conditions list
     * @param tierFilters List of selected client tier filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addClientTierFilters(List<String> tierFilters, List<String> conditions) {
        if (isEmpty(tierFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, FIELD_CLIENT_TIER, tierFilters);
    }

    /**
     * @description Adds billing type filter conditions to the SOQL query conditions list
     * @param billingTypeFilters List of selected billing type filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addBillingTypeFilters(List<String> billingTypeFilters, List<String> conditions) {
        if (isEmpty(billingTypeFilters)) {
            return;
        }

        List<String> mappedBillingTypes = new List<String>();
        for (String billingType : billingTypeFilters) {
            if (RI_CancellationPipelineConstants.BILLING_TYPE_MAP.containsKey(billingType)) {
                mappedBillingTypes.add(RI_CancellationPipelineConstants.BILLING_TYPE_MAP.get(billingType));
            } else {
                mappedBillingTypes.add(billingType);
            }
        }

        addConditionIfNotEmpty(conditions, FIELD_BILLING_TYPE, mappedBillingTypes);
    }

    /**
     * @description Adds cancellation date filter conditions to the SOQL query conditions list
     * @param cancellationDateFilters List of selected cancellation date filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addCancellationDateFilters(List<String> cancellationDateFilters, List<String> conditions) {
        if (isEmpty(cancellationDateFilters)) {
            return;
        }

        for (String filter : cancellationDateFilters) {
            if (filter == 'Last 30 Days') {
                conditions.add(
                    FIELD_CANCELLATION_DATE + ' >= LAST_N_DAYS:30 AND ' + FIELD_CANCELLATION_DATE + ' <= TODAY'
                );
            } else if (filter == 'Last 7 Days') {
                conditions.add(
                    FIELD_CANCELLATION_DATE + ' >= LAST_N_DAYS:7 AND ' + FIELD_CANCELLATION_DATE + ' <= TODAY'
                );
            } else if (filter == 'Next 7 Days') {
                conditions.add(
                    FIELD_CANCELLATION_DATE + ' >= TOMORROW AND ' + FIELD_CANCELLATION_DATE + ' <= NEXT_N_DAYS:7'
                );
            } else if (filter == 'Next 30 Days') {
                conditions.add(
                    FIELD_CANCELLATION_DATE + ' >= TOMORROW AND ' + FIELD_CANCELLATION_DATE + ' <= NEXT_N_DAYS:30'
                );
            }
        }
    }

    /**
     * @description Adds term filter conditions to the SOQL query conditions list
     * @param termFilters List of selected term filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addTermFilters(List<String> termFilters, List<String> conditions) {
        if (isEmpty(termFilters)) {
            return;
        }

        List<String> termConditions = new List<String>();

        for (String filter : termFilters) {
            if (filter == 'New Business First 90' || filter == 'NB - First 90 days') {
                // Cancellation date - Effective date = 0 to 90 days AND ABT = New Business
                termConditions.add(
                    '(' +
                        FIELD_DAYS_BETWEEN +
                        ' >= 0 AND ' +
                        FIELD_DAYS_BETWEEN +
                        ' <= 90 AND ' +
                        FIELD_AGENCY_BUSINESS_TYPE +
                        ' = \'New Business\')'
                );
            } else if (filter == 'Renewal First 90' || filter == 'Renewal - First 90 days') {
                // Cancellation date - Effective date = 0 to 90 days AND ABT = Renewal
                termConditions.add(
                    '(' +
                        FIELD_DAYS_BETWEEN +
                        ' >= 0 AND ' +
                        FIELD_DAYS_BETWEEN +
                        ' <= 90 AND ' +
                        FIELD_AGENCY_BUSINESS_TYPE +
                        ' = \'Renewal\')'
                );
            }
        }

        // Combine multiple term filters with OR (user can select both)
        if (!termConditions.isEmpty()) {
            conditions.add('(' + String.join(termConditions, ' OR ') + ')');
        }
    }

    /**
     * @description Adds paymode filter conditions to the SOQL query conditions list
     * @param paymodeFilters List of selected paymode filter values
     * @param conditions List of SOQL conditions to append to
     */
    public static void addPaymodeFilters(List<String> paymodeFilters, List<String> conditions) {
        if (isEmpty(paymodeFilters)) {
            return;
        }

        addConditionIfNotEmpty(conditions, FIELD_PAYMODE, paymodeFilters);
    }

    /**
     * @description Adds house filter conditions to the SOQL query conditions list
     * @param houseFilters List of selected house filter values ('Yes' or 'No')
     * @param conditions List of SOQL conditions to append to
     */
    public static void addHouseFilters(List<String> houseFilters, List<String> conditions) {
        if (isEmpty(houseFilters)) {
            return;
        }

        // House filter expects Boolean, so convert 'Yes'/'No' to Boolean condition
        for (String houseValue : houseFilters) {
            if (houseValue == 'Yes') {
                conditions.add('VRNA__House__c = true');
                break; // Only one house filter should be applied
            } else if (houseValue == 'No') {
                conditions.add('VRNA__House__c = false');
                break; // Only one house filter should be applied
            }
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

        addConditionIfNotEmpty(conditions, 'Support_Type__c', supportTypeFilters);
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
            List<String> quotedValues = new List<String>();
            for (String value : values) {
                // Escape single quotes for SOQL
                String escapedValue = value.replace('\'', '\\\'');
                quotedValues.add('\'' + escapedValue + '\'');
            }
            conditions.add(fieldName + ' IN (' + String.join(quotedValues, ',') + ')');
        }
    }
}
