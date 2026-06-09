/**
 * Selector (data access layer) for Rating Master.
 * All Salesforce SOQL queries are centralized here.
 */
public with sharing class RI_RatingMasterSelector {
    // ── Field Sets ──

    private static final List<String> POLICY_FIELDS = new List<String>{
        'Id',
        'Name',
        'VRNA__Policy_Type__c',
        'VRNA__Policy_Issuing_State_picklist__c',
        'VRNA__Department__c'
    };

    private static final List<String> CARRIER_ATTRIBUTE_FIELDS = new List<String>{
        'Id',
        'Carrier__c',
        'Carrier__r.Name',
        'Carrier__r.Commission_Percentage__c',
        'Carrier__r.Carrier_Portal_URL__c',
        'Carrier__r.VRNA__Company_Logo_URL__c',
        'Quoting_Carrier_Code__c',
        'State__c',
        'Appointed_LOBs__c',
        'Rater_Available__c',
        'Commission_Percent__c',
        'Rating__c',
        'Promotions__c',
        'Tags__c',
        'Source__c'
    };

    // ── Policies ──

    public static List<VRNA__Policy__c> queryPolicies(List<String> policyIds) {
        return [
            SELECT
                Id,
                Name,
                VRNA__Policy_Type__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Department__c,
                Risk_Address__StateCode__s,
                VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ];
    }

    public static VRNA__Policy__c queryPolicy(String policyId) {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                Name,
                VRNA__Policy_Type__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Department__c,
                Risk_Address__StateCode__s
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        return policies.isEmpty() ? null : policies[0];
    }

    /**
     * Fetches a policy with address fields needed for the confirmation modal.
     * VRNA__Account__c is included so the confirmation can list existing Property__c
     * records on the account (HOME/FLOOD Property picker).
     */
    public static VRNA__Policy__c queryPolicyForConfirmation(String policyId) {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                Name,
                VRNA__Policy_Type__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Account__c,
                VRNA__Account__r.ShippingStreet,
                VRNA__Account__r.ShippingCity,
                VRNA__Account__r.ShippingState,
                VRNA__Account__r.ShippingPostalCode
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        return policies.isEmpty() ? null : policies[0];
    }

    /**
     * Active Flood policy on an account whose Risk Address matches the given street/city/state/postal.
     * Returns the most recently modified one (LIMIT 1) so callers can quickly decide whether a new
     * Flood policy needs to be inserted to pair with a Home quote.
     */
    public static VRNA__Policy__c queryFloodPolicyByAccountAndAddress(
        Id accountId,
        String street,
        String city,
        String state,
        String postalCode
    ) {
        List<VRNA__Policy__c> matches = [
            SELECT
                Id,
                Name,
                LastModifiedDate,
                VRNA__Policy_Type__c,
                VRNA__Status__c,
                VRNA__Account__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c = :accountId
                AND VRNA__Policy_Type__c = 'Flood'
                AND (NOT RecordType.DeveloperName LIKE '%Written%')
                AND Risk_Address__Street__s = :street
                AND Risk_Address__City__s = :city
                AND Risk_Address__StateCode__s = :state
                AND Risk_Address__PostalCode__s = :postalCode
            ORDER BY LastModifiedDate DESC
            LIMIT 1
        ];
        return matches.isEmpty() ? null : matches[0];
    }

    /**
     * For each Home policy in the input, returns all matching Flood Quote_Request__c records
     * whose paired Flood Policy shares the same account as a Home in the list.
     * The Quotes view uses this to render a separate Flood section per Home.
     */
    public static List<Quote_Request__c> queryFloodQuoteRequestsPairedWithHomes(List<Id> homePolicyIds) {
        if (homePolicyIds == null || homePolicyIds.isEmpty()) {
            return new List<Quote_Request__c>();
        }
        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c home : [SELECT VRNA__Account__c FROM VRNA__Policy__c WHERE Id IN :homePolicyIds]) {
            if (home.VRNA__Account__c != null) {
                accountIds.add(home.VRNA__Account__c);
            }
        }
        if (accountIds.isEmpty()) {
            return new List<Quote_Request__c>();
        }
        return [
            SELECT
                Id,
                Name,
                Policy__c,
                Policy__r.Name,
                Policy__r.VRNA__Account__c,
                Policy__r.VRNA__Policy_Type__c,
                Policy__r.Risk_Address__Street__s,
                Policy__r.Risk_Address__City__s,
                Policy__r.Risk_Address__StateCode__s,
                Policy__r.Risk_Address__PostalCode__s,
                Line_of_Business_Type__c,
                Status__c,
                Transaction_Id__c,
                Rating_Response__c,
                LastModifiedDate
            FROM Quote_Request__c
            WHERE
                Line_of_Business_Type__c = 'FLOOD'
                AND Policy__r.VRNA__Policy_Type__c = 'Flood'
                AND Policy__r.VRNA__Account__c IN :accountIds
            ORDER BY LastModifiedDate DESC
        ];
    }

    /**
     * Home Quote_Requests for the given policies (Policy + payload, newest first). Used to
     * read the stashed Flood selection (_floodCarrierCodes) when deciding whether to surface
     * a paired Flood card in the Quotes view — Flood is optional with Home.
     */
    public static List<Quote_Request__c> queryHomeQuoteRequestsForPolicies(List<Id> homePolicyIds) {
        if (homePolicyIds == null || homePolicyIds.isEmpty()) {
            return new List<Quote_Request__c>();
        }
        return [
            SELECT Policy__c, JSON_Payload__c
            FROM Quote_Request__c
            WHERE Policy__c IN :homePolicyIds AND Line_of_Business_Type__c = 'HOME'
            ORDER BY CreatedDate DESC
        ];
    }

    /**
     * Hydrates Home policies with the address + effective-date fields needed to either
     * match or create a paired Flood policy.
     */
    public static List<VRNA__Policy__c> queryPoliciesForFloodBundle(List<Id> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }
        return [
            SELECT
                Id,
                Name,
                VRNA__Policy_Type__c,
                VRNA__Account__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Primary_Producer__c,
                VRNA__Account_Manager__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s,
                Risk_Address_County__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ];
    }

    /**
     * Fetches multiple policies with Risk Address for the multi-policy
     * confirmation accordion. Only Risk Address is surfaced — Account Mailing
     * Address is not an option in that modal.
     */
    public static List<VRNA__Policy__c> queryPoliciesForMultiConfirmation(List<String> policyIds) {
        return [
            SELECT
                Id,
                Name,
                VRNA__Policy_Type__c,
                VRNA__Effective_Date__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s,
                Risk_Address_County__c,
                VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ];
    }

    // ── Carrier Attributes ──

    /**
     * Rater table: carriers in Phoenix AND with Rater_Available__c = true.
     * Quoting_Carrier_Code__c is filtered to only Phoenix-available carrier codes.
     */
    public static List<Carrier_Attribute__c> queryRaterCarriers(
        Set<String> phoenixCarrierCodes,
        String state,
        String policyType,
        String department
    ) {
        String deptFilter = '%' + String.escapeSingleQuotes(department) + '%';
        return [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Carrier_Portal_URL__c,
                Carrier__r.VRNA__Company_Logo_URL__c,
                Quoting_Carrier_Code__c,
                Commission_Percent__c,
                Rating__c,
                Promotions__c
            FROM Carrier_Attribute__c
            WHERE
                Rater_Available__c = TRUE
                AND Quoting_Carrier_Code__c IN :phoenixCarrierCodes
                AND State__c = :state
                AND Appointed_LOBs__c = :policyType
                AND Tags__c LIKE :deptFilter
                AND Source__c = 'Renegade'
                AND Carrier__r.Agent_Visibility__c = TRUE
                AND Rating__c != 'Not Accepting'
            ORDER BY Rating__c DESC
        ];
    }

    /**
     * Lightweight existence check: is there any Rater_Available__c=TRUE Carrier_Attribute__c
     * row matching this policy's scope? Used by ri_ratingMasterFlow to decide whether to
     * show the address-verification modal. If false, the agent can only see the explore
     * market — no quoting is possible, so the address modal serves no purpose.
     *
     * Intentionally does NOT consult Phoenix — pure SOQL keeps this off the critical path.
     * Worst case: returns true when Phoenix actually can't quote the carrier (the modal
     * shows for nothing). Never wrongly returns false (the user would lose the address
     * verification step they need).
     */
    public static Boolean hasAnyRaterCarrier(String state, String policyType, String department) {
        if (String.isBlank(state) || String.isBlank(policyType)) {
            return false;
        }
        String deptFilter = '%' + String.escapeSingleQuotes(department == null ? '' : department) + '%';
        List<Carrier_Attribute__c> rows = [
            SELECT Id
            FROM Carrier_Attribute__c
            WHERE
                Rater_Available__c = TRUE
                AND State__c = :state
                AND Appointed_LOBs__c = :policyType
                AND Tags__c LIKE :deptFilter
                AND Source__c = 'Renegade'
                AND Carrier__r.Agent_Visibility__c = TRUE
                AND Rating__c != 'Not Accepting'
            LIMIT 1
        ];
        return !rows.isEmpty();
    }

    /**
     * Rater-flagged carriers whose Quoting_Carrier_Code__c is NOT in the Phoenix-supported
     * set — i.e. rows that *would* belong in the rater table if Phoenix could quote them.
     * Service layer appends these to the explore list so the agent still sees the market
     * instead of having the carrier silently vanish from both tables.
     *
     * Empty phoenixCarrierCodes → every rater row falls through to explore (correct: no
     * Phoenix coverage at all for this state/LOB).
     */
    public static List<Carrier_Attribute__c> queryRaterCarriersNotInPhoenix(
        Set<String> phoenixCarrierCodes,
        String state,
        String policyType,
        String department
    ) {
        String deptFilter = '%' + String.escapeSingleQuotes(department) + '%';
        Set<String> codes = phoenixCarrierCodes == null ? new Set<String>() : phoenixCarrierCodes;
        return [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Carrier_Portal_URL__c,
                Carrier__r.VRNA__Company_Logo_URL__c,
                Quoting_Carrier_Code__c,
                Commission_Percent__c,
                Rating__c,
                Promotions__c
            FROM Carrier_Attribute__c
            WHERE
                Rater_Available__c = TRUE
                AND Quoting_Carrier_Code__c NOT IN :codes
                AND State__c = :state
                AND Appointed_LOBs__c = :policyType
                AND Tags__c LIKE :deptFilter
                AND Source__c = 'Renegade'
                AND Carrier__r.Agent_Visibility__c = TRUE
                AND Rating__c != 'Not Accepting'
            ORDER BY Rating__c DESC
        ];
    }

    /**
     * Explore market table: carriers with Rater_Available__c = false.
     * No Phoenix intersection needed.
     */
    public static List<Carrier_Attribute__c> queryExploreCarriers(String state, String policyType, String department) {
        String deptFilter = '%' + String.escapeSingleQuotes(department) + '%';
        return [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Carrier_Portal_URL__c,
                Carrier__r.VRNA__Company_Logo_URL__c,
                Quoting_Carrier_Code__c,
                Commission_Percent__c,
                Rating__c,
                Promotions__c
            FROM Carrier_Attribute__c
            WHERE
                Rater_Available__c = FALSE
                AND State__c = :state
                AND Appointed_LOBs__c = :policyType
                AND Tags__c LIKE :deptFilter
                AND Source__c = 'Renegade'
                AND Carrier__r.Agent_Visibility__c = TRUE
                AND Rating__c != 'Not Accepting'
            ORDER BY Rating__c DESC
        ];
    }

    // ── Credentials ──

    /**
     * Returns the set of carrier codes for which the current agent has active credentials.
     */
    public static Set<String> queryCredentialedCarrierCodes(String agentId, Set<String> carrierCodes) {
        Set<String> result = new Set<String>();
        for (Agent_Carrier_Credential__c cred : [
            SELECT Carrier_Code__c
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c IN :carrierCodes AND Is_Deleted__c = FALSE
        ]) {
            result.add(cred.Carrier_Code__c);
        }
        return result;
    }

    /**
     * Returns the Carrier_Credential_Management__mdt rows configured for the given carrier code.
     * Caller (RI_RMCredentialHelper.pickLabel) applies state+LOB priority + Is_Default__c fallback.
     */
    public static List<Carrier_Credential_Management__mdt> queryCredentialLabels(String carrierCode) {
        if (String.isBlank(carrierCode)) {
            return new List<Carrier_Credential_Management__mdt>();
        }
        return [
            SELECT
                Carrier_Code__c,
                Username_Label__c,
                Username_Tooltip__c,
                Password_Label__c,
                Password_Tooltip__c,
                SubCode_Label__c,
                SubCode_Tooltip__c,
                Applicable_States__c,
                Applicable_Policy_Types__c,
                Is_Default__c
            FROM Carrier_Credential_Management__mdt
            WHERE Carrier_Code__c = :carrierCode
        ];
    }

    /**
     * Returns active Agent_Carrier_Credential__c rows for the given (agent, state, policyType,
     * carriers) tuple, keyed by Carrier_Code__c. Used by RI_RMPayloadGenerator (and the Flood
     * submission build) to inject per-carrier credentials into the prism-next quote payload.
     *
     * Scopes identically to queryCredentialedCarrierCodes (the rater table's "Manage" button)
     * so the payload includes a credential exactly when the button says one exists:
     *   • a state-level record (State__c + Policy_Type__c match), OR
     *   • a default record (Is_Default__c = TRUE, saved for all states + all LOBs). A default
     *     record has null State__c / Policy_Type__c, so it must be matched on the flag —
     *     otherwise carriers covered only by a default credential (e.g. FOREMOST, CLEARCOVER,
     *     BRANCH, NATIONALGENERAL) get no agentCredential despite showing "Manage".
     *
     * ORDER BY Is_Default__c ASC so a state-level record wins over the default when both exist
     * for the same carrier (state-level takes priority); LastModifiedDate DESC breaks ties.
     */
    public static Map<String, Agent_Carrier_Credential__c> queryAgentCredentialsByCarrier(
        Id agentId,
        String state,
        String policyType,
        Set<String> carrierCodes
    ) {
        Map<String, Agent_Carrier_Credential__c> result = new Map<String, Agent_Carrier_Credential__c>();
        if (agentId == null || carrierCodes == null || carrierCodes.isEmpty()) {
            return result;
        }
        for (Agent_Carrier_Credential__c row : [
            SELECT Id, Carrier_Code__c, Username__c, Password__c, Sub_Code__c, Is_Default__c, LastModifiedDate
            FROM Agent_Carrier_Credential__c
            WHERE
                Agent__c = :agentId
                AND Carrier_Code__c IN :carrierCodes
                AND Is_Deleted__c = FALSE
                AND (Is_Default__c = TRUE
                OR (State__c = :state
                AND Policy_Type__c = :policyType))
            ORDER BY Is_Default__c ASC, LastModifiedDate DESC
        ]) {
            if (!result.containsKey(row.Carrier_Code__c)) {
                result.put(row.Carrier_Code__c, row);
            }
        }
        return result;
    }

    /**
     * Returns the active Agent_Carrier_Credential__c row scoped to (agent + carrier + state + policyType),
     * or null when none exists. Used by ri_credentialModal edit-mode prefill.
     */
    public static Agent_Carrier_Credential__c queryAgentCredential(
        Id agentId,
        String carrierCode,
        String state,
        String policyType
    ) {
        if (agentId == null || String.isBlank(carrierCode) || String.isBlank(state) || String.isBlank(policyType)) {
            return null;
        }
        List<Agent_Carrier_Credential__c> rows = [
            SELECT
                Id,
                Agent__c,
                Carrier_Code__c,
                Name_Of_Carrier__c,
                State__c,
                Policy_Type__c,
                Username__c,
                Password__c,
                Sub_Code__c,
                Is_Default__c,
                LastModifiedDate
            FROM Agent_Carrier_Credential__c
            WHERE
                Agent__c = :agentId
                AND Carrier_Code__c = :carrierCode
                AND State__c = :state
                AND Policy_Type__c = :policyType
                AND Is_Deleted__c = FALSE
            ORDER BY LastModifiedDate DESC
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    /**
     * Returns the set of Carrier_Code__c values that have an active Agent_Carrier_Credential__c
     * row for the given (agent + state + policyType) scope, restricted to the supplied carrier
     * codes. Used by the rater table to flip "Set Login" → "Manage" on rows where the agent
     * already saved credentials.
     *
     * A default credential (Is_Default__c = TRUE, saved for all states + all LOBs via Carrier
     * Management) has null State__c / Policy_Type__c, so it must be matched on the flag rather
     * than the exact (state, policyType) scope — otherwise the row stays on "Set Login".
     *
     * Source-of-truth match with RI_RMCredentialService.save / getContext, which both work
     * directly against this SObject.
     */
    public static Set<String> queryCredentialedCarrierCodes(
        Id agentId,
        String state,
        String policyType,
        Set<String> carrierCodes
    ) {
        Set<String> result = new Set<String>();
        if (
            agentId == null ||
            String.isBlank(state) ||
            String.isBlank(policyType) ||
            carrierCodes == null ||
            carrierCodes.isEmpty()
        ) {
            return result;
        }
        for (Agent_Carrier_Credential__c row : [
            SELECT Carrier_Code__c
            FROM Agent_Carrier_Credential__c
            WHERE
                Agent__c = :agentId
                AND Carrier_Code__c IN :carrierCodes
                AND Is_Deleted__c = FALSE
                AND (Is_Default__c = TRUE
                OR (State__c = :state
                AND Policy_Type__c = :policyType))
        ]) {
            if (String.isNotBlank(row.Carrier_Code__c)) {
                result.add(row.Carrier_Code__c);
            }
        }
        return result;
    }

    // ── Appointments ──

    /**
     * Returns appointment records for the given carrier accounts and state.
     */
    public static List<Appointment__c> queryAppointments(Set<Id> carrierAccountIds, String state) {
        return [
            SELECT Id, Carrier__c, Carrier_Appointment_Status__c, State__c
            FROM Appointment__c
            WHERE Carrier__c IN :carrierAccountIds AND State__c INCLUDES (:state)
        ];
    }

    // ── Market Share ──

    /**
     * Returns market share records for the given carrier accounts, filtered by state and policy type.
     * Account__c maps to Carrier_Attribute__c.Carrier__c (carrier account).
     */
    public static List<Policy_Market_Share__c> queryMarketShare(
        Set<Id> carrierAccountIds,
        String policyType,
        String state
    ) {
        return [
            SELECT Id, Account__c, Market_Share__c, State__c, Policy_Type__c
            FROM Policy_Market_Share__c
            WHERE Account__c IN :carrierAccountIds AND State__c = :state AND Policy_Type__c = :policyType
        ];
    }

    // ── Question Headers ──

    /**
     * Returns question display headers for a LOB, sorted by priority.
     */
    /**
     * Returns question display headers for a LOB, filtered by full quote flag.
     * Full Quote = true  → return ALL headers (both Quick_Quote__c = true and false)
     * Full Quote = false → return only Quick_Quote__c = true headers
     */
    public static List<Question_Display_Screen__mdt> queryQuestionHeaders(String lobCode, Boolean isFullQuote) {
        if (isFullQuote) {
            return [
                SELECT MasterLabel, API_Name__c, Lob__c, Priority__c, Quick_Quote__c
                FROM Question_Display_Screen__mdt
                WHERE Lob__c = :lobCode
                ORDER BY Priority__c ASC
            ];
        }
        return [
            SELECT MasterLabel, API_Name__c, Lob__c, Priority__c, Quick_Quote__c
            FROM Question_Display_Screen__mdt
            WHERE Lob__c = :lobCode AND Quick_Quote__c = TRUE
            ORDER BY Priority__c ASC
        ];
    }

    // ── Quote Request ──

    /**
     * Creates a new Quote_Request__c for the quoting session.
     */
    public static Quote_Request__c createQuoteRequest(
        String policyId,
        String lobCode,
        String state,
        String carrierCodes,
        Boolean isFullQuote
    ) {
        Quote_Request__c qr = new Quote_Request__c(
            Policy__c = policyId,
            Line_of_Business_Type__c = lobCode,
            Quoting_State__c = state,
            Carrier_Codes__c = carrierCodes,
            Status__c = 'Beginning Quoting',
            Source__c = 'QuickCreate',
            Quick_Quote__c = !isFullQuote
        );
        insert qr;
        return qr;
    }

    /**
     * Fetches an existing Quote_Request__c with its JSON payload.
     */
    public static Quote_Request__c queryQuoteRequest(String quoteRequestId) {
        List<Quote_Request__c> results = [
            SELECT
                Id,
                Policy__c,
                Line_of_Business_Type__c,
                Quoting_State__c,
                Carrier_Codes__c,
                JSON_Payload__c,
                Status__c,
                Quick_Quote__c,
                Last_Stage__c,
                Transaction_Id__c,
                Rating_Response__c,
                Policy__r.VRNA__Account__c,
                Policy__r.VRNA__Effective_Date__c,
                Policy__r.VRNA__Policy_Type__c,
                Policy__r.VRNA__Policy_Issuing_State_picklist__c,
                Policy__r.VRNA__Department__c,
                Policy__r.VRNA__Primary_Producer__c,
                Policy__r.VRNA__Account_Manager__c,
                Policy__r.Risk_Address__Street__s,
                Policy__r.Risk_Address__City__s,
                Policy__r.Risk_Address__StateCode__s,
                Policy__r.Risk_Address__PostalCode__s,
                Policy__r.Risk_Address__CountryCode__s,
                Policy__r.Risk_Address_County__c,
                Policy__r.Primary_Contact__c,
                Policy__r.Primary_Contact__r.MailingStreet,
                Policy__r.Primary_Contact__r.MailingCity,
                Policy__r.Primary_Contact__r.MailingStateCode,
                Policy__r.Primary_Contact__r.MailingPostalCode,
                Property__c,
                Property__r.Property_Street__c,
                Property__r.Property_State__c,
                Property__r.Property_City__c,
                Property__r.Property_Postal_Code__c,
                Property__r.Property_County__c
            FROM Quote_Request__c
            WHERE Id = :quoteRequestId
            LIMIT 1
        ];
        return results.isEmpty() ? null : results[0];
    }

    /**
     * Finds the latest in-progress Quote_Request__c for a given policy.
     * Returns null if no active quote request exists.
     */
    public static Quote_Request__c queryLatestQuoteRequestForPolicy(String policyId) {
        List<Quote_Request__c> results = [
            SELECT
                Id,
                Policy__c,
                Line_of_Business_Type__c,
                Quoting_State__c,
                Carrier_Codes__c,
                JSON_Payload__c,
                Status__c,
                Quick_Quote__c,
                Last_Stage__c
            FROM Quote_Request__c
            WHERE Policy__c = :policyId AND Status__c NOT IN ('Completed', 'Abandoned')
            ORDER BY LastModifiedDate DESC
            LIMIT 1
        ];
        return results.isEmpty() ? null : results[0];
    }

    /**
     * Returns the latest in-progress QR status per policy. Multi-policy resume uses this
     * to pick the first policy still mid-Q&A vs. one already at 'Ready to Submit'.
     * Key absent → no active QR for that policy.
     */
    public static Map<Id, String> queryPolicyQuoteRequestStatuses(List<String> policyIds) {
        Map<Id, String> result = new Map<Id, String>();
        for (Quote_Request__c qr : [
            SELECT Policy__c, Status__c
            FROM Quote_Request__c
            WHERE Policy__c IN :policyIds AND Status__c NOT IN ('Completed', 'Abandoned')
            ORDER BY LastModifiedDate DESC
        ]) {
            if (!result.containsKey(qr.Policy__c)) {
                result.put(qr.Policy__c, qr.Status__c);
            }
        }
        return result;
    }

    // ── Proposed Carriers ──

    /**
     * Returns Proposed_Carrier__c records for a given policy.
     * Used by the Quotes view to display manual and saved quotes.
     */
    public static List<Proposed_Carrier__c> queryProposedCarriersForPolicy(String policyId) {
        return [
            SELECT
                Id,
                Name,
                Policy__c,
                Carrier_Name__c,
                Carrier_Name__r.Name,
                Carrier_Name__r.VRNA__Company_Logo_URL__c,
                Carrier_Name__r.Carrier_Short_Name__c,
                Carrier_Logo_URL__c,
                Bridge_URL__c,
                Quoting_Carrier_Code__c,
                Billing_Company__c,
                Billing_Company__r.Name,
                Premium__c,
                Policy_Term__c,
                Status__c,
                Source__c,
                Comments__c,
                Competitive_Quote_Flag__c,
                CreatedDate
            FROM Proposed_Carrier__c
            WHERE Policy__c = :policyId
            ORDER BY CreatedDate DESC
        ];
    }

    /**
     * Maps carrier codes to Account IDs via Carrier_Attribute__c.
     * Used to populate Proposed_Carrier__c.Carrier_Name__c (Account lookup).
     */
    public static Map<String, Id> queryCarrierAttributesByCode(Set<String> carrierCodes, String state, String lobCode) {
        Map<String, Id> carrierAccountMap = new Map<String, Id>();
        List<Carrier_Attribute__c> attrs = [
            SELECT Carrier__c, Quoting_Carrier_Code__c
            FROM Carrier_Attribute__c
            WHERE
                Quoting_Carrier_Code__c IN :carrierCodes
                AND State__c = :state
                AND Rater_Available__c = TRUE
                AND Source__c = 'Renegade'
        ];
        for (Carrier_Attribute__c attr : attrs) {
            carrierAccountMap.put(attr.Quoting_Carrier_Code__c, attr.Carrier__c);
        }
        return carrierAccountMap;
    }

    /**
     * Resolves Carrier_Attribute__c.Quoting_Portal_URL__c for the credential validator.
     * Always requires a non-null URL on the matched row. Tightens the WHERE clause with
     * State__c and Appointed_LOBs__c when those values are supplied — since each
     * (carrier, state, LOB) tuple is its own row, omitting either yields ambiguity.
     */
    public static String queryQuotingPortalUrl(String carrierCode, String state, String policyType) {
        if (String.isBlank(carrierCode)) {
            return null;
        }
        String soql =
            'SELECT Quoting_Portal_URL__c FROM Carrier_Attribute__c ' +
            'WHERE Quoting_Carrier_Code__c = :carrierCode ' +
            'AND Quoting_Portal_URL__c != null ' +
            'AND Source__c = \'Renegade\'';
        if (String.isNotBlank(state)) {
            soql += ' AND State__c = :state';
        }
        if (String.isNotBlank(policyType)) {
            soql += ' AND Appointed_LOBs__c = :policyType';
        }
        soql += ' LIMIT 1';

        List<Carrier_Attribute__c> attrs = Database.query(soql);
        return attrs.isEmpty() ? null : attrs[0].Quoting_Portal_URL__c;
    }
}
