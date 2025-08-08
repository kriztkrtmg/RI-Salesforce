/**
 * @description       : Utility class for building filter conditions for Cancellation Pipeline queries
 * @author            : Kishan
 * @group             : Cancellation Pipeline
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/
public class RI_CancellationPipelineFilterBuilder {
    /**
     * @description Builds all filter conditions from the DTO parameters
     * @param params RI_CancellationPipelineExtractorDto Parameters containing all filter values
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(RI_CancellationPipelineExtractorDto params) {
        List<String> conditions = new List<String>();

        // Add billing company filter
        addBillingCompanyCondition(params.billingCompanyFilter, conditions);

        // Add primary producer filter
        addPrimaryProducerCondition(params.primaryProducerFilter, conditions);

        // Add account manager filter
        addAccountManagerCondition(params.accountManagerFilter, conditions);

        // Add house filter
        addHouseCondition(params.houseFilter, conditions);

        // Add LOB filter
        addLobCondition(params.lobFilter, conditions);

        return conditions;
    }

    /**
     * @description Adds billing company filter condition
     * @param billingCompanies List of selected billing companies
     * @param conditions List to add the condition to
     */
    private static void addBillingCompanyCondition(
        List<RI_CancellationPipelineExtractorDto.BillingCompanyFilter> billingCompanies,
        List<String> conditions
    ) {
        if (billingCompanies != null && !billingCompanies.isEmpty()) {
            List<String> companyIds = new List<String>();
            for (RI_CancellationPipelineExtractorDto.BillingCompanyFilter company : billingCompanies) {
                companyIds.add('\'' + company.id + '\'');
            }
            conditions.add('VRNA__Billing_Company__c IN (' + String.join(companyIds, ',') + ')');
        }
    }

    /**
     * @description Adds primary producer filter condition
     * @param primaryProducers List of selected primary producers
     * @param conditions List to add the condition to
     */
    private static void addPrimaryProducerCondition(
        List<RI_CancellationPipelineExtractorDto.PrimaryProducerFilter> primaryProducers,
        List<String> conditions
    ) {
        if (primaryProducers != null && !primaryProducers.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_CancellationPipelineExtractorDto.PrimaryProducerFilter producer : primaryProducers) {
                quotedIds.add('\'' + producer.id + '\'');
            }
            conditions.add('VRNA__Primary_Producer__c IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds account manager filter condition
     * @param accountManagers List of selected account managers
     * @param conditions List to add the condition to
     */
    private static void addAccountManagerCondition(
        List<RI_CancellationPipelineExtractorDto.AccountManagerFilter> accountManagers,
        List<String> conditions
    ) {
        if (accountManagers != null && !accountManagers.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_CancellationPipelineExtractorDto.AccountManagerFilter manager : accountManagers) {
                quotedIds.add('\'' + manager.id + '\'');
            }
            conditions.add('VRNA__Account_Manager__c IN (' + String.join(quotedIds, ',') + ')');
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
}
