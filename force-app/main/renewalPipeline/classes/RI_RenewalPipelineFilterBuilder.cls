/**
 * @description       : Utility class for building filter conditions for Renewal Pipeline queries
 * @author            : Kishan
 * @group             : Renewal Pipeline
 * @last modified on  : 06-17-2025
 * @last modified by  : Kishan
 **/
public class RI_RenewalPipelineFilterBuilder {
    /**
     * @description Builds all filter conditions from the DTO parameters
     * @param params RI_RenewalPipelineExtractorDto Parameters containing all filter values
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(RI_RenewalPipelineExtractorDto params) {
        List<String> conditions = new List<String>();

        // Add billing company filter
        addBillingCompanyCondition(params.billingCompanyFilter, conditions);

        // Add primary producer filter
        addPrimaryProducerCondition(params.primaryProducerFilter, conditions);

        // Add account manager filter
        addAccountManagerCondition(params.accountManagerFilter, conditions);

        // Add house filter
        addHouseCondition(params.houseFilter, conditions);

        // Add expiration date filters
        addExpirationDateConditions(params.expirationDateFromFilter, params.expirationDateToFilter, conditions);

        // Add LOB filter
        addLobCondition(params.lobFilter, conditions);

        // Add premium range filters
        addPremiumRangeConditions(params.initialPremiumMinimumFilter, params.initialPremiumMaximumFilter, conditions);

        return conditions;
    }

    /**
     * @description Adds billing company filter condition
     * @param billingCompanies List of selected billing companies
     * @param conditions List to add the condition to
     */
    private static void addBillingCompanyCondition(
        List<RI_RenewalPipelineExtractorDto.BillingCompanyFilter> billingCompanies,
        List<String> conditions
    ) {
        if (billingCompanies != null && !billingCompanies.isEmpty()) {
            List<String> companyIds = new List<String>();
            for (RI_RenewalPipelineExtractorDto.BillingCompanyFilter company : billingCompanies) {
                companyIds.add('\'' + company.id + '\'');
            }
            conditions.add('VRNA__Billing_Company__c IN (' + String.join(companyIds, ',') + ')');
        }
    }

    /**
     * @description Adds primary producer filter condition
     * @param primaryProducerId Selected primary producer ID
     * @param conditions List to add the condition to
     */
    private static void addPrimaryProducerCondition(String primaryProducerId, List<String> conditions) {
        if (String.isNotBlank(primaryProducerId)) {
            conditions.add('VRNA__Prior_Expired_Policy__r.VRNA__Primary_Producer__c = \'' + primaryProducerId + '\'');
        }
    }

    /**
     * @description Adds account manager filter condition
     * @param accountManagerId Selected account manager ID
     * @param conditions List to add the condition to
     */
    private static void addAccountManagerCondition(String accountManagerId, List<String> conditions) {
        if (String.isNotBlank(accountManagerId)) {
            conditions.add('VRNA__Prior_Expired_Policy__r.VRNA__Account_Manager__c = \'' + accountManagerId + '\'');
        }
    }

    /**
     * @description Adds house filter condition
     * @param isHouse Boolean indicating if house filter is active
     * @param conditions List to add the condition to
     */
    private static void addHouseCondition(Boolean isHouse, List<String> conditions) {
        if (isHouse != null && isHouse) {
            conditions.add('VRNA__House__c = true');
        }
    }

    /**
     * @description Adds expiration date filter conditions
     * @param fromDate Start date in YYYY-MM-DD format
     * @param toDate End date in YYYY-MM-DD format
     * @param conditions List to add the condition to
     */
    private static void addExpirationDateConditions(String fromDate, String toDate, List<String> conditions) {
        if (String.isNotBlank(fromDate)) {
            conditions.add('VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c >= ' + fromDate);
        }
        if (String.isNotBlank(toDate)) {
            conditions.add('VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c <= ' + toDate);
        }
    }

    /**
     * @description Adds LOB filter condition
     * @param lobs List of selected lines of business
     * @param conditions List to add the condition to
     */
    private static void addLobCondition(List<String> lobs, List<String> conditions) {
        if (lobs != null && !lobs.isEmpty()) {
            List<String> quotedLobs = new List<String>();
            for (String lob : lobs) {
                // Escape single quotes using backslash for SOQL
                String escapedLob = lob.replace('\'', '\\\'');
                quotedLobs.add('\'' + escapedLob + '\'');
            }
            conditions.add('VRNA__Policy_Type__c IN (' + String.join(quotedLobs, ',') + ')');
        }
    }

    /**
     * @description Adds premium range filter conditions
     * @param minPremium Minimum premium value
     * @param maxPremium Maximum premium value
     * @param conditions List to add the condition to
     */
    private static void addPremiumRangeConditions(String minPremium, String maxPremium, List<String> conditions) {
        if (String.isNotBlank(minPremium)) {
            conditions.add('VRNA__Initial_Premium_Amount__c >= ' + minPremium);
        }
        if (String.isNotBlank(maxPremium)) {
            conditions.add('VRNA__Initial_Premium_Amount__c <= ' + maxPremium);
        }
    }
}
