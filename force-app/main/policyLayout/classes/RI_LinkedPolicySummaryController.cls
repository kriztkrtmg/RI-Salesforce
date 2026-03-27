/**
 * @description       : Controller for the Linked Policies Summary LWC.
 *                      Returns a flat list of all policies linked to the same account as the current policy,
 *                      ordered by Policy / Coverage Type and expiration date (descending).
 *                      Used to display related policies on the policy record page for quick reference.
 * @author            : Arijeet
 * @group             : Policy Management
 * @last modified on  : 06-21-2025
 * @last modified by  : Arijeet
 **/
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.CyclomaticComplexity, PMD.TooManyFields')
public with sharing class RI_LinkedPolicySummaryController {
    /**
     * @description : Retrieves raw policy records for the given account (no processing).
     *                All categorization, status setting, and sorting is done in JavaScript.
     * @param accountId The Id of the account.
     * @param filterForQuickCreate When true, filters to only Prospective/Remarket record types excluding Not Written
     * @return List<VRNA__Policy__c> - Raw list of policy records
     */
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getRawPolicies(Id accountId, Boolean filterForQuickCreate) {
        if (accountId == null) {
            return new List<VRNA__Policy__c>();
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Policy records.');
        }
        try {
            if (filterForQuickCreate == true) {
                return [
                    SELECT
                        Id,
                        Name,
                        VRNA__Policy_Type__c,
                        VRNA__Status__c,
                        VRNA__Expiration_Date__c,
                        VRNA__Effective_Date__c,
                        VRNA__Cancellation_Date__c,
                        VRNA__Package_Type__c,
                        VRNA__Target_Premium__c,
                        VRNA__Initial_Premium_Amount__c,
                        VRNA__Current_Annual_Premium__c,
                        CCV_Policy__c,
                        Cross_Sell_Source__c,
                        Cross_Sell__c,
                        Creation_Source__c,
                        VRNA__Superseded_By__c,
                        VRNA__Superseded_By__r.RecordType.DeveloperName,
                        Risk_Address__Street__s,
                        RecordType.DeveloperName,
                        VRNA__Department__c,
                        VRNA__Policy_Issuing_State_picklist__c,
                        Active_Policy__c,
                        Policy_Identifier_Tag__c
                    FROM VRNA__Policy__c
                    WHERE
                        VRNA__Account__c = :accountId
                        AND CCV_Policy__c = FALSE
                        AND VRNA__Package_Type__c != 'Package LOB'
                        AND (RecordType.DeveloperName LIKE '%Prospective%'
                        OR RecordType.DeveloperName LIKE '%Remarket%')
                        AND (NOT RecordType.DeveloperName LIKE '%LOB%')
                        AND VRNA__Status__c != 'Not Written (Not Sold)'
                    ORDER BY VRNA__Expiration_Date__c DESC NULLS LAST, VRNA__Effective_Date__c DESC NULLS LAST
                ];
            }
            return [
                SELECT
                    Id,
                    Name,
                    VRNA__Policy_Type__c,
                    VRNA__Status__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Effective_Date__c,
                    VRNA__Cancellation_Date__c,
                    VRNA__Package_Type__c,
                    VRNA__Target_Premium__c,
                    VRNA__Initial_Premium_Amount__c,
                    VRNA__Current_Annual_Premium__c,
                    CCV_Policy__c,
                    Cross_Sell_Source__c,
                    Cross_Sell__c,
                    Creation_Source__c,
                    VRNA__Superseded_By__c,
                    VRNA__Superseded_By__r.RecordType.DeveloperName,
                    Risk_Address__Street__s,
                    RecordType.DeveloperName,
                    VRNA__Department__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    Active_Policy__c,
                    Policy_Identifier_Tag__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :accountId AND CCV_Policy__c = FALSE AND VRNA__Package_Type__c != 'Package LOB'
                ORDER BY VRNA__Expiration_Date__c DESC NULLS LAST, VRNA__Effective_Date__c DESC NULLS LAST
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving policies: ' + e.getMessage());
        }
    }

    /**
     * @description : Retrieves all policies for the given account, ordered by
     *                Policy / Coverage Type and expiration date (descending).
     *                Returns a flat list; grouping is handled in the LWC.
     * @param accountId The Id of the account.
     * @return List<PolicyDisplay> - List of policies for the account
     */
    @AuraEnabled(cacheable=true)
    public static List<PolicyDisplay> getPoliciesOnAccount(Id accountId) {
        if (accountId == null) {
            return new List<PolicyDisplay>();
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Policy records.');
        }
        try {
            List<VRNA__Policy__c> policies = [
                SELECT
                    Id,
                    Name,
                    VRNA__Policy_Type__c,
                    VRNA__Package_Type__c,
                    VRNA__Status__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Target_Premium__c,
                    VRNA__Initial_Premium_Amount__c,
                    VRNA__Current_Annual_Premium__c,
                    Cross_Sell__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :accountId AND CCV_Policy__c = FALSE AND VRNA__Package_Type__c != 'Package LOB'
                ORDER BY VRNA__Policy_Type__c, VRNA__Expiration_Date__c DESC
            ];
            Set<Id> policyIds = new Set<Id>();
            for (VRNA__Policy__c p : policies) {
                policyIds.add(p.Id);
            }

            // Aggregate counts for all related objects
            Map<Id, Integer> quoteCounts = getQuoteCounts(policyIds);
            Map<Id, Integer> docReqCounts = getDocumentRequestCounts(policyIds);
            Map<Id, Integer> claimCounts = getClaimCounts(policyIds);
            Map<Id, Integer> changeReqCounts = getChangeRequestCounts(policyIds);
            Map<Id, Integer> openTasksCounts = getOpenTasksCounts(policyIds);

            List<PolicyDisplay> result = new List<PolicyDisplay>();
            for (VRNA__Policy__c policy : policies) {
                result.add(
                    new PolicyDisplay(policy, quoteCounts, docReqCounts, claimCounts, changeReqCounts, openTasksCounts)
                );
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving policies: ' + e.getMessage());
        }
    }

    /**
     * @description : Wrapper class for policy display data returned to the LWC.
     */
    public class PolicyDisplay {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String policyType;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public Date effectiveDate;
        @AuraEnabled
        public Date expirationDate;
        @AuraEnabled
        public Decimal targetPremium;
        @AuraEnabled
        public Decimal initialPremium;
        @AuraEnabled
        public Decimal currentAnnualPremium;
        @AuraEnabled
        public String link;
        @AuraEnabled
        public Integer quoteCount;
        @AuraEnabled
        public Integer documentRequestCount;
        @AuraEnabled
        public Integer claimCount;
        @AuraEnabled
        public Integer changeRequestCount;
        @AuraEnabled
        public Integer openTasksCount;
        @AuraEnabled
        public Boolean crossSell;

        /**
         * @description : Constructor for the PolicyDisplay class.
         * @param policy The policy record to display.
         * @param quoteCounts The number of quotes related to the policy.
         * @param docReqCounts The number of document requests related to the policy.
         * @param claimCounts The number of claims related to the policy.
         * @param changeReqCounts The number of change requests related to the policy.
         * @param openTasksCounts The number of open tasks related to the policy.
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public PolicyDisplay(
            VRNA__Policy__c policy,
            Map<Id, Integer> quoteCounts,
            Map<Id, Integer> docReqCounts,
            Map<Id, Integer> claimCounts,
            Map<Id, Integer> changeReqCounts,
            Map<Id, Integer> openTasksCounts
        ) {
            this.id = policy.Id;
            this.name = policy.Name;
            if (policy.VRNA__Package_Type__c != null && policy.VRNA__Package_Type__c != 'MonoLine') {
                this.policyType = policy.VRNA__Package_Type__c + ' - ' + policy.VRNA__Policy_Type__c;
            } else {
                this.policyType = policy.VRNA__Policy_Type__c;
            }
            this.status = policy.VRNA__Status__c;
            this.effectiveDate = policy.VRNA__Effective_Date__c;
            this.expirationDate = policy.VRNA__Expiration_Date__c;
            this.targetPremium = policy.VRNA__Target_Premium__c;
            this.initialPremium = policy.VRNA__Initial_Premium_Amount__c;
            this.currentAnnualPremium = policy.VRNA__Current_Annual_Premium__c;
            this.link = URL.getOrgDomainUrl().toExternalForm() + '/' + policy.Id;
            this.quoteCount = quoteCounts.containsKey(policy.Id) ? quoteCounts.get(policy.Id) : 0;
            this.documentRequestCount = docReqCounts.containsKey(policy.Id) ? docReqCounts.get(policy.Id) : 0;
            this.claimCount = claimCounts.containsKey(policy.Id) ? claimCounts.get(policy.Id) : 0;
            this.changeRequestCount = changeReqCounts.containsKey(policy.Id) ? changeReqCounts.get(policy.Id) : 0;
            this.openTasksCount = openTasksCounts.containsKey(policy.Id) ? openTasksCounts.get(policy.Id) : 0;
            this.crossSell = policy.Cross_Sell__c != null ? policy.Cross_Sell__c : false;
        }
    }

    // --- Private aggregate helper methods ---

    private static Map<Id, Integer> getQuoteCounts(Set<Id> policyIds) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        if (policyIds.isEmpty() || !Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return result;
        }
        for (AggregateResult ar : [
            SELECT Policy__c, COUNT(Id) cnt
            FROM Proposed_Carrier__c
            WHERE Policy__c IN :policyIds
            GROUP BY Policy__c
        ]) {
            result.put((Id) ar.get('Policy__c'), (Integer) ar.get('cnt'));
        }
        return result;
    }

    private static Map<Id, Integer> getDocumentRequestCounts(Set<Id> policyIds) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        if (policyIds.isEmpty() || !Schema.sObjectType.Document_Request__c.isAccessible()) {
            return result;
        }
        for (AggregateResult ar : [
            SELECT Policy__c, COUNT(Id) cnt
            FROM Document_Request__c
            WHERE Policy__c IN :policyIds
            GROUP BY Policy__c
        ]) {
            result.put((Id) ar.get('Policy__c'), (Integer) ar.get('cnt'));
        }
        return result;
    }

    private static Map<Id, Integer> getClaimCounts(Set<Id> policyIds) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        if (policyIds.isEmpty() || !Schema.sObjectType.VRNA__Claims__c.isAccessible()) {
            return result;
        }
        for (AggregateResult ar : [
            SELECT VRNA__Policy__c, COUNT(Id) cnt
            FROM VRNA__Claims__c
            WHERE VRNA__Policy__c IN :policyIds
            GROUP BY VRNA__Policy__c
        ]) {
            result.put((Id) ar.get('VRNA__Policy__c'), (Integer) ar.get('cnt'));
        }
        return result;
    }

    private static Map<Id, Integer> getChangeRequestCounts(Set<Id> policyIds) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        if (policyIds.isEmpty() || !Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return result;
        }
        for (AggregateResult ar : [
            SELECT VRNA__Policy__c, COUNT(Id) cnt
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Policy__c IN :policyIds
            GROUP BY VRNA__Policy__c
        ]) {
            result.put((Id) ar.get('VRNA__Policy__c'), (Integer) ar.get('cnt'));
        }
        return result;
    }

    private static Map<Id, Integer> getOpenTasksCounts(Set<Id> policyIds) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        if (policyIds.isEmpty() || !Schema.sObjectType.Task.isAccessible()) {
            return result;
        }
        for (AggregateResult ar : [
            SELECT WhatId, COUNT(Id) cnt
            FROM Task
            WHERE WhatId IN :policyIds AND Status != 'Completed'
            GROUP BY WhatId
        ]) {
            result.put((Id) ar.get('WhatId'), (Integer) ar.get('cnt'));
        }
        return result;
    }

    /**
     * @description : Wrapper class for policy status counts.
     */
    public class PolicyStatusCount {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public Integer receivedQuoteCounts;
        @AuraEnabled
        public Integer proposalCount;
        @AuraEnabled
        public Integer documentRequestNewCount;
        @AuraEnabled
        public Integer documentRequestSentCount;
        @AuraEnabled
        public Integer documentRequestErrorCount;
        @AuraEnabled
        public Integer documentRequestCompletedCount;
        @AuraEnabled
        public Integer openTasksCount;

        /**
         * @description : Constructor for the PolicyStatusCount class.
         * @param policyId The ID of the policy.
         * @param receivedQuoteCounts The number of received quotes for the policy.
         * @param proposalCount The number of proposals for the policy.
         * @param documentRequestNewCount The number of new document requests for the policy.
         * @param documentRequestSentCount The number of sent document requests for the policy.
         * @param documentRequestErrorCount The number of error document requests for the policy.
         * @param documentRequestCompletedCount The number of completed document requests for the policy.
         * @param openTasksCount The number of open tasks for the policy.
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public PolicyStatusCount(
            Id policyId,
            Integer receivedQuoteCounts,
            Integer proposalCount,
            Integer documentRequestNewCount,
            Integer documentRequestSentCount,
            Integer documentRequestErrorCount,
            Integer documentRequestCompletedCount,
            Integer openTasksCount
        ) {
            this.id = policyId;
            this.receivedQuoteCounts = receivedQuoteCounts != null ? receivedQuoteCounts : 0;
            this.proposalCount = proposalCount != null ? proposalCount : 0;
            this.documentRequestNewCount = documentRequestNewCount != null ? documentRequestNewCount : 0;
            this.documentRequestSentCount = documentRequestSentCount != null ? documentRequestSentCount : 0;
            this.documentRequestErrorCount = documentRequestErrorCount != null ? documentRequestErrorCount : 0;
            this.documentRequestCompletedCount = documentRequestCompletedCount != null
                ? documentRequestCompletedCount
                : 0;
            this.openTasksCount = openTasksCount != null ? openTasksCount : 0;
        }
    }

    /**
     * @description : Retrieves the status counts for the given policy.
     * @param policyId The ID of the policy.
     * @return PolicyStatusCount - Policy status counts
     */
    @AuraEnabled(cacheable=true)
    public static PolicyStatusCount getPolicyStatusCounts(Id policyId) {
        if (policyId == null) {
            return null;
        }

        Map<Id, Integer> receivedQuoteCounts = RI_LinkedPolicySummaryHelper.getProposalCounts(
            new Set<Id>{ policyId },
            new Set<String>()
        );
        Map<Id, Map<String, Integer>> documentRequestCountsByStatus = RI_LinkedPolicySummaryHelper.getDocumentRequestCountsByStatus(
            new Set<Id>{ policyId }
        );
        Map<Id, Integer> proposalCounts = RI_LinkedPolicySummaryHelper.getProposalCounts(
            new Set<Id>{ policyId },
            new Set<String>{ 'Proposed to Insured', 'Won', 'Rejected by Insured' }
        );
        Map<Id, Integer> openTasksCounts = getOpenTasksCounts(new Set<Id>{ policyId });

        Map<String, Integer> documentRequestStatusCounts = documentRequestCountsByStatus.get(policyId);

        // Calculate total documents requested (Requested, E-Sign Requested, Waiver Requested)
        Integer totalRequested = 0;
        if (documentRequestStatusCounts != null) {
            totalRequested =
                getStatusCount(documentRequestStatusCounts, 'Requested') +
                getStatusCount(documentRequestStatusCounts, 'E-Sign Requested') +
                getStatusCount(documentRequestStatusCounts, 'Waiver Requested');
        }

        // Calculate documents received (Received, E-Sign In Progress, Waiver In Progress)
        Integer documentsReceived = 0;
        if (documentRequestStatusCounts != null) {
            documentsReceived =
                getStatusCount(documentRequestStatusCounts, 'Received') +
                getStatusCount(documentRequestStatusCounts, 'E-Sign In Progress') +
                getStatusCount(documentRequestStatusCounts, 'Waiver In Progress') +
                getStatusCount(documentRequestStatusCounts, 'E-Sign Completed') +
                getStatusCount(documentRequestStatusCounts, 'Waiver Completed');
        }

        // Map to old status names for backward compatibility with the wrapper class
        // 'New' maps to total requested, 'Completed' maps to received
        return new PolicyStatusCount(
            policyId,
            receivedQuoteCounts.get(policyId),
            proposalCounts.get(policyId),
            totalRequested, // documentRequestNewCount - total requested
            0, // documentRequestSentCount - not used for Document_Item__c
            0, // documentRequestErrorCount - not used for Document_Item__c
            documentsReceived, // documentRequestCompletedCount - received count
            openTasksCounts.get(policyId)
        );
    }

    /**
     * @description : Helper method to extract status count with null safety
     * @param statusCounts Map of status to count
     * @param status The status to get count for
     * @return Integer count for the status, 0 if not found
     */
    private static Integer getStatusCount(Map<String, Integer> statusCounts, String status) {
        return (statusCounts != null && statusCounts.containsKey(status)) ? statusCounts.get(status) : 0;
    }
}
