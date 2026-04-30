/**
 * @description       : Utility class for building filter conditions for Policy Pipeline queries
 * @author            : Renegade AI
 * @group             : Policy Pipeline
 * @last modified on  : 12-19-2024
 * @last modified by  : Renegade AI
 **/
public class RI_PolicyPipelineFilterBuilder {
    /** Picklist API value on VRNA__Policy__c.Policy_Identifier_Tag__c for cross-sell tagging in the pipeline UI. */
    private static final String POLICY_IDENTIFIER_TAG_CROSSSELL = 'CrossSell';
    /** Global value set API value on VRNA__Policy__c.Creation_Source__c when policy is created from cross-sell flows. */
    private static final String CREATION_SOURCE_CROSS_SELL = 'Cross-sell';

    /**
     * @description Builds all filter conditions from the DTO parameters
     * @param params RI_PolicyPipelineExtractorDto Parameters containing all filter values
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(RI_PolicyPipelineExtractorDto params) {
        List<String> conditions = new List<String>();

        //Add producer filter condition
        addLookupCondition(extractProducerIds(params.primaryProducerFilter), 'VRNA__Primary_Producer__c', conditions);

        //Add account manager filter condition
        addLookupCondition(extractManagerIds(params.accountManagerFilter), 'VRNA__Account_Manager__c', conditions);

        //Add house filter condition
        addHouseCondition(params.houseFilter, conditions);

        //Add policy identifier tag filter (CrossSell also matches Creation_Source__c = Cross-sell)
        addPolicyIdentifierTagCondition(params.policyIdentifierTagFilter, conditions);

        //Add branch filter condition
        addPicklistCondition(extractBranchValues(params.branchFilter), 'VRNA__Branch__c', conditions);

        //Add department filter condition
        addPicklistCondition(extractDepartmentValues(params.departmentFilter), 'VRNA__Department__c', conditions);

        //Add CSR filter condition
        addLookupCondition(extractCsrIds(params.csrFilter), 'Customer_Service_Representative__c', conditions);

        //Add sub-producer filter condition
        addLookupCondition(extractSubProducerIds(params.subProducerFilter), 'VRNA__Sub_Producer__c', conditions);

        //Add LOB filter condition
        addPicklistCondition(params.lobFilter, 'VRNA__Policy_Type__c', conditions);

        //Add agency business type filter condition
        addPicklistCondition(params.agencyBusinessTypeFilter, 'VRNA__Agency_Business_Type__c', conditions);

        //Add lead source filter condition
        addPicklistCondition(params.leadSourceFilter, 'VRNA__Account__r.VRNA__Referral_Source__c', conditions);

        //Add referral partner filter condition
        addLookupCondition(extractPartnerIds(params.referralPartnerFilter), 'VRNA__Account__r.Partner__c', conditions);

        //Add support type filter condition
        addPicklistCondition(params.supportTypeFilter, 'Support_Type__c', conditions);

        //Add due bucket filter condition
        addDueBucketCondition(params.dueBucketFilter, conditions);

        //Add follow-up date range filter condition
        addFollowUpDateConditions(params, conditions);

        //Add Spotlight Smart Filter predicate
        if (params != null && String.isNotBlank(params.spotlightFilterKey)) {
            String spotlightClause = RI_PolicyPipelineSpotlightPredicate.buildPredicate(params.spotlightFilterKey);
            if (String.isNotBlank(spotlightClause)) {
                conditions.add(spotlightClause);
            }
        }

        return conditions;
    }

    /**
     * @description Adds due bucket filter conditions against NB_Policy_Follow_Up_Date__c
     * @param dueBucketFilters List of selected due bucket values ('Due Today', 'Overdue', 'Future Due')
     * @param conditions List to add the condition to
     */
    private static void addDueBucketCondition(List<String> dueBucketFilters, List<String> conditions) {
        if (dueBucketFilters == null || dueBucketFilters.isEmpty()) {
            return;
        }
        List<String> dateConditions = new List<String>();
        if (dueBucketFilters.contains('Due Today')) {
            dateConditions.add('NB_Policy_Follow_Up_Date__c = TODAY');
        }
        if (dueBucketFilters.contains('Overdue')) {
            dateConditions.add('NB_Policy_Follow_Up_Date__c < TODAY');
        }
        if (dueBucketFilters.contains('Future Due')) {
            dateConditions.add('NB_Policy_Follow_Up_Date__c > TODAY');
        }
        if (!dateConditions.isEmpty()) {
            conditions.add('(' + String.join(dateConditions, ' OR ') + ')');
        }
    }

