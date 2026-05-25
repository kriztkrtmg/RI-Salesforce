/**
 * @description       : Handles the proposed carriers and proposal policies.
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-15-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class RI_ProposedCarrier {
    public static String wonErrorMessage = 'This policy already has a Proposed Carrier with a Won status.';
    public static String proposalPolicyErrorMessage = 'At least one proposed carrier should be "Proposed to Insured" or "Won" or "Rejected by insured".';
    public static String blankIssuingCarrierErrorMessage = 'Issuing Carrier is required when status is set to "Won".';

    /**
     * @description Entrypoint method to route execution to the correct trigger handler based on Trigger context.
     * @param previous List of old records (only applicable in update triggers)
     * @param current List of new/current records
     */
    public static void execute(List<Proposed_Carrier__c> previous, List<Proposed_Carrier__c> current) {
        if (Trigger.isBefore) {
            if (Trigger.isInsert) {
                handleBeforeInsertOrUpdate(null, current);
            } else if (Trigger.isUpdate) {
                handleBeforeInsertOrUpdate(previous, current);
            }
        } else if (Trigger.isAfter && Trigger.isInsert) {
            updatePoliciesAlternativeQuotesObtained(current);
        } else if (Trigger.isAfter && Trigger.isDelete) {
            recomputeAlternativeQuotesAfterDelete(previous);
        }
    }

    /**
     * @description Flips Alternative_Quotes_Obtained__c to true on every parent Policy
     * referenced by the newly inserted Proposed_Carrier__c records. Policies whose flag
     * is already true are filtered out at query time to avoid unnecessary DML.
     *
     * @param newPC List of newly inserted Proposed Carrier records
     */
    private static void updatePoliciesAlternativeQuotesObtained(List<Proposed_Carrier__c> newPC) {
        Set<Id> policyIds = new Set<Id>();
        for (Proposed_Carrier__c pc : newPC) {
            if (pc.Policy__c != null) {
                policyIds.add(pc.Policy__c);
            }
        }
        if (policyIds.isEmpty()) {
            return;
        }
        if (
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.VRNA__Policy__c.isUpdateable() ||
            !Schema.sObjectType.VRNA__Policy__c.fields.Alternative_Quotes_Obtained__c.isUpdateable()
        ) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c policy : [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds AND Alternative_Quotes_Obtained__c = FALSE
        ]) {
            policy.Alternative_Quotes_Obtained__c = true;
            policiesToUpdate.add(policy);
        }
        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Resets Alternative_Quotes_Obtained__c to false on parent Policies that have
     * no remaining Proposed_Carrier__c records after deletion. Policies that still have at
     * least one Proposed Carrier are left alone (flag stays true).
     *
     * @param deletedPC List of deleted Proposed Carrier records (Trigger.old in after-delete)
     */
    private static void recomputeAlternativeQuotesAfterDelete(List<Proposed_Carrier__c> deletedPC) {
        Set<Id> policyIds = new Set<Id>();
        for (Proposed_Carrier__c pc : deletedPC) {
            if (pc.Policy__c != null) {
                policyIds.add(pc.Policy__c);
            }
        }
        if (policyIds.isEmpty()) {
            return;
        }
        if (
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.VRNA__Policy__c.isUpdateable() ||
            !Schema.sObjectType.VRNA__Policy__c.fields.Alternative_Quotes_Obtained__c.isUpdateable()
        ) {
            return;
        }

        Set<Id> policiesWithRemainingPC = new Set<Id>();
        for (AggregateResult ar : [
            SELECT Policy__c
            FROM Proposed_Carrier__c
            WHERE Policy__c IN :policyIds
            GROUP BY Policy__c
        ]) {
            policiesWithRemainingPC.add((Id) ar.get('Policy__c'));
        }

        Set<Id> policiesNeedingReset = new Set<Id>();
        for (Id policyId : policyIds) {
            if (!policiesWithRemainingPC.contains(policyId)) {
                policiesNeedingReset.add(policyId);
            }
        }
        if (policiesNeedingReset.isEmpty()) {
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c policy : [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Id IN :policiesNeedingReset AND Alternative_Quotes_Obtained__c = TRUE
        ]) {
            policy.Alternative_Quotes_Obtained__c = false;
            policiesToUpdate.add(policy);
        }
        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Handles the before insert or update of proposed carriers.
     *
     * @param history List of old records (only applicable in update triggers)
     * @param newPC List of new/current records
     */
    private static void handleBeforeInsertOrUpdate(List<Proposed_Carrier__c> history, List<Proposed_Carrier__c> newPC) {
        ProposedCarrierProcessor processor = new ProposedCarrierProcessor(history, newPC);
        processor.process();
    }

    private static void validateOneWonRecordPerPolicy(Set<Id> policyIdsToCheck, List<Proposed_Carrier__c> wonPC) {
        Set<Id> wonPolicyIds = new Set<Id>();
        if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return;
        }
        for (Proposed_Carrier__c existingWonPC : [
            SELECT Policy__c
            FROM Proposed_Carrier__c
            WHERE Policy__c IN :policyIdsToCheck AND Status__c = 'Won'
        ]) {
            wonPolicyIds.add(existingWonPC.Policy__c);
        }

        Map<Id, Proposed_Carrier__c> mapValuesToPolicy = new Map<Id, Proposed_Carrier__c>();
        for (Proposed_Carrier__c wpc : wonPC) {
            if (wonPolicyIds.contains(wpc.Policy__c)) {
                wpc.addError(wonErrorMessage);
            } else {
                mapValuesToPolicy.put(wpc.Policy__c, wpc);
            }
        }
        if (!mapValuesToPolicy.isEmpty()) {
            mapWonPCToPolicy(mapValuesToPolicy);
        }
    }

    private static void mapWonPCToPolicy(Map<Id, Proposed_Carrier__c> policiesWithWonPC) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        Set<String> policyRecordTypes = new Set<String>{
            'Prospective_PL',
            'Prospective_P_C',
            'Remarket_P_C',
            'Remarket_PL'
        };
        for (VRNA__Policy__c policy : [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Id IN :policiesWithWonPC.keySet() AND RecordType.DeveloperName IN :policyRecordTypes
        ]) {
            Proposed_Carrier__c wonPC = policiesWithWonPC.get(policy.Id);
            policy.VRNA__Billing_Company__c = wonPC.Billing_Company__c;
            policy.VRNA__Issuing_Carrier__c = wonPC.Carrier_Name__c;
            policy.VRNA__Initial_Premium_Amount__c = wonPC.Premium__c;
            policiesToUpdate.add(policy);
        }
        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Handles the proposal policy validation.
     *
     * @param newPolicies List of new policies
     * @param oldPolicyMap Map of old policies
     */
    public static void handleProposalPolicy(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
        /*
         	To update the policy into proposal stage,
    		there must be at least one proposed carrier whose status is either
    		"Proposed to Insured" or "Won" or "Rejected by Insured".
    		This is applicable for PL and CL policies but not for child policies.
    	*/
        if (!Schema.sObjectType.RecordType.isAccessible()) {
            return;
        }

        ProposalPolicyProcessor processor = new ProposalPolicyProcessor(newPolicies, oldPolicyMap);
        processor.process();
    }

    /**
     * @description Helper class that processes proposed carriers and manages their state transitions.
     * This class encapsulates the logic for handling proposed carriers to reduce the overall
     * cognitive complexity of the main class. It manages:
     * - Tracking policy IDs that need validation
     * - Processing carriers with "Won" status
     * - Validating carrier records
     * - Updating associated policies
     */
    private class ProposedCarrierProcessor {
        private List<Proposed_Carrier__c> newPC;
        private Map<Id, Proposed_Carrier__c> oldPCMap;
        private Set<Id> policyIdsToCheck;
        private List<Proposed_Carrier__c> wonPC;
        private Map<Id, Proposed_Carrier__c> mapValuesToUpdatePolicy;

        /**
         * @description Constructor for ProposedCarrierProcessor.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param newPC List of new/current records
         */
        public ProposedCarrierProcessor(List<Proposed_Carrier__c> history, List<Proposed_Carrier__c> newPC) {
            this.newPC = newPC;
            this.oldPCMap = history != null ? new Map<Id, Proposed_Carrier__c>(history) : null;
            this.policyIdsToCheck = new Set<Id>();
            this.wonPC = new List<Proposed_Carrier__c>();
            this.mapValuesToUpdatePolicy = new Map<Id, Proposed_Carrier__c>();
        }

        /**
         * @description Processes the proposed carriers.
         */
        public void process() {
            processProposedCarriers();
            validateWonRecords();
            updatePolicies();
        }

        /**
         * @description Processes the proposed carriers.
         * It checks if the proposed carrier is a "Won" status and if so, it adds it to the wonPC list.
         * If the proposed carrier is a "Won" status with changes, it adds it to the mapValuesToUpdatePolicy map.
         */
        private void processProposedCarriers() {
            for (Proposed_Carrier__c pc : newPC) {
                if (isWonProposedCarrier(pc)) {
                    processWonProposedCarrier(pc);
                }
            }
        }

        private Boolean isWonProposedCarrier(Proposed_Carrier__c pc) {
            return pc.Policy__c != null && pc.Status__c == 'Won';
        }

        private void processWonProposedCarrier(Proposed_Carrier__c pc) {
            // Validate that Issuing Carrier is not blank when status is Won
            if (String.isBlank(pc.Carrier_Name__c)) {
                pc.addError(blankIssuingCarrierErrorMessage);
                return;
            }

            if (isNewWonStatus(pc)) {
                addToWonRecords(pc);
            } else if (hasCarrierChanges(pc)) {
                addToUpdatePolicy(pc);
            }
        }

        private Boolean isNewWonStatus(Proposed_Carrier__c pc) {
            return oldPCMap == null || pc.Status__c != oldPCMap.get(pc.Id)?.Status__c;
        }

        /**
         * @description Checks if the proposed carrier has changes.
         * It checks if the proposed carrier has changes in the carrier name, premium, or billing company.
         * @param pc Proposed carrier
         * @return Boolean
         */
        private Boolean hasCarrierChanges(Proposed_Carrier__c pc) {
            if (oldPCMap == null) {
                return false;
            }
            Proposed_Carrier__c oldPC = oldPCMap.get(pc.Id);
            if (oldPC == null || pc.Status__c != oldPC.Status__c) {
                return false;
            }
            return pc.Carrier_Name__c != oldPC.Carrier_Name__c ||
                pc.Premium__c != oldPC.Premium__c ||
                pc.Billing_Company__c != oldPC.Billing_Company__c;
        }

        private void addToWonRecords(Proposed_Carrier__c pc) {
            policyIdsToCheck.add(pc.Policy__c);
            wonPC.add(pc);
        }

        private void addToUpdatePolicy(Proposed_Carrier__c pc) {
            mapValuesToUpdatePolicy.put(pc.Policy__c, pc);
        }

        private void validateWonRecords() {
            if (!policyIdsToCheck.isEmpty()) {
                validateOneWonRecordPerPolicy(policyIdsToCheck, wonPC);
            }
        }

        private void updatePolicies() {
            if (!mapValuesToUpdatePolicy.isEmpty()) {
                mapWonPCToPolicy(mapValuesToUpdatePolicy);
            }
        }
    }

    /**
     * @description Helper class that processes proposal policies and manages their state transitions.
     * This class encapsulates the logic for handling proposal policies to reduce the overall
     * cognitive complexity of the main class. It manages:
     * - Tracking policy IDs that need validation
     * - Processing proposal policies
     * - Validating proposal policies
     */
    private with sharing class ProposalPolicyProcessor {
        private List<VRNA__Policy__c> newPolicies;
        private Map<Id, VRNA__Policy__c> oldPolicyMap;
        private Map<Id, String> recordTypeIdMap;
        private Set<Id> policyIdsToCheck;
        private List<VRNA__Policy__c> proposalPolicies;

        /**
         * @description Constructor for ProposalPolicyProcessor.
         *
         * @param newPolicies List of new policies
         * @param oldPolicyMap Map of old policies
         */
        public ProposalPolicyProcessor(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
            this.newPolicies = newPolicies;
            this.oldPolicyMap = oldPolicyMap;
            this.policyIdsToCheck = new Set<Id>();
            this.proposalPolicies = new List<VRNA__Policy__c>();
        }

        /**
         * @description Processes the proposal policies.
         */
        public void process() {
            buildRecordTypeMap();
            processProposalPolicies();
            // validateProposalPolicies();
        }

        /**
         * @description Builds the record type map.
         * It builds the record type map for the policy record types "Prospective_PL" and "Prospective_P_C".
         * Uses UTILS_RecordTypeCache to avoid repeated queries.
         */
        private void buildRecordTypeMap() {
            Set<String> policyRecordTypes = new Set<String>{
                'Prospective_PL',
                'Prospective_P_C',
                'Remarket_P_C',
                'Remarket_PL'
            };
            recordTypeIdMap = new Map<Id, String>();
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                return;
            }
            // Use cached record types instead of querying
            Map<Id, RecordType> allPolicyRecordTypes = UTILS_RecordTypeCache.getRecordTypesById('VRNA__Policy__c');
            for (Id rtId : allPolicyRecordTypes.keySet()) {
                RecordType rt = allPolicyRecordTypes.get(rtId);
                if (policyRecordTypes.contains(rt.DeveloperName)) {
                    recordTypeIdMap.put(rt.Id, rt.DeveloperName);
                }
            }
        }

        /**
         * @description Processes the proposal policies.
         * It processes the proposal policies and adds the policy to the proposalPolicies list if the status is changed to "Proposal".
         * It also adds the policy ID to the policyIdsToCheck set.
         */
        private void processProposalPolicies() {
            for (VRNA__Policy__c policy : newPolicies) {
                VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
                if (isProposalStatusChange(policy, oldPolicy)) {
                    policyIdsToCheck.add(policy.Id);
                    proposalPolicies.add(policy);
                }
            }
        }

        private Boolean isProposalStatusChange(VRNA__Policy__c policy, VRNA__Policy__c oldPolicy) {
            return policy.VRNA__Status__c != oldPolicy.VRNA__Status__c &&
                policy.VRNA__Status__c == 'Proposal' &&
                recordTypeIdMap.containsKey(policy.RecordTypeId);
        }

        // private void validateProposalPolicies() {
        //     if (policyIdsToCheck.isEmpty()) {
        //         return;
        //     }

        //     Set<Id> policiesValidForProposalStage = getValidProposalPolicies();
        //     addErrorsToInvalidPolicies(policiesValidForProposalStage);
        // }

        /**
         * @description Gets the valid proposal policies.
         * It gets the valid proposal policies from the proposed carriers.
         * It returns the policy IDs that have at least one proposed carrier with a "Won", "Proposed to Insured", or "Rejected by Insured" status.
         * @return Set<Id>
         */
        // private Set<Id> getValidProposalPolicies() {
        //     if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
        //         return new Set<Id>();
        //     }
        //     List<AggregateResult> results = [
        //         SELECT Policy__c
        //         FROM Proposed_Carrier__c
        //         WHERE
        //             Policy__c IN :policyIdsToCheck
        //             AND Status__c IN ('Won', 'Proposed to Insured', 'Rejected by Insured')
        //         GROUP BY Policy__c
        //     ];

        //     Set<Id> policiesValidForProposalStage = new Set<Id>();
        //     for (AggregateResult result : results) {
        //         policiesValidForProposalStage.add((Id) result.get('Policy__c'));
        //     }
        //     return policiesValidForProposalStage;
        // }

        // private void addErrorsToInvalidPolicies(Set<Id> policiesValidForProposalStage) {
        //     for (VRNA__Policy__c policy : proposalPolicies) {
        //         String developerName = recordTypeIdMap.get(policy.RecordTypeId);
        //         if (developerName != null && developerName.contains('Remarket')) {
        //             continue;
        //         }
        //         if (!policiesValidForProposalStage.contains(policy.Id)) {
        //             policy.addError(proposalPolicyErrorMessage);
        //         }
        //     }
        // }
    }
}
