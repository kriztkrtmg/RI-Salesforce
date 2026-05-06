/**
 * @description Helper class for service-related risk flagging. Computes Service_Related_Risks__c
 * values:
 *   - No_Endorsement_Or_Claim_This_Term — set when policy has no Finished/Pushed endorsement and no claim.
 *   - Endorsements_This_Term — set when an Endorsement PCH exists with effective date in the policy term.
 *     Once set, never removed (factual record of term activity).
 *   - Open_Service_Requests — set when policy has at least one Task with Status != 'Completed'
 *     and Service_Request_Type__c in OPEN_SERVICE_REQUEST_TYPES. Cleared when none remain open.
 */
public with sharing class RI_ServiceRelatedRiskFlaggingHelper {
    private static final String FLAG_NO_ENDORSEMENT_OR_CLAIM = 'No_Endorsement_Or_Claim_This_Term';
    private static final String FLAG_ENDORSEMENTS_THIS_TERM = 'Endorsements_This_Term';
    private static final String FLAG_OPEN_SERVICE_REQUESTS = 'Open_Service_Requests';

    /**
     * Service Request types that count as "open service requests" for the policy.
     * Excludes pure informational queries (Policy Related Query, Policy Payment Inquiry,
     * New Policy Inquiry, General Inquiry).
     */
    private static final Set<String> OPEN_SERVICE_REQUEST_TYPES = new Set<String>{
        'Cancellation',
        'Mortgagee Change',
        'Billing Inquiry',
        'Change Request',
        'Certificates',
        'Carrier Underwriting Memos',
        'Renewal Query',
        'Remarket Request',
        'Claim',
        'Beat the Premium',
        'Renewals Related',
        'Inspection Related',
        'ID Cards / Proof of Insurance',
        'Add / Remove Vehicles',
        'Add / Remove Drivers',
        'Scheduled a call',
        'Quote Accepted'
    };

    /**
     * @description Processes service-related risk flags for a list of policies.
     * @param scope List of policies to evaluate. Must include VRNA__Effective_Date__c,
     *              VRNA__Expiration_Date__c, Service_Related_Risks__c.
     * @param policiesToUpdate Map of policies pending update — mutated in place.
     * @return The same map for fluent chaining.
     */
    public static Map<Id, VRNA__Policy__c> processServiceRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        if (scope == null || scope.isEmpty()) {
            return policiesToUpdate;
        }

        Set<Id> policiesWithFinishedEndorsement = fetchPoliciesWithFinishedEndorsement(scope);
        Set<Id> policiesWithClaim = fetchPoliciesWithClaim(scope);
        Set<Id> policiesWithEndorsementThisTerm = fetchPoliciesWithEndorsementThisTerm(scope);
        Set<Id> policiesWithOpenServiceRequest = fetchPoliciesWithOpenServiceRequest(scope);

        for (VRNA__Policy__c policy : scope) {
            Boolean hasFinishedEndorsement = policiesWithFinishedEndorsement.contains(policy.Id);
            Boolean hasClaim = policiesWithClaim.contains(policy.Id);
            Boolean hasEndorsementThisTerm = policiesWithEndorsementThisTerm.contains(policy.Id);
            Boolean hasOpenServiceRequest = policiesWithOpenServiceRequest.contains(policy.Id);

            Set<String> newFlags = evaluateFlags(
                policy,
                hasFinishedEndorsement,
                hasClaim,
                hasEndorsementThisTerm,
                hasOpenServiceRequest
            );
            String existingFlags = policy.Service_Related_Risks__c;

            if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
                List<String> sorted = new List<String>(newFlags);
                sorted.sort();
                VRNA__Policy__c updated = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(policy.Id, policiesToUpdate);
                updated.Service_Related_Risks__c = String.join(sorted, ';');
            }
        }

        return policiesToUpdate;
    }

    @TestVisible
    private static Set<String> evaluateFlags(
        VRNA__Policy__c policy,
        Boolean hasFinishedEndorsement,
        Boolean hasClaim,
        Boolean hasEndorsementThisTerm,
        Boolean hasOpenServiceRequest
    ) {
        Set<String> flags = new Set<String>();
        if (policy == null) {
            return flags;
        }

        if (!String.isBlank(policy.Service_Related_Risks__c)) {
            flags.addAll(policy.Service_Related_Risks__c.split(';'));
        }

        if (!hasFinishedEndorsement && !hasClaim) {
            flags.add(FLAG_NO_ENDORSEMENT_OR_CLAIM);
        } else {
            flags.remove(FLAG_NO_ENDORSEMENT_OR_CLAIM);
        }

        // Endorsements_This_Term — set when present, never removed (factual record of term activity)
        if (hasEndorsementThisTerm) {
            flags.add(FLAG_ENDORSEMENTS_THIS_TERM);
        }

        // Open_Service_Requests — set when at least one open SR Task exists; cleared otherwise
        if (hasOpenServiceRequest) {
            flags.add(FLAG_OPEN_SERVICE_REQUESTS);
        } else {
            flags.remove(FLAG_OPEN_SERVICE_REQUESTS);
        }

        return flags;
    }

    private static Set<Id> fetchPoliciesWithFinishedEndorsement(List<VRNA__Policy__c> scope) {
        Set<Id> result = new Set<Id>();
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return result;
        }

        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(scope).keySet();
        for (VRNA__Change_Request_Endorsement__c pch : [
            SELECT VRNA__Policy__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE
                VRNA__Policy__c IN :policyIds
                AND VRNA__Type__c = 'Endorsement'
                AND VRNA__Status__c = 'Finished'
                AND VRNA__Is_Pushed__c = TRUE
        ]) {
            result.add(pch.VRNA__Policy__c);
        }

        return result;
    }

    /**
     * @description Returns IDs of policies that have an Endorsement PCH whose
     * VRNA__Endorsement_Effective_Date__c falls within the policy's effective and
     * expiration dates. Drives the Endorsements_This_Term flag.
     */
    private static Set<Id> fetchPoliciesWithEndorsementThisTerm(List<VRNA__Policy__c> scope) {
        Set<Id> result = new Set<Id>();
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return result;
        }

        Map<Id, VRNA__Policy__c> policyById = new Map<Id, VRNA__Policy__c>(scope);
        Set<Id> policyIds = policyById.keySet();

        for (VRNA__Change_Request_Endorsement__c pch : [
            SELECT VRNA__Policy__c, VRNA__Endorsement_Effective_Date__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE
                VRNA__Policy__c IN :policyIds
                AND VRNA__Type__c = 'Endorsement'
                AND VRNA__Endorsement_Effective_Date__c != NULL
        ]) {
            VRNA__Policy__c policy = policyById.get(pch.VRNA__Policy__c);
            if (policy == null || policy.VRNA__Effective_Date__c == null || policy.VRNA__Expiration_Date__c == null) {
                continue;
            }
            Date pchDate = pch.VRNA__Endorsement_Effective_Date__c;
            if (pchDate >= policy.VRNA__Effective_Date__c && pchDate <= policy.VRNA__Expiration_Date__c) {
                result.add(pch.VRNA__Policy__c);
            }
        }

        return result;
    }

    /**
     * @description Returns IDs of policies that have at least one open
     * (Status != 'Completed') Task whose Service_Request_Type__c is one of the
     * actionable service-request types. WhatId must point to the policy.
     * Drives the Open_Service_Requests flag.
     */
    private static Set<Id> fetchPoliciesWithOpenServiceRequest(List<VRNA__Policy__c> scope) {
        Set<Id> result = new Set<Id>();
        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(scope).keySet();
        if (policyIds.isEmpty()) {
            return result;
        }

        for (Task t : [
            SELECT WhatId
            FROM Task
            WHERE
                WhatId IN :policyIds
                AND Status != 'Completed'
                AND Service_Request_Type__c IN :OPEN_SERVICE_REQUEST_TYPES
        ]) {
            if (t.WhatId != null) {
                result.add(t.WhatId);
            }
        }

        return result;
    }

    /**
     * @description Returns IDs of policies that have any related claim. Each policy
     * term is a distinct VRNA__Policy__c record, so claims linked to a policy are
     * inherently this-term — no date filter required.
     */
    private static Set<Id> fetchPoliciesWithClaim(List<VRNA__Policy__c> scope) {
        Set<Id> result = new Set<Id>();
        if (!Schema.sObjectType.VRNA__Claims__c.isAccessible()) {
            return result;
        }

        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(scope).keySet();
        for (VRNA__Claims__c claim : [
            SELECT VRNA__Policy__c
            FROM VRNA__Claims__c
            WHERE VRNA__Policy__c IN :policyIds
        ]) {
            result.add(claim.VRNA__Policy__c);
        }

        return result;
    }
}
