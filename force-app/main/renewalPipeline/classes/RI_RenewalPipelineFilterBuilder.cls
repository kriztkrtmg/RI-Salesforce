/**
 * @description       : Utility class for building filter conditions for Renewal Pipeline queries
 * @author            : Kishan
 * @group             : Renewal Pipeline
 * @last modified on  : 07-21-2025
 * @last modified by  : Sumee
 **/
public class RI_RenewalPipelineFilterBuilder {
    /**
     * @description Builds all filter conditions from the DTO parameters (backward compatibility)
     * @param params RI_RenewalPipelineExtractorDto Parameters containing all filter values
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(RI_RenewalPipelineExtractorDto params) {
        return buildFilterConditions(params, false);
    }

    /**
     * @description Builds all filter conditions from the DTO parameters
     * @param params RI_RenewalPipelineExtractorDto Parameters containing all filter values
     * @param skipExpirationDate Boolean to skip expiration date conditions (for reset queries)
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(
        RI_RenewalPipelineExtractorDto params,
        Boolean skipExpirationDate
    ) {
        List<String> conditions = new List<String>();

        // Add billing company filter
        addBillingCompanyCondition(params.billingCompanyFilter, conditions);

        // Add primary producer filter
        addPrimaryProducerCondition(params.primaryProducerFilter, conditions);

        // Add account manager filter
        addAccountManagerCondition(params.accountManagerFilter, conditions);

        // Add house filter
        addHouseCondition(params.houseFilter, conditions);

        // Add expiration date filters (skip if reset)
        if (!skipExpirationDate) {
            addExpirationDateConditions(params.expirationDateFromFilter, params.expirationDateToFilter, conditions);
        }

        // Add follow up date filters
        addFollowUpDateConditions(params.followUpDateFromFilter, params.followUpDateToFilter, conditions);

        // Add LOB filter
        addLobCondition(params.lobFilter, conditions);

        // Add branch filter
        addBranchCondition(params.branchFilter, conditions);

        // Add department filter
        addDepartmentCondition(params.departmentFilter, conditions);

        // Add CSR filter
        addCSRCondition(params.csrFilter, conditions);

        // Add support type filter
        addSupportTypeCondition(params.supportTypeFilter, conditions);

        return conditions;
    }

    /**
     * @description Adds billing company filter condition
     * @param billingCompanies List of selected billing companies
     * @param conditions List to add the condition to
     */
    /**
     * @description Adds billing company filter condition
     * Filters by the Expiring Policy's Billing Company (current policy record)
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
     * Filters by the Expiring Policy's Primary Producer (current policy record)
     * @param primaryProducers List of selected primary producers
     * @param conditions List to add the condition to
     */
    private static void addPrimaryProducerCondition(
        List<RI_RenewalPipelineExtractorDto.PrimaryProducerFilter> primaryProducers,
        List<String> conditions
    ) {
        if (primaryProducers != null && !primaryProducers.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_RenewalPipelineExtractorDto.PrimaryProducerFilter producer : primaryProducers) {
                quotedIds.add('\'' + producer.id + '\'');
            }
            conditions.add('VRNA__Primary_Producer__c IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds account manager filter condition
     * Filters by the Expiring Policy's Account Manager (current policy record)
     * @param accountManagers List of selected account managers
     * @param conditions List to add the condition to
     */
    private static void addAccountManagerCondition(
        List<RI_RenewalPipelineExtractorDto.AccountManagerFilter> accountManagers,
        List<String> conditions
    ) {
        if (accountManagers != null && !accountManagers.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_RenewalPipelineExtractorDto.AccountManagerFilter manager : accountManagers) {
                quotedIds.add('\'' + manager.id + '\'');
            }
            conditions.add('VRNA__Account_Manager__c IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds house filter condition
     * Filters by the Expiring Policy's House field (current policy record)
     * @param isHouse Boolean indicating if house filter is active (true = Yes, false = No, null = All)
     * @param conditions List to add the condition to
     */
    private static void addHouseCondition(Boolean isHouse, List<String> conditions) {
        if (isHouse != null) {
            if (isHouse) {
                conditions.add('VRNA__House__c = true');
            } else {
                conditions.add('VRNA__House__c = false');
            }
        }
        // If isHouse is null, no condition is added (shows all)
    }

    /**
     * @description Adds expiration date filter conditions
     * Filters by the Expiring Policy's Expiration Date (current policy record)
     * @param fromDate Start date in YYYY-MM-DD format
     * @param toDate End date in YYYY-MM-DD format
     * @param conditions List to add the condition to
     */
    private static void addExpirationDateConditions(String fromDate, String toDate, List<String> conditions) {
        if (String.isNotBlank(fromDate)) {
            try {
                Date parsedFromDate = Date.valueOf(fromDate);
                conditions.add('VRNA__Expiration_Date__c >= ' + String.valueOf(parsedFromDate));
            } catch (Exception e) {
                System.debug('Invalid fromDate format: ' + fromDate);
            }
        }
        if (String.isNotBlank(toDate)) {
            try {
                Date parsedToDate = Date.valueOf(toDate);
                conditions.add('VRNA__Expiration_Date__c <= ' + String.valueOf(parsedToDate));
            } catch (Exception e) {
                System.debug('Invalid toDate format: ' + toDate);
            }
        }
    }

    /**
     * @description Adds follow up date filter conditions
     * Filters by Superseding Policy (VRNA__Superseded_By__r) Follow-Up Date
     * @param fromDate Start date in YYYY-MM-DD format
     * @param toDate End date in YYYY-MM-DD format
     * @param conditions List to add the condition to
     */
    private static void addFollowUpDateConditions(String fromDate, String toDate, List<String> conditions) {
        if (String.isNotBlank(fromDate) || String.isNotBlank(toDate)) {
            // Ensure Superseding Policy exists
            conditions.add('VRNA__Superseded_By__c != null');
        }
        if (String.isNotBlank(fromDate)) {
            try {
                Date parsedFromDate = Date.valueOf(fromDate);
                conditions.add('VRNA__Superseded_By__r.Policy_Follow_Up_Date__c >= ' + String.valueOf(parsedFromDate));
            } catch (Exception e) {
                System.debug('Invalid followUpDateFrom format: ' + fromDate);
            }
        }
        if (String.isNotBlank(toDate)) {
            try {
                Date parsedToDate = Date.valueOf(toDate);
                conditions.add('VRNA__Superseded_By__r.Policy_Follow_Up_Date__c <= ' + String.valueOf(parsedToDate));
            } catch (Exception e) {
                System.debug('Invalid followUpDateTo format: ' + toDate);
            }
        }
    }

    /**
     * @description Adds LOB filter condition
     * Filters by the Expiring Policy's Policy Type (current policy record)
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
     * @description Adds branch filter condition
     * Filters by the Expiring Policy's Branch (current policy record)
     * @param branches List of selected branches
     * @param conditions List to add the condition to
     */
    private static void addBranchCondition(
        List<RI_RenewalPipelineExtractorDto.BranchFilter> branches,
        List<String> conditions
    ) {
        if (branches != null && !branches.isEmpty()) {
            List<String> quotedBranches = new List<String>();
            for (RI_RenewalPipelineExtractorDto.BranchFilter branch : branches) {
                String escapedBranch = branch.value.replace('\'', '\\\'');
                quotedBranches.add('\'' + escapedBranch + '\'');
            }
            conditions.add('VRNA__Branch__c IN (' + String.join(quotedBranches, ',') + ')');
        }
    }

    /**
     * @description Adds department filter condition
     * Filters by the Expiring Policy's Department (current policy record)
     * @param departments List of selected departments
     * @param conditions List to add the condition to
     */
    private static void addDepartmentCondition(
        List<RI_RenewalPipelineExtractorDto.DepartmentFilter> departments,
        List<String> conditions
    ) {
        if (departments != null && !departments.isEmpty()) {
            List<String> quotedDepartments = new List<String>();
            for (RI_RenewalPipelineExtractorDto.DepartmentFilter department : departments) {
                String escapedDepartment = department.value.replace('\'', '\\\'');
                quotedDepartments.add('\'' + escapedDepartment + '\'');
            }
            conditions.add('VRNA__Department__c IN (' + String.join(quotedDepartments, ',') + ')');
        }
    }

    /**
     * @description Adds CSR filter condition
     * Filters by the Expiring Policy's Customer Service Representative (current policy record)
     * @param csrs List of selected CSRs
     * @param conditions List to add the condition to
     */
    private static void addCSRCondition(List<RI_RenewalPipelineExtractorDto.CSRFilter> csrs, List<String> conditions) {
        if (csrs != null && !csrs.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_RenewalPipelineExtractorDto.CSRFilter csr : csrs) {
                quotedIds.add('\'' + csr.id + '\'');
            }
            conditions.add('Customer_Service_Representative__c IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds support type filter condition
     * @param supportTypes List of selected support type values ('Quote Assist', 'Referral Handoff')
     * @param conditions List to add the condition to
     */
    private static void addSupportTypeCondition(List<String> supportTypes, List<String> conditions) {
        if (supportTypes != null && !supportTypes.isEmpty()) {
            List<String> quoted = new List<String>();
            for (String val : supportTypes) {
                quoted.add('\'' + String.escapeSingleQuotes(val) + '\'');
            }
            conditions.add('Support_Type__c IN (' + String.join(quoted, ', ') + ')');
        }
    }
}
