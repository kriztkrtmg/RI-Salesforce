/**
 * @description       : Utility class for building filter conditions for Cancellation Pipeline queries
 * @author            : Kishan
 * @group             : Cancellation Pipeline
 * @last modified on  : 02-18-2026
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.CognitiveComplexity')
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

        // Add branch filter
        addBranchCondition(params.branchFilter, conditions);

        // Add department filter
        addDepartmentCondition(params.departmentFilter, conditions);

        // Add CSR filter
        addCSRCondition(params.csrFilter, conditions);

        // Add cancellation date range filter
        addCancellationDateRangeCondition(params, conditions);

        // Add notice received date range filter
        addNoticeReceivedDateRangeCondition(params, conditions);

        // Add support type filter
        addSupportTypeCondition(params.supportTypeFilter, conditions);

        // Add due bucket filter (follow-up date buckets)
        addDueBucketCondition(params.dueBucketFilter, conditions);

        // Add follow-up date range filter
        addFollowUpDateConditions(params, conditions);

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

    /**
     * @description Adds branch filter condition
     * @param branches List of selected branches
     * @param conditions List to add the condition to
     */
    private static void addBranchCondition(
        List<RI_CancellationPipelineExtractorDto.BranchFilter> branches,
        List<String> conditions
    ) {
        if (branches != null && !branches.isEmpty()) {
            List<String> quotedBranches = new List<String>();
            for (RI_CancellationPipelineExtractorDto.BranchFilter branch : branches) {
                // Escape single quotes using backslash for SOQL
                String escapedBranch = branch.value.replace('\'', '\\\'');
                quotedBranches.add('\'' + escapedBranch + '\'');
            }
            conditions.add('VRNA__Branch__c IN (' + String.join(quotedBranches, ',') + ')');
        }
    }

    /**
     * @description Adds department filter condition
     * @param departments List of selected departments
     * @param conditions List to add the condition to
     */
    private static void addDepartmentCondition(
        List<RI_CancellationPipelineExtractorDto.DepartmentFilter> departments,
        List<String> conditions
    ) {
        if (departments != null && !departments.isEmpty()) {
            List<String> quotedDepartments = new List<String>();
            for (RI_CancellationPipelineExtractorDto.DepartmentFilter department : departments) {
                // Escape single quotes using backslash for SOQL
                String escapedDepartment = department.value.replace('\'', '\\\'');
                quotedDepartments.add('\'' + escapedDepartment + '\'');
            }
            conditions.add('VRNA__Department__c IN (' + String.join(quotedDepartments, ',') + ')');
        }
    }

    /**
     * @description Adds CSR filter condition
     * @param csrs List of selected CSRs
     * @param conditions List to add the condition to
     */
    private static void addCSRCondition(
        List<RI_CancellationPipelineExtractorDto.CSRFilter> csrs,
        List<String> conditions
    ) {
        if (csrs != null && !csrs.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_CancellationPipelineExtractorDto.CSRFilter csr : csrs) {
                quotedIds.add('\'' + csr.id + '\'');
            }
            conditions.add('Customer_Service_Representative__c IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds cancellation date range filter condition
     * @param params RI_CancellationPipelineExtractorDto containing date filter parameters
     * @param conditions List to add the condition to
     */
    private static void addCancellationDateRangeCondition(
        RI_CancellationPipelineExtractorDto params,
        List<String> conditions
    ) {
        if (
            String.isNotBlank(params.cancellationDateFromFilter) || String.isNotBlank(params.cancellationDateToFilter)
        ) {
            if (String.isNotBlank(params.cancellationDateFromFilter)) {
                try {
                    Date cancellationDateFrom = Date.valueOf(params.cancellationDateFromFilter);
                    // Format date for SOQL: YYYY-MM-DD
                    String formattedDate = formatDateForSOQL(cancellationDateFrom);
                    conditions.add('VRNA__Cancellation_Date__c >= ' + formattedDate);
                } catch (TypeException e) {
                    // Skip invalid date format - log error but don't break the query
                    Logger.error('Invalid cancellation date from filter: ' + params.cancellationDateFromFilter);
                    Logger.saveLog();
                }
            }
            if (String.isNotBlank(params.cancellationDateToFilter)) {
                try {
                    Date cancellationDateTo = Date.valueOf(params.cancellationDateToFilter);
                    // Format date for SOQL: YYYY-MM-DD
                    String formattedDate = formatDateForSOQL(cancellationDateTo);
                    conditions.add('VRNA__Cancellation_Date__c <= ' + formattedDate);
                } catch (TypeException e) {
                    // Skip invalid date format - log error but don't break the query
                    Logger.error('Invalid cancellation date to filter: ' + params.cancellationDateToFilter);
                    Logger.saveLog();
                }
            }
        }
    }

    /**
     * @description Adds notice received date range filter condition
     * @param params RI_CancellationPipelineExtractorDto containing date filter parameters
     * @param conditions List to add the condition to
     */
    private static void addNoticeReceivedDateRangeCondition(
        RI_CancellationPipelineExtractorDto params,
        List<String> conditions
    ) {
        if (
            String.isNotBlank(params.noticeReceivedDateFromFilter) ||
            String.isNotBlank(params.noticeReceivedDateToFilter)
        ) {
            if (String.isNotBlank(params.noticeReceivedDateFromFilter)) {
                try {
                    Date noticeFrom = Date.valueOf(params.noticeReceivedDateFromFilter);
                    String formattedDate = formatDateForSOQL(noticeFrom);
                    conditions.add('Cancellation_Notice_Received_Date__c >= ' + formattedDate);
                } catch (TypeException e) {
                    Logger.error('Invalid notice received date from filter: ' + params.noticeReceivedDateFromFilter);
                    Logger.saveLog();
                }
            }
            if (String.isNotBlank(params.noticeReceivedDateToFilter)) {
                try {
                    Date noticeTo = Date.valueOf(params.noticeReceivedDateToFilter);
                    String formattedDate = formatDateForSOQL(noticeTo);
                    conditions.add('Cancellation_Notice_Received_Date__c <= ' + formattedDate);
                } catch (TypeException e) {
                    Logger.error('Invalid notice received date to filter: ' + params.noticeReceivedDateToFilter);
                    Logger.saveLog();
                }
            }
        }
    }

    /**
     * @description Adds due bucket filter condition based on follow-up date buckets
     * @param dueBuckets List of selected bucket values ('today', 'overdue', 'future')
     * @param conditions List to add the condition to
     */
    private static void addDueBucketCondition(List<String> dueBuckets, List<String> conditions) {
        if (dueBuckets == null || dueBuckets.isEmpty()) {
            return;
        }
        List<String> orParts = new List<String>();
        for (String bucket : dueBuckets) {
            if (bucket == 'today') {
                orParts.add('Cancellation_Policy_Follow_Up_Date__c = TODAY');
            } else if (bucket == 'overdue') {
                orParts.add('Cancellation_Policy_Follow_Up_Date__c < TODAY');
            } else if (bucket == 'future') {
                orParts.add('Cancellation_Policy_Follow_Up_Date__c > TODAY');
            }
        }
        if (!orParts.isEmpty()) {
            conditions.add('(' + String.join(orParts, ' OR ') + ')');
        }
    }

    /**
     * @description Adds follow-up date range filter conditions against Cancellation_Policy_Follow_Up_Date__c
     * @param params RI_CancellationPipelineExtractorDto containing follow-up date filter parameters
     * @param conditions List to add the condition to
     */
    private static void addFollowUpDateConditions(RI_CancellationPipelineExtractorDto params, List<String> conditions) {
        if (String.isNotBlank(params.followUpDateFromFilter)) {
            try {
                Date dateFrom = Date.valueOf(params.followUpDateFromFilter);
                conditions.add('Cancellation_Policy_Follow_Up_Date__c >= ' + formatDateForSOQL(dateFrom));
            } catch (TypeException e) {
                Logger.error('Invalid follow-up date from filter: ' + params.followUpDateFromFilter);
                Logger.saveLog();
            }
        }
        if (String.isNotBlank(params.followUpDateToFilter)) {
            try {
                Date dateTo = Date.valueOf(params.followUpDateToFilter);
                conditions.add('Cancellation_Policy_Follow_Up_Date__c <= ' + formatDateForSOQL(dateTo));
            } catch (TypeException e) {
                Logger.error('Invalid follow-up date to filter: ' + params.followUpDateToFilter);
                Logger.saveLog();
            }
        }
    }

    /**
     * @description Formats a Date value into a string literal for use in dynamic SOQL queries
     * @param dt Date The date value to format
     * @return String The formatted date literal in YYYY-MM-DD format
     */
    private static String formatDateForSOQL(Date dt) {
        if (dt == null) {
            return '';
        }
        // String.valueOf() on Date formats as YYYY-MM-DD which is correct for SOQL
        return String.valueOf(dt);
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
