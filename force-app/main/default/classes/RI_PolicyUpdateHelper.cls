/**
 * @description Helper class for policy risk flagging
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_PolicyUpdateHelper {
    /**
     * @description Default consent details HTML content for binding consent
     */
    public static final String DEFAULT_CONSENT_DETAILS = '<ol><li>Billing has been completed.</li><li>Minimum Earned Premium (25%) requirement has been met.</li><li>All required documents (invoice, proof of payment, and finance agreement if applicable) have been uploaded and verified.</li></ol>';

    private static final Set<Id> PROSPECTIVE_RECORD_TYPE_IDS = buildProspectiveRecordTypeIds();

    private static Set<Id> buildProspectiveRecordTypeIds() {
        Set<Id> ids = new Set<Id>();
        for (
            Schema.RecordTypeInfo rti : Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().values()
        ) {
            if (rti.getDeveloperName().startsWithIgnoreCase('Prospective')) {
                ids.add(rti.getRecordTypeId());
            }
        }
        return ids;
    }

    /**
     * @description Links child policies to their parent package policies based on relation ID.
     *
     * @param policyListNew List of newly inserted policies
     */
    public static void updateParentPackageIdOnChildPolicies(VRNA__Policy__c[] policyListNew) {
        List<String> uniqueIds = new List<String>();
        Map<String, Id> parentPackageMap = new Map<String, Id>();
        for (VRNA__Policy__c policy : policyListNew) {
            if (policy.Parent_Child_Relation_Id__c != null && policy.VRNA__Package_Type__c == 'Package LOB') {
                uniqueIds.add(policy.Parent_Child_Relation_Id__c);
            }
        }
        if (!uniqueIds.isEmpty()) {
            List<VRNA__Policy__c> parentPackage = new List<VRNA__Policy__c>();
            if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                parentPackage = [
                    SELECT Id, Parent_Child_Relation_Id__c
                    FROM VRNA__Policy__c
                    WHERE
                        VRNA__LOBs_Parent_Policy__c = NULL
                        AND VRNA__Package_Type__c = 'Package Parent'
                        AND Parent_Child_Relation_Id__c IN :uniqueIds
                ];
            }

            for (VRNA__Policy__c parent : parentPackage) {
                parentPackageMap.put(parent.Parent_Child_Relation_Id__c, parent.Id);
            }
            for (VRNA__Policy__c policy : policyListNew) {
                if (parentPackageMap.containsKey(policy.Parent_Child_Relation_Id__c)) {
                    policy.VRNA__LOBs_Parent_Policy__c = parentPackageMap.get(policy.Parent_Child_Relation_Id__c);
                }
            }
        }
    }

    /**
     * @description Updates the Lost_Date__c field based on policy status and business rules.
     *
     * Business Rules:
     * - Status 'Cancelled' or 'Flat Cancelled' -> Lost Date = Cancellation Date; clear Lost Date only when superseded by a policy whose Record Type Name contains 'Written' (case-insensitive). Otherwise keep/set cancellation date.
     * - Status 'Not Written (Not Sold)' after same-record Cancelled/Flat Cancelled (e.g. Written cancelled + Mark as Lost / winback) -> Lost Date = this policy's Cancellation Date (takes precedence over Prior Expired so superseded written policies are not driven by prior term end)
     * - Status 'Not Written (Not Sold)' with Prior Expired -> Lost Date = prior's cancellation date when prior is Cancelled/Flat Cancelled; otherwise prior expiration (active/expiring term)
     * - Status 'Not Written (Not Sold)' with no Prior Expired but a Cancelled/Flat Cancelled initial policy has VRNA__Superseded_By__c = this policy (remarket shell) -> Lost Date = that initial policy's cancellation date (or expiration fallback via same resolver)
     * - Status 'Not Written (Not Sold)' otherwise -> Lost Date = this policy's expiration (NWNS does not clear Lost Date based on Superseded_By — only cancelled policies use that for removal)
     * - Any other status (e.g. reinstated New/Renewal) -> clear Lost Date
     *
     * @param policies List of new or updated policies
     * @param oldMap Optional map of old policy values for comparison
     */
    public static void updatePolicyLostDate(VRNA__Policy__c[] policies, Map<Id, VRNA__Policy__c> oldMap) {
        if (policies == null || policies.isEmpty()) {
            return;
        }

        Set<Id> priorPolicyIds = new Set<Id>();
        Set<Id> supersedingPolicyIds = new Set<Id>();
        Set<Id> nwmsShellIdsForReverseSupersedeLookup = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (!shouldRecalculateLostDate(policy, oldMap)) {
                continue;
            }
            if (policy.VRNA__Status__c == 'Not Written (Not Sold)' && policy.VRNA__Prior_Expired_Policy__c != null) {
                priorPolicyIds.add(policy.VRNA__Prior_Expired_Policy__c);
            }
            if (policy.VRNA__Status__c == 'Not Written (Not Sold)' && policy.VRNA__Prior_Expired_Policy__c == null) {
                nwmsShellIdsForReverseSupersedeLookup.add(policy.Id);
            }
            if (
                (policy.VRNA__Status__c == 'Cancelled' || policy.VRNA__Status__c == 'Flat Cancelled') &&
                policy.VRNA__Superseded_By__c != null
            ) {
                supersedingPolicyIds.add(policy.VRNA__Superseded_By__c);
            }
        }

        Map<Id, Date> priorLostDateFromPriorPolicyById = new Map<Id, Date>();
        if (!priorPolicyIds.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            for (VRNA__Policy__c prior : [
                SELECT Id, VRNA__Expiration_Date__c, VRNA__Status__c, VRNA__Cancellation_Date__c
                FROM VRNA__Policy__c
                WHERE Id IN :priorPolicyIds
            ]) {
                priorLostDateFromPriorPolicyById.put(prior.Id, resolveLostDateFromPriorPolicyForRemarket(prior));
            }
        }

        Set<Id> supersedingWrittenRecordTypeIds = buildSupersedingIdsWithWrittenRecordTypeName(supersedingPolicyIds);

        Map<Id, Date> lostDateByShellIdFromCancelledInitial = buildLostDateFromCancelledInitialSupersedingShell(
            nwmsShellIdsForReverseSupersedeLookup
        );

        for (VRNA__Policy__c policy : policies) {
            if (shouldRecalculateLostDate(policy, oldMap)) {
                VRNA__Policy__c oldPolicy = oldMap != null ? oldMap.get(policy.Id) : null;
                applyLostDateForStatus(
                    policy,
                    priorLostDateFromPriorPolicyById,
                    oldPolicy,
                    supersedingWrittenRecordTypeIds,
                    lostDateByShellIdFromCancelledInitial
                );
            }
        }
    }

    /**
     * @description Initial policy Cancelled/Flat Cancelled with VRNA__Superseded_By__c -> NWNS shell: lost date from that initial (cancellation when set).
     */
    private static Map<Id, Date> buildLostDateFromCancelledInitialSupersedingShell(Set<Id> nwmsShellIds) {
        Map<Id, Date> result = new Map<Id, Date>();
        if (nwmsShellIds == null || nwmsShellIds.isEmpty()) {
            return result;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return result;
        }
        for (VRNA__Policy__c initial : [
            SELECT Id, VRNA__Superseded_By__c, VRNA__Status__c, VRNA__Cancellation_Date__c, VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE
                VRNA__Superseded_By__c IN :nwmsShellIds
                AND (VRNA__Status__c = 'Cancelled'
                OR VRNA__Status__c = 'Flat Cancelled')
        ]) {
            if (initial.VRNA__Superseded_By__c == null) {
                continue;
            }
            Date lostDate = resolveLostDateFromPriorPolicyForRemarket(initial);
            if (lostDate != null) {
                result.put(initial.VRNA__Superseded_By__c, lostDate);
            }
        }
        return result;
    }

    /**
     * @description For NWNS remarket shells linked to a prior policy: use prior cancellation date when prior is lost via cancel; else prior term end (expiration).
     */
    private static Date resolveLostDateFromPriorPolicyForRemarket(VRNA__Policy__c prior) {
        if (prior == null) {
            return null;
        }
        if (prior.VRNA__Status__c == 'Cancelled' || prior.VRNA__Status__c == 'Flat Cancelled') {
            if (prior.VRNA__Cancellation_Date__c != null) {
                return prior.VRNA__Cancellation_Date__c;
            }
        }
        return prior.VRNA__Expiration_Date__c;
    }

    /**
     * @description Ids of superseding policies whose RecordType.Name contains 'Written' (case-insensitive)
     */
    private static Set<Id> buildSupersedingIdsWithWrittenRecordTypeName(Set<Id> supersedingPolicyIds) {
        Set<Id> result = new Set<Id>();
        if (supersedingPolicyIds == null || supersedingPolicyIds.isEmpty()) {
            return result;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return result;
        }
        for (VRNA__Policy__c superseding : [
            SELECT Id, RecordType.Name
            FROM VRNA__Policy__c
            WHERE Id IN :supersedingPolicyIds
        ]) {
            if (
                String.isNotBlank(superseding.RecordType.Name) &&
                superseding.RecordType.Name.containsIgnoreCase('Written')
            ) {
                result.add(superseding.Id);
            }
        }
        return result;
    }

    /**
     * @description True when Lost Date should be recalculated (insert, status change, or supersede link change)
     */
    private static Boolean shouldRecalculateLostDate(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> oldMap) {
        if (oldMap == null) {
            return true;
        }
        VRNA__Policy__c oldPolicy = oldMap.get(policy.Id);
        if (oldPolicy == null) {
            return true;
        }
        return policy.VRNA__Status__c != oldPolicy.VRNA__Status__c ||
            policy.VRNA__Superseded_By__c != oldPolicy.VRNA__Superseded_By__c;
    }

    /**
     * @description Sets Lost_Date__c from cancellation, prior policy (cancel date or term end), or current policy expiration
     * @param oldPolicy Prior version of the policy on update; null on insert
     */
    private static void applyLostDateForStatus(
        VRNA__Policy__c policy,
        Map<Id, Date> priorLostDateFromPriorPolicyById,
        VRNA__Policy__c oldPolicy,
        Set<Id> supersedingWrittenRecordTypeIds,
        Map<Id, Date> lostDateByShellIdFromCancelledInitial
    ) {
        if (policy.VRNA__Status__c == 'Cancelled' || policy.VRNA__Status__c == 'Flat Cancelled') {
            if (
                policy.VRNA__Superseded_By__c != null &&
                supersedingWrittenRecordTypeIds != null &&
                supersedingWrittenRecordTypeIds.contains(policy.VRNA__Superseded_By__c)
            ) {
                policy.Lost_Date__c = null;
            } else if (policy.VRNA__Status__c == 'Flat Cancelled' && policy.VRNA__Prior_Expired_Policy__c == null) {
                // NB Flat Cancelled (no prior term) — policy never effectively existed, so no Lost Date
                policy.Lost_Date__c = null;
            } else {
                policy.Lost_Date__c = policy.VRNA__Cancellation_Date__c;
            }
        } else if (policy.VRNA__Status__c == 'Not Written (Not Sold)') {
            if (
                oldPolicy != null &&
                (oldPolicy.VRNA__Status__c == 'Cancelled' ||
                oldPolicy.VRNA__Status__c == 'Flat Cancelled') &&
                policy.VRNA__Cancellation_Date__c != null
            ) {
                policy.Lost_Date__c = policy.VRNA__Cancellation_Date__c;
            } else if (
                policy.VRNA__Prior_Expired_Policy__c != null &&
                priorLostDateFromPriorPolicyById.containsKey(policy.VRNA__Prior_Expired_Policy__c)
            ) {
                policy.Lost_Date__c = priorLostDateFromPriorPolicyById.get(policy.VRNA__Prior_Expired_Policy__c);
            } else if (
                policy.VRNA__Prior_Expired_Policy__c == null &&
                lostDateByShellIdFromCancelledInitial != null &&
                lostDateByShellIdFromCancelledInitial.containsKey(policy.Id)
            ) {
                policy.Lost_Date__c = lostDateByShellIdFromCancelledInitial.get(policy.Id);
            } else if (PROSPECTIVE_RECORD_TYPE_IDS.contains(policy.RecordTypeId)) {
                policy.Lost_Date__c = null;
            } else {
                policy.Lost_Date__c = policy.VRNA__Expiration_Date__c;
            }
        } else {
            policy.Lost_Date__c = null;
        }
    }

    /**
     * @description When a policy's record type changes to Written (Written Sold), clears Lost_Date__c
     * on the Prior Expired Policy if one exists.
     *
     * @param policies List of updated policies
     * @param oldMap Map of old policy values for comparison
     */
    public static void clearLostDateOnPriorPolicyForWritten(
        VRNA__Policy__c[] policies,
        Map<Id, VRNA__Policy__c> oldMap
    ) {
        if (policies == null || policies.isEmpty() || oldMap == null) {
            return;
        }

        Map<Id, RecordTypeInfo> recordTypeInfosById = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosById();

        Set<Id> priorPolicyIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldMap.get(policy.Id);
            if (
                policy.RecordTypeId != oldPolicy.RecordTypeId &&
                policy.VRNA__Prior_Expired_Policy__c != null &&
                recordTypeInfosById.containsKey(policy.RecordTypeId) &&
                recordTypeInfosById.get(policy.RecordTypeId).getDeveloperName().containsIgnoreCase('Written')
            ) {
                priorPolicyIds.add(policy.VRNA__Prior_Expired_Policy__c);
            }
        }

        if (priorPolicyIds.isEmpty()) {
            return;
        }

        List<VRNA__Policy__c> priorPoliciesToUpdate = new List<VRNA__Policy__c>();
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            for (VRNA__Policy__c prior : [
                SELECT Id, Lost_Date__c
                FROM VRNA__Policy__c
                WHERE Id IN :priorPolicyIds AND Lost_Date__c != NULL
            ]) {
                prior.Lost_Date__c = null;
                priorPoliciesToUpdate.add(prior);
            }
        }

        if (!priorPoliciesToUpdate.isEmpty()) {
            update priorPoliciesToUpdate;
        }
    }

    /**
     * @description When a remarket shell is marked as Not Written (Not Sold), clears Lost_Date__c
     * on the original cancelled policy that has VRNA__Superseded_By__c pointing to this shell.
     * Prevents duplicate Lost Date entries across the original and superseded policies.
     *
     * @param policies List of updated policies
     * @param oldMap Map of old policy values for comparison
     */
    public static void clearLostDateOnCancelledPolicyForNWNS(
        VRNA__Policy__c[] policies,
        Map<Id, VRNA__Policy__c> oldMap
    ) {
        if (policies == null || policies.isEmpty() || oldMap == null) {
            return;
        }

        Set<Id> nwnsShellIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldMap.get(policy.Id);
            if (
                policy.VRNA__Status__c == 'Not Written (Not Sold)' &&
                oldPolicy.VRNA__Status__c != 'Not Written (Not Sold)'
            ) {
                nwnsShellIds.add(policy.Id);
            }
        }

        if (nwnsShellIds.isEmpty()) {
            return;
        }

        List<VRNA__Policy__c> originalPoliciesToUpdate = new List<VRNA__Policy__c>();
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            for (VRNA__Policy__c original : [
                SELECT Id, Lost_Date__c
                FROM VRNA__Policy__c
                WHERE VRNA__Superseded_By__c IN :nwnsShellIds AND VRNA__Status__c = 'Cancelled' AND Lost_Date__c != NULL
            ]) {
                original.Lost_Date__c = null;
                originalPoliciesToUpdate.add(original);
            }
        }

        if (!originalPoliciesToUpdate.isEmpty()) {
            update originalPoliciesToUpdate;
        }
    }

    /**
     * @description When a superseding shell of Remarket record type transitions AWAY from
     * Not Written (Not Sold) to any other status, restores Lost_Date__c on the original
     * cancelled policy whose VRNA__Superseded_By__c points to this shell. Only restores
     * when Lost_Date__c is currently null (i.e. was previously cleared by the NWNS handler)
     * and the original policy has a non-null Cancellation_Date. Non-Remarket record types
     * are skipped — the rule is Remarket-specific.
     *
     * @param policies List of updated policies
     * @param oldMap Map of old policy values for comparison
     */
    public static void restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(
        VRNA__Policy__c[] policies,
        Map<Id, VRNA__Policy__c> oldMap
    ) {
        if (policies == null || policies.isEmpty() || oldMap == null) {
            return;
        }

        Map<Id, RecordTypeInfo> recordTypeInfosById = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosById();

        Set<Id> leftNWNSShellIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldMap.get(policy.Id);
            if (
                oldPolicy == null ||
                oldPolicy.VRNA__Status__c != 'Not Written (Not Sold)' ||
                policy.VRNA__Status__c == 'Not Written (Not Sold)'
            ) {
                continue;
            }
            if (
                policy.RecordTypeId != null &&
                recordTypeInfosById.containsKey(policy.RecordTypeId) &&
                recordTypeInfosById.get(policy.RecordTypeId).getDeveloperName().containsIgnoreCase('Remarket')
            ) {
                leftNWNSShellIds.add(policy.Id);
            }
        }

        if (leftNWNSShellIds.isEmpty()) {
            return;
        }

        List<VRNA__Policy__c> originalPoliciesToUpdate = new List<VRNA__Policy__c>();
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            for (VRNA__Policy__c original : [
                SELECT Id, Lost_Date__c, VRNA__Cancellation_Date__c
                FROM VRNA__Policy__c
                WHERE
                    VRNA__Superseded_By__c IN :leftNWNSShellIds
                    AND VRNA__Status__c = 'Cancelled'
                    AND Lost_Date__c = NULL
                    AND VRNA__Cancellation_Date__c != NULL
            ]) {
                original.Lost_Date__c = original.VRNA__Cancellation_Date__c;
                originalPoliciesToUpdate.add(original);
            }
        }

        if (!originalPoliciesToUpdate.isEmpty()) {
            update originalPoliciesToUpdate;
        }
    }

    /**
     * @description Updates the policy status to 'Flat Cancelled' if cancellation date is on or before effective date.
     *
     * @param policyListOld List of old policy records
     * @param policyListNew List of new policy records
     */
    public static void updatePolicyStatus(VRNA__Policy__c[] policyListOld, VRNA__Policy__c[] policyListNew) {
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>(policyListOld);
        for (VRNA__Policy__c policy : policyListNew) {
            if (
                (policy.VRNA__Cancellation_Date__c != oldPolicyMap.get(policy.Id).VRNA__Cancellation_Date__c ||
                policy.VRNA__Effective_Date__c != oldPolicyMap.get(policy.Id).VRNA__Effective_Date__c) &&
                policy.VRNA__Cancellation_Date__c != null &&
                policy.VRNA__Effective_Date__c != null &&
                policy.VRNA__Cancellation_Date__c <= policy.VRNA__Effective_Date__c
            ) {
                policy.VRNA__Status__c = 'Flat Cancelled';
            }
        }
    }

    /**
     * @description Fills the risk address based on the account address.
     *
     * @param policies List of policies to update
     */
    public static void updateRiskAddress(VRNA__Policy__c[] policies) {
        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            accountIds.add(policy.VRNA__Account__c);
        }
        List<Account> accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>(accountIds));
        Map<Id, Account> accountMap = new Map<Id, Account>(accounts);

        for (VRNA__Policy__c policy : policies) {
            Account account = accountMap.get(policy.VRNA__Account__c);
            if (account != null && policy.Risk_Address__c == null) {
                updateRiskAddress(policy, account);
            }
        }
    }

    /**
     * @description Updates the risk address based on the account address.
     *
     * @param policy Policy to update
     * @param account Account to update
     */
    private static void updateRiskAddress(VRNA__Policy__c policy, Account account) {
        if (String.isNotBlank(account.ShippingStreet) && policy.Risk_Address__Street__s == null) {
            policy.Risk_Address__Street__s = account.ShippingStreet;
        }
        if (String.isNotBlank(account.ShippingCity) && policy.Risk_Address__City__s == null) {
            policy.Risk_Address__City__s = account.ShippingCity;
        }
        if (String.isNotBlank(account.ShippingStateCode) && policy.Risk_Address__StateCode__s == null) {
            policy.Risk_Address__StateCode__s = account.ShippingStateCode;
        }
        if (String.isNotBlank(account.ShippingPostalCode) && policy.Risk_Address__PostalCode__s == null) {
            policy.Risk_Address__PostalCode__s = account.ShippingPostalCode;
        }
        if (String.isNotBlank(account.ShippingCountryCode) && policy.Risk_Address__CountryCode__s == null) {
            policy.Risk_Address__CountryCode__s = account.ShippingCountryCode;
        }
    }

    /**
     * @description Populates the Consent_Details__c field with default consent statements on policy insert.
     *
     * @param policies List of newly inserted policies
     */
    public static void populateConsentDetails(VRNA__Policy__c[] policies) {
        if (policies == null || policies.isEmpty()) {
            return;
        }

        for (VRNA__Policy__c policy : policies) {
            if (String.isBlank(policy.Consent_Details__c)) {
                policy.Consent_Details__c = DEFAULT_CONSENT_DETAILS;
            }
        }
    }

    /**
     * @description Bug #22: stamps Date_Moved_To_Quoting__c / Date_Moved_To_Pending__c
     *              when VRNA__Status__c transitions to 'Quoting' / 'Pending'. Overwrites
     *              on every transition so the field always reflects the most recent move.
     *              Mirrors the updatePolicyLostDate pattern; called from RI_Policy's
     *              BeforeInsert (oldMap=null) and BeforeUpdate (oldMap=Trigger.oldMap).
     * @param policies List of policy records being inserted/updated (in-memory mutation only).
     * @param oldMap   Trigger.oldMap on update; null on insert.
     */
    public static void updateMovedToDates(List<VRNA__Policy__c> policies, Map<Id, VRNA__Policy__c> oldMap) {
        if (policies == null || policies.isEmpty()) {
            return;
        }
        Date today = Date.today();
        for (VRNA__Policy__c policy : policies) {
            String prior = null;
            if (oldMap != null && policy.Id != null && oldMap.get(policy.Id) != null) {
                prior = oldMap.get(policy.Id).VRNA__Status__c;
            }
            String latest = policy.VRNA__Status__c;
            if (latest == prior) {
                continue;
            }
            if (latest == 'Quoting') {
                policy.Date_Moved_To_Quoting__c = today;
            } else if (latest == 'Pending') {
                policy.Date_Moved_To_Pending__c = today;
            }
        }
    }
}
