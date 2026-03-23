/**
 * @description Helper class for determining communication eligibility based on communication flags
 * Reuses logic from RI_DetermineSenderReceiver for consistency
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationEligibilityHelper {
    /**
     * @description Applies agency and producer filters using the automation metadata.
     * @param baseWhereClause The original WHERE clause (without the WHERE keyword).
     * @param automation The automation whose targeting settings should be applied.
     * @return Updated WHERE clause reflecting agency and producer filters.
     */
    public static String applyAgencyProducerFilters(String baseWhereClause, Communication_Automation__c automation) {
        if (automation == null) {
            return baseWhereClause;
        }

        return RI_CommAutomationTargetFilter.applyTargetFilters(baseWhereClause, automation);
    }

    /**
     * @description Applies agency and producer filters by constructing a mock automation context.
     * @param targetObject The target object API name driving eligibility.
     * @param baseWhereClause The base WHERE clause (without the WHERE keyword).
     * @param targetAgencies Comma-separated agency names supplied by the user.
     * @param targetProducers Comma-separated producer Ids supplied by the user.
     * @param ownerId Owner Id used when defaulting producer scope.
     * @return Updated WHERE clause reflecting the provided targeting options.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String applyAgencyProducerFilters(
        String targetObject,
        String baseWhereClause,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        Communication_Automation__c tempAutomation = new Communication_Automation__c(
            Target_Object__c = targetObject,
            Target_Agencies__c = targetAgencies,
            Target_Producers__c = targetProducers,
            OwnerId = ownerId
        );

        return applyAgencyProducerFilters(baseWhereClause, tempAutomation);
    }

    /**
     * @description Filters account records based on Producer Employee Account communication eligibility
     * Checks Primary Producer's Employee Account Automated_Insured_Communication__c flag
     * This check cannot be done in WHERE clause due to SOQL limitations
     *
     * @param accountRecords List of account records to filter
     * @return List<Account> Filtered list of eligible accounts
     */
    public static List<Account> filterAccountsByProducerEligibility(List<Account> accountRecords) {
        if (accountRecords == null || accountRecords.isEmpty()) {
            return new List<Account>();
        }

        // Collect unique producer IDs from accounts
        Set<Id> producerIds = new Set<Id>();
        for (Account acc : accountRecords) {
            if (acc.VRNA__Primary_Producer__c != null) {
                producerIds.add(acc.VRNA__Primary_Producer__c);
            }
        }

        if (producerIds.isEmpty()) {
            Logger.info('No producer IDs found in accounts, returning all accounts');
            return accountRecords;
        }

        // Get eligible producer IDs
        Set<Id> eligibleProducerIds = getEligibleProducerIds(producerIds);

        // Filter accounts to only include those with eligible producers
        List<Account> eligibleAccounts = new List<Account>();
        for (Account acc : accountRecords) {
            if (acc.VRNA__Primary_Producer__c == null || eligibleProducerIds.contains(acc.VRNA__Primary_Producer__c)) {
                eligibleAccounts.add(acc);
            }
        }

        Logger.info(
            'Filtered accounts by producer eligibility: ' + accountRecords.size() + ' -> ' + eligibleAccounts.size()
        );
        return eligibleAccounts;
    }

    /**
     * @description Filters policy records based on Producer Employee Account communication eligibility
     * Checks Primary Producer's Employee Account Automated_Insured_Communication__c flag
     * This is the third level check that cannot be done in WHERE clause due to SOQL limitations
     *
     * @param policyRecords List of policy records to filter
     * @return List<VRNA__Policy__c> Filtered list of eligible policies
     */
    public static List<VRNA__Policy__c> filterPoliciesByProducerEligibility(List<VRNA__Policy__c> policyRecords) {
        if (policyRecords == null || policyRecords.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }

        // Collect unique producer IDs
        Set<Id> producerIds = new Set<Id>();
        for (VRNA__Policy__c policy : policyRecords) {
            Id producerId = getProducerIdForPolicy(policy);
            if (producerId != null) {
                producerIds.add(producerId);
            }
        }

        if (producerIds.isEmpty()) {
            Logger.info('No producer IDs found, returning all policies');
            return policyRecords;
        }

        // Get eligible producer IDs (those with Employee Account having Automated_Insured_Communication__c = TRUE)
        Set<Id> eligibleProducerIds = getEligibleProducerIds(producerIds);

        // Filter policies to only include those with eligible producers
        List<VRNA__Policy__c> eligiblePolicies = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c policy : policyRecords) {
            Id producerId = getProducerIdForPolicy(policy);
            if (producerId == null || eligibleProducerIds.contains(producerId)) {
                eligiblePolicies.add(policy);
            } else {
                Logger.warn(
                    'Policy ' +
                        policy.Id +
                        ' (' +
                        policy.Name +
                        ') filtered: primary producer ' +
                        producerId +
                        ' has no linked Employee Account (Type=Employee, VRNA__Producers_User_Record__c). Add/link Employee Account for this user to make the policy eligible.'
                );
            }
        }

        Logger.info(
            'Filtered policies by producer eligibility: ' + policyRecords.size() + ' -> ' + eligiblePolicies.size()
        );
        return eligiblePolicies;
    }

    /**
     * @description Gets the producer ID for a policy (House uses Account Manager, otherwise Primary Producer)
     * Matches logic from RI_DetermineSenderReceiver.getEmployeeVsUserId()
     * @param policy The policy record
     * @return Id The producer user ID
     */
    private static Id getProducerIdForPolicy(VRNA__Policy__c policy) {
        if (policy == null) {
            return null;
        }
        // House policies use Account Manager, others use Primary Producer
        if (policy.VRNA__House__c == true) {
            return policy.VRNA__Account_Manager__c;
        } else {
            return policy.VRNA__Primary_Producer__c;
        }
    }

    /**
     * @description Gets set of producer IDs whose Employee Accounts have Automated_Insured_Communication__c = TRUE
     * Matches logic from RI_DetermineSenderReceiver.fetchPrimaryProducerAccount()
     * @param producerIds Set of producer user IDs to check
     * @return Set<Id> Set of eligible producer IDs
     */
    private static Set<Id> getEligibleProducerIds(Set<Id> producerIds) {
        Set<Id> eligibleProducerIds = new Set<Id>();

        if (!Schema.sObjectType.Account.isAccessible()) {
            Logger.warn('No access to Account object for producer eligibility check');
            return eligibleProducerIds;
        }

        try {
            // Query Employee Accounts for the producers.
            // We intentionally DO NOT filter on Is_Self_Service_Producer__c anymore;
            // self‑service producers should be eligible for communication automations.
            List<Account> employeeAccounts = [
                SELECT Id, VRNA__Producers_User_Record__c, Automated_Insured_Communication__c
                FROM Account
                WHERE VRNA__Producers_User_Record__c IN :producerIds AND Type = 'Employee'
                LIMIT 10000
            ];

            for (Account employeeAccount : employeeAccounts) {
                if (employeeAccount.VRNA__Producers_User_Record__c != null) {
                    eligibleProducerIds.add(employeeAccount.VRNA__Producers_User_Record__c);
                }
            }

            Logger.info('Found ' + eligibleProducerIds.size() + ' eligible producers out of ' + producerIds.size());
        } catch (Exception e) {
            Logger.error('Error getting eligible producer IDs: ' + e.getMessage(), e);
        }

        return eligibleProducerIds;
    }
}
