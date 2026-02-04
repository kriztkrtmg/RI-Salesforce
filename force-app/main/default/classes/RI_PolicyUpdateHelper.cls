/**
 * @description Helper class for policy risk flagging
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_PolicyUpdateHelper {
    /**
     * @description Default consent details HTML content for binding consent
     */
    public static final String DEFAULT_CONSENT_DETAILS =
        '<div style="padding-left: 10px;">\n' +
        '    <p style="margin: 5px 0;">(i) Billing has been completed.</p>\n' +
        '    <p style="margin: 5px 0;">(ii) Minimum Earned Premium (25%) requirement has been met.</p>\n' +
        '    <p style="margin: 5px 0;">(iii) All required documents (invoice, proof of payment, and finance agreement if applicable) have been uploaded and verified.</p>\n' +
        '</div>';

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
     * - Status 'Cancelled' or 'Flat Cancelled' -> set Lost Date to Cancellation Date
     * - Status 'Not Written (Not Sold)' -> set Lost Date to Expiration Date
     *
     * @param policies List of new or updated policies
     * @param oldMap Optional map of old policy values for comparison
     */
    public static void updatePolicyLostDate(VRNA__Policy__c[] policies, Map<Id, VRNA__Policy__c> oldMap) {
        if (policies == null || policies.isEmpty()) {
            return;
        }
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldMap != null ? oldMap.get(policy.Id) : null;
            if (oldMap == null || (oldPolicy != null && policy.VRNA__Status__c != oldPolicy.VRNA__Status__c)) {
                updatePolicyLostDate(policy);
            }
        }
    }

    /**
     * @description Updates the Lost_Date__c field based on policy status and business rules.
     *
     * Business Rules:
     * - Status 'Cancelled' or 'Flat Cancelled' -> set Lost Date to Cancellation Date
     * - Status 'Not Written (Not Sold)' -> set Lost Date to Expiration Date
     *
     * @param policy Policy to update
     */
    private static void updatePolicyLostDate(VRNA__Policy__c policy) {
        if (policy.VRNA__Status__c == 'Cancelled' || policy.VRNA__Status__c == 'Flat Cancelled') {
            policy.Lost_Date__c = policy.VRNA__Cancellation_Date__c;
        } else if (policy.VRNA__Status__c == 'Not Written (Not Sold)') {
            policy.Lost_Date__c = policy.VRNA__Expiration_Date__c;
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
}
