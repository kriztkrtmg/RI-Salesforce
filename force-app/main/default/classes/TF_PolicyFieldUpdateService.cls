/**
 * @description       : Service class for Policy field updates.
 *                      Handles field updates that were previously in the Policy General Updates flow.
 * @author            : Kishan Ghimire
 * @group             : Trigger Framework
 * @last modified on  : 07-15-2025
 * @last modified by  : Kishan Ghimire
 **/
public with sharing class TF_PolicyFieldUpdateService {
    private static final Integer DEFAULT_POLICY_TERM_MONTHS = 12;
    private static final Integer LATE_SUBMISSION_THRESHOLD = 5;
    private static final String OTHER_POLICY_TERM = 'Other';
    private static final String PROSPECTIVE_RECORD_TYPE = 'Prospective';

    @TestVisible
    private static Boolean bypassOwnerEnforcement = false;

    /**
     * @description Forces OwnerId to align with the policy's responsible user whenever the
     * Primary Producer or Account Manager changes (or on insert).
     *
     * Rule:
     *   - House policy (VRNA__House__c == true) → Owner = VRNA__Account_Manager__c
     *   - Non-house policy                      → Owner = VRNA__Primary_Producer__c
     *
     * When the target field for the policy's branch is null, Owner is left alone so the
     * Unclaimed Account / Veruna Admin housekeeping lifecycle and pre-claim intake flows
     * continue to work.
     *
     * @param current List of Policy records (Trigger.new)
     * @param historyMap Map of old Policy records by ID (null on before insert)
     */
    public static void enforceOwnerFromPrimaryProducer(List<SObject> current, Map<Id, SObject> historyMap) {
        if (bypassOwnerEnforcement) {
            return;
        }

        List<VRNA__Policy__c> scope;
        if (historyMap == null) {
            scope = (List<VRNA__Policy__c>) current;
        } else {
            scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
                current,
                historyMap,
                new List<String>{ 'VRNA__Primary_Producer__c', 'VRNA__Account_Manager__c', 'VRNA__House__c' },
                TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
            );
        }

        bypassOwnerEnforcement = true;
        try {
            for (VRNA__Policy__c policy : scope) {
                Id targetOwner = policy.VRNA__House__c == true
                    ? policy.VRNA__Account_Manager__c
                    : policy.VRNA__Primary_Producer__c;
                if (targetOwner == null) {
                    continue;
                }
                if (policy.OwnerId != targetOwner) {
                    policy.OwnerId = targetOwner;
                }
            }
        } finally {
            bypassOwnerEnforcement = false;
        }
    }

    /**
     * @description Updates Agency and Branch on Policy if not already populated
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID (optional - null for before insert)
     */
    public static void updateAgencyAndBranch(List<SObject> current, Map<Id, SObject> historyMap) {
        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'VRNA__Account__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        assignAgencyAndBranch(scope);
    }

    /**
     * @description Updates Policy Term and Expiration Date based on changes
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID (optional - null for before insert)
     */
    public static void updatePolicyTermAndExpiration(List<SObject> current, Map<Id, SObject> historyMap) {
        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'Policy_Term__c', 'VRNA__Expiration_Date__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        processPolicyTermAndExpirationUpdates(scope, (Map<Id, VRNA__Policy__c>) historyMap);
    }

    /**
     * @description Sets NB_Policy_Follow_Up_Date__c to today on insert for Prospective record type policies
     * @param current List of newly inserted Policy records
     */
    public static void updateNBFollowUpDate(List<SObject> current) {
        for (SObject record : current) {
            VRNA__Policy__c policy = (VRNA__Policy__c) record;
            if (isProspectivePolicy(policy) && policy.NB_Policy_Follow_Up_Date__c == null) {
                policy.NB_Policy_Follow_Up_Date__c = Date.today();
                policy.NB_Policy_Follow_Up_Reason__c = 'In-take Follow-Up';
            }
        }
    }

    /**
     * @description Sets Cancellation_Policy_Follow_Up_Date__c to Cancellation_Notice_Received_Date__c
     *              when that field is first populated (was null, now has a value)
     * @param current List of updated Policy records
     * @param historyMap Map of old Policy records by ID
     */
    public static void updateCancellationFollowUpDate(List<SObject> current, Map<Id, SObject> historyMap) {
        if (historyMap == null) {
            return;
        }
        for (SObject record : current) {
            VRNA__Policy__c policy = (VRNA__Policy__c) record;
            VRNA__Policy__c oldPolicy = (VRNA__Policy__c) historyMap.get(policy.Id);
            if (oldPolicy == null) {
                continue;
            }
            Boolean wasNull = oldPolicy.Cancellation_Notice_Received_Date__c == null;
            Boolean nowSet = policy.Cancellation_Notice_Received_Date__c != null;
            if (wasNull && nowSet) {
                policy.Cancellation_Policy_Follow_Up_Date__c = policy.Cancellation_Notice_Received_Date__c;
                policy.Cancellation_Policy_Follow_Up_Reason__c = 'Outreach Follow-Up';
            }
        }
    }

    /**
     * @description Updates Prior Policy Expiration Date when Expiration Date changes.
     *              Stores the previous Expiration Date value so that downstream processes
     *              (e.g., PCH updates for Reinstatement/Cancellation) have the correct prior value.
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID
     */
    public static void updatePriorPolicyExpirationDate(List<SObject> current, Map<Id, SObject> historyMap) {
        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'VRNA__Expiration_Date__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        processPriorExpirationDateUpdates(scope, (Map<Id, VRNA__Policy__c>) historyMap);
    }

    /**
     * @description Updates Commission Status for late submissions
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID (optional - null for before insert)
     */
    public static void updateCommissionStatus(List<SObject> current, Map<Id, SObject> historyMap) {
        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'Days_Between_Bind_Submit__c', 'Agent_of_Record__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        processCommissionStatusUpdates(scope);
    }

    /**
     * @description Assigns Agency and Branch from Account to Policy
     * @param policies List of Policy records
     */
    private static void assignAgencyAndBranch(List<VRNA__Policy__c> policies) {
        Set<Id> accountIds = new Set<Id>();
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        // Filter policies that need Agency/Branch updates
        for (VRNA__Policy__c policy : policies) {
            if (needsAgencyBranchUpdate(policy)) {
                accountIds.add(policy.VRNA__Account__c);
                policiesToUpdate.add(policy);
            }
        }
        // Get Account data
        Map<Id, Account> accountsMap = getAccountsMap(accountIds);

        // Update Policy records
        updatePolicyAgencyBranch(policiesToUpdate, accountsMap);
    }

    /**
     * @description Checks if policy needs Agency/Branch update
     * @param policy Policy record to check
     * @return True if update is needed
     */
    private static Boolean needsAgencyBranchUpdate(VRNA__Policy__c policy) {
        return policy.VRNA__Account__c != null && (policy.VRNA__Agency__c == null || policy.VRNA__Branch__c == null);
    }

    /**
     * @description Gets Account data with Agency and Branch fields
     * @param accountIds Set of Account IDs
     * @return Map of Account records by ID
     */
    private static Map<Id, Account> getAccountsMap(Set<Id> accountIds) {
        Map<Id, Account> accountsMap = new Map<Id, Account>();
        if (Schema.sObjectType.Account.isAccessible()) {
            for (Account acc : [SELECT Id, Agency__c, Branch__c FROM Account WHERE Id IN :accountIds]) {
                accountsMap.put(acc.Id, acc);
            }
        }
        return accountsMap;
    }

    /**
     * @description Updates Policy Agency and Branch fields
     * @param policies List of policies to update
     * @param accountsMap Map of Account records
     */
    private static void updatePolicyAgencyBranch(List<VRNA__Policy__c> policies, Map<Id, Account> accountsMap) {
        for (VRNA__Policy__c policy : policies) {
            Account relatedAccount = accountsMap.get(policy.VRNA__Account__c);
            if (relatedAccount != null) {
                if (policy.VRNA__Agency__c == null && relatedAccount.Agency__c != null) {
                    policy.VRNA__Agency__c = relatedAccount.Agency__c;
                }
                if (policy.VRNA__Branch__c == null && relatedAccount.Branch__c != null) {
                    policy.VRNA__Branch__c = relatedAccount.Branch__c;
                }
            }
        }
    }

    /**
     * @description Processes Policy Term and Expiration Date updates
     * @param policies List of Policy records
     * @param oldPoliciesMap Map of old Policy records by ID
     */
    private static void processPolicyTermAndExpirationUpdates(
        List<VRNA__Policy__c> policies,
        Map<Id, VRNA__Policy__c> oldPoliciesMap
    ) {
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldPoliciesMap?.get(policy.Id);

            if (!isProspectivePolicy(policy) || oldPolicy == null) {
                continue;
            }

            if (shouldUpdateExpirationDate(policy, oldPolicy)) {
                updateExpirationDate(policy);
            } else if (shouldUpdatePolicyTerm(policy, oldPolicy)) {
                policy.Policy_Term__c = OTHER_POLICY_TERM;
            }
        }
    }

    /**
     * @description Checks if policy is a Prospective policy
     * @param policy Policy record to check
     * @return True if prospective policy
     */
    private static Boolean isProspectivePolicy(VRNA__Policy__c policy) {
        if (policy.RecordTypeId == null) {
            return false;
        }

        Map<Id, RecordType> policyRecordTypesMap = UTILS_RecordTypeCache.getRecordTypesById('VRNA__Policy__c');
        RecordType rt = policyRecordTypesMap.get(policy.RecordTypeId);
        String recordTypeName = (rt != null) ? rt.Name : null;

        return String.isNotBlank(recordTypeName) && recordTypeName.contains(PROSPECTIVE_RECORD_TYPE);
    }

    /**
     * @description Checks if expiration date should be updated
     * @param policy Current policy
     * @param oldPolicy Previous policy
     * @return True if expiration date should be updated
     */
    private static Boolean shouldUpdateExpirationDate(VRNA__Policy__c policy, VRNA__Policy__c oldPolicy) {
        return policy.Policy_Term__c != oldPolicy.Policy_Term__c &&
            policy.VRNA__Expiration_Date__c == oldPolicy.VRNA__Expiration_Date__c &&
            policy.VRNA__Effective_Date__c != null;
    }

    /**
     * @description Checks if policy term should be updated
     * @param policy Current policy
     * @param oldPolicy Previous policy
     * @return True if policy term should be updated
     */
    private static Boolean shouldUpdatePolicyTerm(VRNA__Policy__c policy, VRNA__Policy__c oldPolicy) {
        return policy.VRNA__Expiration_Date__c != oldPolicy.VRNA__Expiration_Date__c &&
            policy.Policy_Term__c == oldPolicy.Policy_Term__c;
    }

    /**
     * @description Updates expiration date based on policy term
     * @param policy Policy record to update
     */
    private static void updateExpirationDate(VRNA__Policy__c policy) {
        policy.VRNA__Expiration_Date__c = calculateExpirationDate(
            policy.VRNA__Effective_Date__c,
            policy.Policy_Term__c
        );
    }

    /**
     * @description Sets Prior Policy Expiration Date to the old Expiration Date value
     * @param policies List of Policy records where Expiration Date changed
     * @param oldPoliciesMap Map of old Policy records by ID
     */
    private static void processPriorExpirationDateUpdates(
        List<VRNA__Policy__c> policies,
        Map<Id, VRNA__Policy__c> oldPoliciesMap
    ) {
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldPoliciesMap?.get(policy.Id);
            if (oldPolicy != null && oldPolicy.VRNA__Expiration_Date__c != null) {
                policy.VRNA__Prior_Policy_Expiration_Date__c = oldPolicy.VRNA__Expiration_Date__c;
            }
        }
    }

    /**
     * @description Processes Commission Status updates for late submissions
     * @param policies List of Policy records
     */
    private static void processCommissionStatusUpdates(List<VRNA__Policy__c> policies) {
        for (VRNA__Policy__c policy : policies) {
            if (isLateSubmission(policy)) {
                policy.Commission_Status__c = 'Exempt';
            }
        }
    }

    /**
     * @description Checks if policy is a late submission
     * @param policy Policy record to check
     * @return True if submission is late
     */
    private static Boolean isLateSubmission(VRNA__Policy__c policy) {
        return policy.Days_Between_Bind_Submit__c > LATE_SUBMISSION_THRESHOLD && !isMidTermOrRenewalAOR(policy);
    }

    /**
     * @description Checks if policy is Mid-Term or Renewal AOR
     * @param policy Policy record to check
     * @return True if Mid-Term or Renewal AOR
     */
    private static Boolean isMidTermOrRenewalAOR(VRNA__Policy__c policy) {
        return policy.Agent_of_Record__c == 'Mid-Term AOR' || policy.Agent_of_Record__c == 'Renewal AOR';
    }

    /**
     * @description Calculates expiration date based on effective date and policy term
     * @param effectiveDate The effective date of the policy
     * @param policyTerm The policy term (3, 6, 9, 12, 18, Other)
     * @return The calculated expiration date
     */
    private static Date calculateExpirationDate(Date effectiveDate, String policyTerm) {
        if (effectiveDate == null) {
            return null;
        }

        Integer monthsToAdd = String.isBlank(policyTerm) || policyTerm == OTHER_POLICY_TERM
            ? DEFAULT_POLICY_TERM_MONTHS
            : Integer.valueOf(policyTerm);

        return effectiveDate.addMonths(monthsToAdd);
    }

    /**
     * @description Normalizes Carrier Non-Renewal fields on every new policy insert.
     *  - Forces Carrier_Non_Renewal__c = false: blocks UI Clone, Apex `policy.clone()`,
     *    bulk imports, etc. from leaking a true value. Boolean must only become true
     *    via Create_Non_Renewal_Followup_Task_for_AM flow on a real Non-Renewal PCH.
     *  - Forces Previous_Term_Carrier_Non_Renewed__c = false for the same clone-leak
     *    reason, then conditionally sets it back to true at insert when the prior
     *    expired policy has Carrier_Non_Renewal__c = true. Real-time per spec.
     *
     * @param newPolicies Trigger.new from VRNA__Policy__c before-insert
     */
    public static void resetCarrierNonRenewalOnInsert(List<SObject> newPolicies) {
        if (newPolicies == null || newPolicies.isEmpty()) {
            return;
        }

        Set<Id> priorIds = new Set<Id>();
        for (SObject so : newPolicies) {
            VRNA__Policy__c p = (VRNA__Policy__c) so;
            // Force-reset both flags to block clone leak. Carrier_Non_Renewal__c is only
            // legitimately set by the Create_Non_Renewal_Followup_Task_for_AM flow on a real
            // PCH; Previous_Term_Carrier_Non_Renewed__c is only legitimately set by the
            // conditional block below when the prior has Carrier_Non_Renewal__c = true.
            p.Carrier_Non_Renewal__c = false;
            p.Previous_Term_Carrier_Non_Renewed__c = false;
            if (p.VRNA__Prior_Expired_Policy__c != null) {
                priorIds.add(p.VRNA__Prior_Expired_Policy__c);
            }
        }
        if (priorIds.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Policy__c> priors = new Map<Id, VRNA__Policy__c>(
            [
                SELECT Id, Carrier_Non_Renewal__c
                FROM VRNA__Policy__c
                WHERE Id IN :priorIds
            ]
        );
        for (SObject so : newPolicies) {
            VRNA__Policy__c p = (VRNA__Policy__c) so;
            if (p.VRNA__Prior_Expired_Policy__c == null) {
                continue;
            }
            VRNA__Policy__c prior = priors.get(p.VRNA__Prior_Expired_Policy__c);
            if (prior != null && prior.Carrier_Non_Renewal__c == true) {
                p.Previous_Term_Carrier_Non_Renewed__c = true;
            }
        }
    }
}
