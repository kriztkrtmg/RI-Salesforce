/**
 * @description       : Utility class for building filter conditions for Quote Assist Pipeline queries
 * @author            : Claude
 * @group             : Quote Assist Pipeline
 * @last modified on  : 03-18-2026
 * @last modified by  : Claude
 **/
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.CognitiveComplexity')
public with sharing class RI_QuoteAssistPipelineFilterBuilder {
    /**
     * @description Builds all filter conditions from the DTO parameters
     * @param params RI_QuoteAssistPipelineExtractorDto Parameters containing all filter values
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(RI_QuoteAssistPipelineExtractorDto params) {
        List<String> conditions = new List<String>();

        // Add requestor filter
        addRequestorCondition(params, conditions);

        // Add assignee filter
        addAssigneeCondition(params, conditions);

        // Add risk state filter
        addRiskStateCondition(params, conditions);

        // Add needed by date filter
        addNeededByDateCondition(params, conditions);

        // Add target premium filter
        addTargetPremiumCondition(params, conditions);

        return conditions;
    }

    /**
     * @description Adds requestor filter condition
     * @param params RI_QuoteAssistPipelineExtractorDto containing requestor filter
     * @param conditions List to add the condition to
     */
    private static void addRequestorCondition(RI_QuoteAssistPipelineExtractorDto params, List<String> conditions) {
        if (params.requestorFilter != null && !params.requestorFilter.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_QuoteAssistPipelineExtractorDto.RequestorFilter requestor : params.requestorFilter) {
                quotedIds.add('\'' + String.escapeSingleQuotes(requestor.id) + '\'');
            }
            conditions.add('Quote_Assist_Requested_By__c IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds assignee filter condition
     * @param params RI_QuoteAssistPipelineExtractorDto containing assignee filter
     * @param conditions List to add the condition to
     */
    private static void addAssigneeCondition(RI_QuoteAssistPipelineExtractorDto params, List<String> conditions) {
        if (params.assigneeFilter != null && !params.assigneeFilter.isEmpty()) {
            List<String> quotedIds = new List<String>();
            for (RI_QuoteAssistPipelineExtractorDto.AssigneeFilter assignee : params.assigneeFilter) {
                quotedIds.add('\'' + String.escapeSingleQuotes(assignee.id) + '\'');
            }
            conditions.add('OwnerId IN (' + String.join(quotedIds, ',') + ')');
        }
    }

    /**
     * @description Adds risk state filter condition from the advanced filter panel
     * @param params RI_QuoteAssistPipelineExtractorDto containing risk state filter
     * @param conditions List to add the condition to
     */
    private static void addRiskStateCondition(RI_QuoteAssistPipelineExtractorDto params, List<String> conditions) {
        if (params.riskStateFilter != null && !params.riskStateFilter.isEmpty()) {
            List<String> escapedValues = new List<String>();
            for (String value : params.riskStateFilter) {
                escapedValues.add('\'' + String.escapeSingleQuotes(value) + '\'');
            }
            conditions.add(
                'Policy__r.VRNA__Policy_Issuing_State_picklist__c IN (' + String.join(escapedValues, ',') + ')'
            );
        }
    }

    /**
     * @description Adds needed by date range filter conditions (from/to)
     * @param params RI_QuoteAssistPipelineExtractorDto containing needed by date range filters
     * @param conditions List to add the conditions to
     */
    private static void addNeededByDateCondition(RI_QuoteAssistPipelineExtractorDto params, List<String> conditions) {
        if (String.isNotBlank(params.neededByFromFilter)) {
            try {
                Date fromDate = Date.valueOf(params.neededByFromFilter);
                conditions.add('Turnaround_Date__c >= ' + String.valueOf(fromDate));
            } catch (TypeException e) {
                Logger.error('Invalid needed by from date filter: ' + params.neededByFromFilter);
                Logger.saveLog();
            }
        }
        if (String.isNotBlank(params.neededByToFilter)) {
            try {
                Date toDate = Date.valueOf(params.neededByToFilter);
                conditions.add('Turnaround_Date__c <= ' + String.valueOf(toDate));
            } catch (TypeException e) {
                Logger.error('Invalid needed by to date filter: ' + params.neededByToFilter);
                Logger.saveLog();
            }
        }
    }

    /**
     * @description Adds target premium range filter conditions (min/max)
     * @param params RI_QuoteAssistPipelineExtractorDto containing target premium filters
     * @param conditions List to add the conditions to
     */
    private static void addTargetPremiumCondition(RI_QuoteAssistPipelineExtractorDto params, List<String> conditions) {
        if (String.isNotBlank(params.targetPremiumMinFilter)) {
            try {
                Decimal premiumMin = Decimal.valueOf(params.targetPremiumMinFilter);
                conditions.add('Policy__r.VRNA__Target_Premium__c >= ' + String.valueOf(premiumMin));
            } catch (TypeException e) {
                Logger.error('Invalid target premium min filter: ' + params.targetPremiumMinFilter);
                Logger.saveLog();
            }
        }
        if (String.isNotBlank(params.targetPremiumMaxFilter)) {
            try {
                Decimal premiumMax = Decimal.valueOf(params.targetPremiumMaxFilter);
                conditions.add('Policy__r.VRNA__Target_Premium__c <= ' + String.valueOf(premiumMax));
            } catch (TypeException e) {
                Logger.error('Invalid target premium max filter: ' + params.targetPremiumMaxFilter);
                Logger.saveLog();
            }
        }
    }
}