    /**
     * @description Adds an IN condition for lookup ID fields (no escaping needed for Salesforce IDs)
     * @param ids List of record ID strings
     * @param fieldName SOQL field path
     * @param conditions List to add the condition to
     */
    private static void addLookupCondition(List<String> ids, String fieldName, List<String> conditions) {
        if (ids == null || ids.isEmpty()) {
            return;
        }
        List<String> quoted = new List<String>();
        for (String val : ids) {
            quoted.add('\'' + val + '\'');
        }
        conditions.add(fieldName + ' IN (' + String.join(quoted, ', ') + ')');
    }

    /**
     * @description Adds an IN condition for picklist/string fields with proper escaping
     * @param values List of picklist values
     * @param fieldName SOQL field path
     * @param conditions List to add the condition to
     */
    private static void addPicklistCondition(List<String> values, String fieldName, List<String> conditions) {
        if (values == null || values.isEmpty()) {
            return;
        }
        List<String> quoted = new List<String>();
        for (String val : values) {
            quoted.add('\'' + String.escapeSingleQuotes(val) + '\'');
        }
        conditions.add(fieldName + ' IN (' + String.join(quoted, ', ') + ')');
    }

    /**
     * @description Identifier tag filter: CrossSell includes policies tagged CrossSell OR created with Creation_Source__c Cross-sell.
     * @param values Selected tag API values from the pipeline UI
     * @param conditions SOQL WHERE fragments to append
     */
    private static void addPolicyIdentifierTagCondition(List<String> values, List<String> conditions) {
        if (values == null || values.isEmpty()) {
            return;
        }
        List<String> otherTags = new List<String>();
        Boolean includeCrossSellSlice = false;
        for (String val : values) {
            if (val == POLICY_IDENTIFIER_TAG_CROSSSELL) {
                includeCrossSellSlice = true;
            } else if (String.isNotBlank(val)) {
                otherTags.add(val);
            }
        }
        List<String> orParts = new List<String>();
        if (!otherTags.isEmpty()) {
            List<String> quoted = new List<String>();
            for (String v : otherTags) {
                quoted.add('\'' + String.escapeSingleQuotes(v) + '\'');
            }
            orParts.add('Policy_Identifier_Tag__c IN (' + String.join(quoted, ', ') + ')');
        }
        if (includeCrossSellSlice) {
            orParts.add(
                '(Policy_Identifier_Tag__c = \'' +
                    String.escapeSingleQuotes(POLICY_IDENTIFIER_TAG_CROSSSELL) +
                    '\' OR Creation_Source__c = \'' +
                    String.escapeSingleQuotes(CREATION_SOURCE_CROSS_SELL) +
                    '\')'
            );
        }
        if (orParts.isEmpty()) {
            return;
        }
        if (orParts.size() == 1) {
            conditions.add(orParts[0]);
        } else {
            conditions.add('(' + String.join(orParts, ' OR ') + ')');
        }
    }

    /**
     * @description Adds house filter condition
     * @param houseFilter Boolean flag (null = all, true = house only, false = non-house)
     * @param conditions List to add the condition to
     */
    private static void addHouseCondition(Boolean houseFilter, List<String> conditions) {
        if (houseFilter != null) {
            conditions.add('VRNA__House__c = ' + houseFilter);
        }
    }

    /**
     * @description Extracts IDs from primary producer filter DTOs
     * @param producers List of primary producer filters
     * @return List<String> List of producer IDs, or null if input is null/empty
     */
    private static List<String> extractProducerIds(
        List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter> producers
    ) {
        if (producers == null || producers.isEmpty()) {
            return null;
        }
        List<String> ids = new List<String>();
        for (RI_PolicyPipelineExtractorDto.PrimaryProducerFilter p : producers) {
            ids.add(p.id);
        }
        return ids;
    }

    /**
     * @description Extracts IDs from account manager filter DTOs
     * @param managers List of account manager filters
     * @return List<String> List of manager IDs, or null if input is null/empty
     */
    private static List<String> extractManagerIds(List<RI_PolicyPipelineExtractorDto.AccountManagerFilter> managers) {
        if (managers == null || managers.isEmpty()) {
            return null;
        }
        List<String> ids = new List<String>();
        for (RI_PolicyPipelineExtractorDto.AccountManagerFilter m : managers) {
            ids.add(m.id);
        }
        return ids;
    }

    /**
     * @description Extracts IDs from CSR filter DTOs
     * @param csrs List of CSR filters
     * @return List<String> List of CSR IDs, or null if input is null/empty
     */
    private static List<String> extractCsrIds(List<RI_PolicyPipelineExtractorDto.CSRFilter> csrs) {
        if (csrs == null || csrs.isEmpty()) {
            return null;
        }
        List<String> ids = new List<String>();
        for (RI_PolicyPipelineExtractorDto.CSRFilter c : csrs) {
            ids.add(c.id);
        }
        return ids;
    }

    /**
     * @description Extracts values from branch filter DTOs
     * @param branches List of branch filters
     * @return List<String> List of branch values, or null if input is null/empty
     */
    private static List<String> extractBranchValues(List<RI_PolicyPipelineExtractorDto.BranchFilter> branches) {
        if (branches == null || branches.isEmpty()) {
            return null;
        }
        List<String> values = new List<String>();
        for (RI_PolicyPipelineExtractorDto.BranchFilter b : branches) {
            values.add(b.value);
        }
        return values;
    }

    /**
     * @description Extracts values from department filter DTOs
     * @param departments List of department filters
     * @return List<String> List of department values, or null if input is null/empty
     */
    private static List<String> extractDepartmentValues(
        List<RI_PolicyPipelineExtractorDto.DepartmentFilter> departments
    ) {
        if (departments == null || departments.isEmpty()) {
            return null;
        }
        List<String> values = new List<String>();
        for (RI_PolicyPipelineExtractorDto.DepartmentFilter d : departments) {
            values.add(d.value);
        }
        return values;
    }

    /**
     * @description Adds follow-up date range filter conditions against NB_Policy_Follow_Up_Date__c
     * @param params RI_PolicyPipelineExtractorDto containing follow-up date filter parameters
     * @param conditions List to add the condition to
     */
    private static void addFollowUpDateConditions(RI_PolicyPipelineExtractorDto params, List<String> conditions) {
        if (String.isNotBlank(params.followUpDateFromFilter)) {
            try {
                Date dateFrom = Date.valueOf(params.followUpDateFromFilter);
                conditions.add('NB_Policy_Follow_Up_Date__c >= ' + String.valueOf(dateFrom));
            } catch (TypeException e) {
                Logger.error('Invalid follow-up date from filter: ' + params.followUpDateFromFilter);
                Logger.saveLog();
            }
        }
        if (String.isNotBlank(params.followUpDateToFilter)) {
            try {
                Date dateTo = Date.valueOf(params.followUpDateToFilter);
                conditions.add('NB_Policy_Follow_Up_Date__c <= ' + String.valueOf(dateTo));
            } catch (TypeException e) {
                Logger.error('Invalid follow-up date to filter: ' + params.followUpDateToFilter);
                Logger.saveLog();
            }
        }
    }

    /**
     * @description Extracts IDs from sub-producer filter DTOs
     * @param subProducers List of sub-producer filters
     * @return List<String> List of sub-producer IDs, or null if input is null/empty
     */
    private static List<String> extractSubProducerIds(
        List<RI_PolicyPipelineExtractorDto.SubProducerFilter> subProducers
    ) {
        if (subProducers == null || subProducers.isEmpty()) {
            return null;
        }
        List<String> ids = new List<String>();
        for (RI_PolicyPipelineExtractorDto.SubProducerFilter sp : subProducers) {
            ids.add(sp.id);
        }
        return ids;
    }

    /**
     * @description Extracts IDs from referral partner filter DTOs
     * @param partners List of referral partner filters
     * @return List<String> List of partner IDs, or null if input is null/empty
     */
    private static List<String> extractPartnerIds(List<RI_PolicyPipelineExtractorDto.ReferralPartnerFilter> partners) {
        if (partners == null || partners.isEmpty()) {
            return null;
        }
        List<String> ids = new List<String>();
        for (RI_PolicyPipelineExtractorDto.ReferralPartnerFilter p : partners) {
            ids.add(p.id);
        }
        return ids;
    }
}
