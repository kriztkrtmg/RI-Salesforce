/**
 * Service layer for Rating Master.
 * Orchestrates Phoenix API + Salesforce data and merges results for the LWC.
 */
public with sharing class RI_RatingMasterService {
    // Appointment status display values (mirrors RI_RNQ_Config.APPOINTMENT_STATUS_MAPPING outputs)
    private static final String APPT_STATUS_APPOINTED = 'Appointed';
    private static final String APPT_STATUS_REQUEST_NOW = 'Request Now';

    /**
     * Returns policy details for the sidebar.
     */
    public static List<RI_RatingMasterDTO.PolicyWrapper> getPolicies(List<String> policyIds) {
        List<RI_RatingMasterDTO.PolicyWrapper> result = new List<RI_RatingMasterDTO.PolicyWrapper>();
        for (VRNA__Policy__c policy : RI_RatingMasterSelector.queryPolicies(policyIds)) {
            RI_RatingMasterDTO.PolicyWrapper pw = new RI_RatingMasterDTO.PolicyWrapper();
            pw.id = policy.Id;
            pw.name = policy.Name;
            pw.policyType = policy.VRNA__Policy_Type__c;
            pw.state = policy.VRNA__Policy_Issuing_State_picklist__c;
            pw.riskState = policy.Risk_Address__StateCode__s;
            pw.department = policy.VRNA__Department__c;
            pw.accountId = policy.VRNA__Account__c;
            pw.lob = RI_RatingMasterDTO.toLobCode(policy.VRNA__Policy_Type__c);
            result.add(pw);
        }
        return result;
    }

    /**
     * Checks if an in-progress Quote_Request__c exists for this policy.
     * Returns session state so the LWC can resume where the user left off.
     */
    public static RI_RatingMasterDTO.QuotingSessionState getQuotingSession(String policyId) {
        RI_RatingMasterDTO.QuotingSessionState session = new RI_RatingMasterDTO.QuotingSessionState();

        Quote_Request__c qr = RI_RatingMasterSelector.queryLatestQuoteRequestForPolicy(policyId);

        if (qr == null) {
            session.hasExistingSession = false;
            session.resumeHeaderIndex = -1;
            return session;
        }

        session.hasExistingSession = true;
        session.quoteRequestId = qr.Id;
        session.lastStage = qr.Last_Stage__c;
        session.status = qr.Status__c;
        session.carrierCodes = qr.Carrier_Codes__c;
        session.isFullQuote = qr.Quick_Quote__c != true;
        session.floodCarrierCodes = readFloodCarrierCodes(qr.JSON_Payload__c);

        // Fetch headers for this LOB, filtered by full quote flag
        String lobCode = qr.Line_of_Business_Type__c;
        Boolean isFullQuote = qr.Quick_Quote__c != true;
        List<Question_Display_Screen__mdt> headerRecords = RI_RatingMasterSelector.queryQuestionHeaders(
            lobCode,
            isFullQuote
        );
        session.headers = new List<RI_RatingMasterDTO.QuestionHeaderWrapper>();

        for (Question_Display_Screen__mdt h : headerRecords) {
            RI_RatingMasterDTO.QuestionHeaderWrapper hw = new RI_RatingMasterDTO.QuestionHeaderWrapper();
            hw.apiName = h.API_Name__c;
            hw.label = h.MasterLabel;
            hw.priority = Integer.valueOf(h.Priority__c);
            session.headers.add(hw);
        }

        // Determine resume index from Last_Stage__c
        session.resumeHeaderIndex = -1; // default: carrier selection
        if (String.isNotBlank(qr.Last_Stage__c) && qr.Last_Stage__c.startsWith('Q&A: ')) {
            String headerApiName = qr.Last_Stage__c.substringAfter('Q&A: ');
            for (Integer i = 0; i < session.headers.size(); i++) {
                if (session.headers[i].apiName == headerApiName) {
                    session.resumeHeaderIndex = i;
                    break;
                }
            }
        }

        return session;
    }

    /**
     * Updates carrier codes and full quote flag on an existing Quote_Request__c.
     * Also updates the carriers array in JSON_Payload__c.
     */
    public static List<RI_RatingMasterDTO.QuestionHeaderWrapper> updateQuoteRequestCarriers(
        String quoteRequestId,
        List<String> carrierCodes,
        Boolean isFullQuote,
        List<String> floodCarrierCodes
    ) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }

        String carrierCodesStr = String.join(carrierCodes, ',');
        qr.Carrier_Codes__c = carrierCodesStr;
        qr.Quick_Quote__c = !isFullQuote;

        // Update carriers array in JSON_Payload__c — include fullQuote per carrier
        // so Phoenix returns the correct question set on the next category fetch.
        // Also re-stash _floodCarrierCodes if the user changed the Flood selection.
        if (String.isNotBlank(qr.JSON_Payload__c)) {
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(qr.JSON_Payload__c);
            List<Map<String, Object>> carriers = new List<Map<String, Object>>();
            for (String code : carrierCodes) {
                carriers.add(new Map<String, Object>{ 'code' => code.trim(), 'fullQuote' => isFullQuote });
            }
            payload.put('carriers', carriers);
            putFloodCarrierCodes(payload, floodCarrierCodes);
            qr.JSON_Payload__c = JSON.serialize(payload);
        }

        update qr;

        // Return refreshed headers based on current isFullQuote flag
        String lobCode = qr.Line_of_Business_Type__c;
        List<Question_Display_Screen__mdt> headerRecords = RI_RatingMasterSelector.queryQuestionHeaders(
            lobCode,
            isFullQuote
        );
        List<RI_RatingMasterDTO.QuestionHeaderWrapper> refreshedHeaders = new List<RI_RatingMasterDTO.QuestionHeaderWrapper>();
        for (Question_Display_Screen__mdt h : headerRecords) {
            RI_RatingMasterDTO.QuestionHeaderWrapper hw = new RI_RatingMasterDTO.QuestionHeaderWrapper();
            hw.apiName = h.API_Name__c;
            hw.label = h.MasterLabel;
            hw.priority = Integer.valueOf(h.Priority__c);
            refreshedHeaders.add(hw);
        }
        return refreshedHeaders;
    }

    /**
     * Returns policy data needed for the effective date + address confirmation modal.
     */
    public static RI_RatingMasterDTO.PolicyConfirmationData getPolicyConfirmationData(String policyId) {
        VRNA__Policy__c policy = RI_RatingMasterSelector.queryPolicyForConfirmation(policyId);
        if (policy == null) {
            throw new AuraHandledException('Policy not found: ' + policyId);
        }

        String lob = RI_RatingMasterDTO.toLobCode(policy.VRNA__Policy_Type__c);

        RI_RatingMasterDTO.PolicyConfirmationData data = new RI_RatingMasterDTO.PolicyConfirmationData();
        data.policyId = policy.Id;
        data.effectiveDate = policy.VRNA__Effective_Date__c != null
            ? String.valueOf(policy.VRNA__Effective_Date__c)
            : null;
        data.expirationDate = policy.VRNA__Expiration_Date__c != null
            ? String.valueOf(policy.VRNA__Expiration_Date__c)
            : null;
        data.state = policy.VRNA__Policy_Issuing_State_picklist__c;
        data.lobCode = lob;

        // Address from the policy's account (primary contact address)
        Id accountId = policy.VRNA__Account__c;
        if (policy.VRNA__Account__r != null) {
            data.street = policy.VRNA__Account__r.ShippingStreet;
            data.city = policy.VRNA__Account__r.ShippingCity;
            data.postalCode = policy.VRNA__Account__r.ShippingPostalCode;
            data.county = policy.VRNA__Account__r.ShippingState;
        }

        if (lob == 'AUTO') {
            data.lobWarning = 'Carriers do not quote for effective dates far in the future. For AUTO it is usually 1 month(s).';
        } else if (lob == 'HOME') {
            data.lobWarning = 'Carriers do not quote for effective dates far in the future. For HOME it is usually 6 month(s).';
        }

        // Home/Flood: return existing Property__c records so the LWC can offer a picker.
        // AUTO skips this — there's no property concept for auto quotes.
        data.properties = new List<RI_RatingMasterDTO.PropertyOption>();
        if (accountId != null && (lob == 'HOME' || lob == 'FLOOD')) {
            for (Property__c p : RI_PropertySelector.getPropertiesForAccount(accountId)) {
                RI_RatingMasterDTO.PropertyOption option = new RI_RatingMasterDTO.PropertyOption();
                option.id = p.Id;
                option.street = p.Property_Street__c;
                option.city = p.Property_City__c;
                option.state = p.Property_State__c;
                option.postalCode = p.Property_Postal_Code__c;
                option.county = p.Property_County__c;
                option.lookupSource = p.Lookup_Source__c;
                data.properties.add(option);
            }
        }

        return data;
    }

    /**
     * Returns per-policy confirmation data for the multi-policy accordion.
     * Only emits address options that actually have data.
     */
    public static List<RI_RatingMasterDTO.MultiPolicyConfirmation> getMultiPolicyConfirmationData(
        List<String> policyIds
    ) {
        return getMultiPolicyConfirmationData(policyIds, false);
    }

    /**
     * Overload accepting `allowFlood`. When true (ri_PolicyHeader's Start Quoting on a
     * Flood policy), Flood is surfaced in the multi-confirm accordion so it can be
     * quoted standalone. Default-false preserves the QuickCreate behavior of treating
     * Flood as an auto-bundle of Homeowners.
     */
    public static List<RI_RatingMasterDTO.MultiPolicyConfirmation> getMultiPolicyConfirmationData(
        List<String> policyIds,
        Boolean allowFlood
    ) {
        List<RI_RatingMasterDTO.MultiPolicyConfirmation> results = new List<RI_RatingMasterDTO.MultiPolicyConfirmation>();
        if (policyIds == null || policyIds.isEmpty()) {
            return results;
        }

        Map<Id, VRNA__Policy__c> byId = new Map<Id, VRNA__Policy__c>(
            RI_RatingMasterSelector.queryPoliciesForMultiConfirmation(policyIds)
        );

        for (String pid : policyIds) {
            VRNA__Policy__c p = byId.get(pid);
            if (p == null) {
                continue;
            }
            // Skip Flood unless the caller explicitly opted in (e.g. standalone Flood
            // from ri_PolicyHeader). Flood is normally auto-bundled as a side-effect of
            // the paired Home submission, so this filter keeps the multi-confirm modal
            // clean for QuickCreate even if a caller passes a Flood ID.
            if (allowFlood != true && 'Flood'.equalsIgnoreCase(p.VRNA__Policy_Type__c)) {
                continue;
            }
            RI_RatingMasterDTO.MultiPolicyConfirmation item = new RI_RatingMasterDTO.MultiPolicyConfirmation();
            item.policyId = p.Id;
            item.policyName = p.Name;
            item.policyType = p.VRNA__Policy_Type__c;
            item.lobCode = RI_RatingMasterDTO.toLobCode(p.VRNA__Policy_Type__c);
            item.effectiveDate = p.VRNA__Effective_Date__c != null ? String.valueOf(p.VRNA__Effective_Date__c) : null;
            if (item.lobCode == 'AUTO') {
                item.lobWarning = 'Carriers quote up to 1 month ahead for auto policies.';
            } else if (item.lobCode == 'HOME' || item.lobCode == 'FLOOD') {
                item.lobWarning = 'Carriers quote up to 6 months ahead for home policies.';
            }
            item.addresses = new List<RI_RatingMasterDTO.AddressOption>();

            // Risk Address — only if the Policy has Risk_Address__Street__s populated.
            // Mailing / Account shipping address is intentionally NOT shown here:
            // the multi-confirm modal only surfaces the Risk Address since that's
            // what the paired Flood policy pairs on.
            if (String.isNotBlank(p.Risk_Address__Street__s)) {
                RI_RatingMasterDTO.AddressOption risk = new RI_RatingMasterDTO.AddressOption();
                risk.type = 'RISK';
                risk.label = 'Risk Address';
                risk.street = p.Risk_Address__Street__s;
                risk.city = p.Risk_Address__City__s;
                risk.state = p.Risk_Address__StateCode__s;
                risk.postalCode = p.Risk_Address__PostalCode__s;
                risk.country = p.Risk_Address__CountryCode__s;
                risk.county = p.Risk_Address_County__c;
                item.addresses.add(risk);
            }

            results.add(item);
        }
        return results;
    }

    /**
     * Sets up a Flood quote bundle as a side-effect of a Home submission.
     *
     * Behavior:
     *  - Finds the active Flood policy on the Home's account whose Risk Address matches
     *    the Home's. If multiple match, the most recently modified wins.
     *  - If none match, inserts a new Flood VRNA__Policy__c copying the Home's account,
     *    state, department, effective date, and Risk Address.
     *  - Finds or creates a Flood Quote_Request__c linked to that Flood policy.
     *  - Builds the Flood submission payload by cloning the Home submission payload and
     *    swapping the `carriers` array for ALL Flood carriers returned by Phoenix (no
     *    Carrier_Attribute__c filtering — user-controlled carrier selection doesn't apply
     *    to the auto-bundled Flood quote).
     *  - Sets the payload on the in-memory Flood QR so the caller can immediately submit
     *    via RI_RMPrismService.submitQuote(bundle.floodQr) before any further DML.
     *
     * All DML (Flood policy insert, Flood QR insert) happens before the caller makes its
     * Prism callouts, so the same transaction can contain: this DML → Home Prism callout →
     * Flood Prism callout → @future DML for both QRs.
     *
     * Returns null if the Home policy isn't Homeowners, is missing account/address, or if
     * the caller passes in a blank Home submission payload.
     */
    public static RI_RatingMasterDTO.FloodBundle ensureFloodBundleForHome(
        Quote_Request__c homeQr,
        String homeSubmissionPayload
    ) {
        if (homeQr == null || homeQr.Policy__r == null) {
            return null;
        }
        if (!'Homeowners'.equalsIgnoreCase(homeQr.Policy__r.VRNA__Policy_Type__c)) {
            return null;
        }
        if (String.isBlank(homeSubmissionPayload)) {
            return null;
        }

        Id accountId = homeQr.Policy__r.VRNA__Account__c;
        String street = homeQr.Policy__r.Risk_Address__Street__s;
        String city = homeQr.Policy__r.Risk_Address__City__s;
        String state = homeQr.Policy__r.Risk_Address__StateCode__s;
        String postalCode = homeQr.Policy__r.Risk_Address__PostalCode__s;
        String country = homeQr.Policy__r.Risk_Address__CountryCode__s;
        if (
            accountId == null ||
            String.isBlank(street) ||
            String.isBlank(city) ||
            String.isBlank(state) ||
            String.isBlank(postalCode)
        ) {
            return null;
        }

        // 1. Find or create the Flood policy
        Id floodPolicyId = findOrCreateFloodPolicy(
            accountId,
            street,
            city,
            state,
            postalCode,
            country,
            homeQr.Policy__r.VRNA__Policy_Issuing_State_picklist__c,
            homeQr.Policy__r.VRNA__Department__c,
            homeQr.Policy__r.VRNA__Effective_Date__c,
            homeQr.Policy__r.VRNA__Primary_Producer__c,
            homeQr.Policy__r.VRNA__Account_Manager__c
        );
        if (floodPolicyId == null) {
            return null;
        }

        // 2. Build the Flood submission payload (Home payload with carriers swapped to
        // the user-selected Flood codes stashed on the Home QR — falls back to all
        // Phoenix Flood carriers when no selection has been stashed).
        List<String> userSelectedFloodCodes = readFloodCarrierCodes(homeQr.JSON_Payload__c);
        FloodPayloadResult floodResult = buildFloodPayloadFromHome(
            homeSubmissionPayload,
            homeQr.Policy__r.VRNA__Policy_Issuing_State_picklist__c,
            userSelectedFloodCodes
        );
        if (floodResult == null || String.isBlank(floodResult.payload)) {
            return null;
        }

        // 3. Find or create the Flood Quote Request
        Quote_Request__c floodQr = findOrCreateFloodQuoteRequest(
            floodPolicyId,
            homeQr.Policy__r.VRNA__Policy_Issuing_State_picklist__c
        );
        // In-memory payload — persisted later via @future so we stay DML-then-callout safe.
        floodQr.JSON_Payload__c = floodResult.payload;
        floodQr.Line_of_Business_Type__c = 'FLOOD';
        floodQr.Carrier_Codes__c = floodResult.carrierCodes;
        if (homeQr.Quick_Quote__c != null) {
            floodQr.Quick_Quote__c = homeQr.Quick_Quote__c;
        }

        RI_RatingMasterDTO.FloodBundle bundle = new RI_RatingMasterDTO.FloodBundle();
        bundle.floodPolicyId = floodPolicyId;
        bundle.floodQuoteRequestId = floodQr.Id;
        bundle.floodQr = floodQr;
        bundle.floodPayload = floodResult.payload;
        bundle.carrierCodes = floodResult.carrierCodes;
        bundle.quickQuote = homeQr.Quick_Quote__c;
        return bundle;
    }

    /**
     * Confirm-time preparation: for each Homeowners policy in the input, find-or-create the
     * paired Flood `VRNA__Policy__c` (full-address match, record type NOT LIKE 'Written',
     * most recently modified wins — else insert using the user's confirmed address + the
     * Home's account/state/department/effective date) and the paired Flood `Quote_Request__c`.
     *
     * `addressByPolicyId` comes straight from the multi-confirmation modal — shape:
     *   { homePolicyId → { street, city, state, postalCode, country, type, ... } }
     *
     * Returns the pairings as a list of `PreparedFloodBundle` so the LWC can keep the
     * mapping and hand the `floodQuoteRequestId` to `submitQuote` later, bypassing the
     * submit-time `ensureFloodBundleForHome` find-or-create on the hot path.
     *
     * Non-Homeowners policies, incomplete confirmed addresses, and policies that fail to
     * resolve an account are silently skipped (logged to debug).
     */
    public static List<RI_RatingMasterDTO.PreparedFloodBundle> prepareFloodBundlesForPolicies(
        Map<String, Map<String, String>> addressByPolicyId
    ) {
        List<RI_RatingMasterDTO.PreparedFloodBundle> results = new List<RI_RatingMasterDTO.PreparedFloodBundle>();
        if (addressByPolicyId == null || addressByPolicyId.isEmpty()) {
            return results;
        }

        List<Id> policyIds = new List<Id>();
        for (String pid : addressByPolicyId.keySet()) {
            if (String.isNotBlank(pid)) {
                policyIds.add(pid);
            }
        }
        if (policyIds.isEmpty()) {
            return results;
        }

        Map<Id, VRNA__Policy__c> homeById = new Map<Id, VRNA__Policy__c>(
            RI_RatingMasterSelector.queryPoliciesForFloodBundle(policyIds)
        );

        // Preserve the input policy order so the result list is stable for the LWC.
        for (String pidString : addressByPolicyId.keySet()) {
            Id homePolicyId = (Id) pidString;
            VRNA__Policy__c home = homeById.get(homePolicyId);
            if (home == null) {
                continue;
            }
            if (!'Homeowners'.equalsIgnoreCase(home.VRNA__Policy_Type__c)) {
                continue;
            }
            Map<String, String> confirmedAddress = addressByPolicyId.get(pidString);
            if (confirmedAddress == null) {
                continue;
            }
            String street = confirmedAddress.get('street');
            String city = confirmedAddress.get('city');
            String state = confirmedAddress.get('state');
            String postalCode = confirmedAddress.get('postalCode');
            if (
                home.VRNA__Account__c == null ||
                String.isBlank(street) ||
                String.isBlank(city) ||
                String.isBlank(state) ||
                String.isBlank(postalCode)
            ) {
                continue;
            }

            String issuingState = String.isNotBlank(home.VRNA__Policy_Issuing_State_picklist__c)
                ? home.VRNA__Policy_Issuing_State_picklist__c
                : state;

            Id floodPolicyId = findOrCreateFloodPolicy(
                home.VRNA__Account__c,
                street,
                city,
                state,
                postalCode,
                confirmedAddress.get('country'),
                issuingState,
                home.VRNA__Department__c,
                home.VRNA__Effective_Date__c,
                home.VRNA__Primary_Producer__c,
                home.VRNA__Account_Manager__c
            );
            if (floodPolicyId == null) {
                continue;
            }

            Quote_Request__c floodQr = findOrCreateFloodQuoteRequest(floodPolicyId, issuingState);

            // Apply the user-selected Flood carrier codes stashed on the Home QR so the
            // Flood QR's Carrier_Codes__c reflects the agent's selection at submit time.
            Quote_Request__c homeQr = RI_RatingMasterSelector.queryLatestQuoteRequestForPolicy(homePolicyId);
            if (homeQr != null) {
                List<String> selectedCodes = readFloodCarrierCodes(homeQr.JSON_Payload__c);
                if (!selectedCodes.isEmpty()) {
                    String joined = String.join(selectedCodes, ',');
                    if (joined != floodQr.Carrier_Codes__c) {
                        floodQr.Carrier_Codes__c = joined;
                        update floodQr;
                    }
                }
            }

            RI_RatingMasterDTO.PreparedFloodBundle bundle = new RI_RatingMasterDTO.PreparedFloodBundle();
            bundle.pairedHomePolicyId = homePolicyId;
            bundle.floodPolicyId = floodPolicyId;
            bundle.floodQuoteRequestId = floodQr.Id;
            results.add(bundle);
        }
        return results;
    }

    /**
     * Submit-time fast path. When the caller already has a pre-computed Flood QR ID (from
     * `prepareFloodBundlesForPolicies`), this loads the Flood QR, builds the Flood payload
     * from the Home submission payload (carriers swapped to all Phoenix Flood carriers),
     * and returns a ready-to-submit bundle — no DML, no find-or-create.
     */
    public static RI_RatingMasterDTO.FloodBundle buildFloodSubmissionForQR(
        Id floodQuoteRequestId,
        String homeSubmissionPayload,
        String fallbackState,
        Boolean homeQuickQuote
    ) {
        if (String.isBlank(floodQuoteRequestId) || String.isBlank(homeSubmissionPayload)) {
            return null;
        }
        Quote_Request__c floodQr = RI_RatingMasterSelector.queryQuoteRequest(floodQuoteRequestId);
        if (floodQr == null) {
            return null;
        }

        String state = String.isNotBlank(floodQr.Quoting_State__c) ? floodQr.Quoting_State__c : fallbackState;
        // Prefer the Flood QR's already-stamped Carrier_Codes__c (set by
        // prepareFloodBundlesForPolicies from the Home QR's stash). Fall back to reading
        // the Home submission payload's `_floodCarrierCodes` directly when the field
        // hasn't been populated yet (legacy QRs).
        List<String> userSelectedFloodCodes = String.isNotBlank(floodQr.Carrier_Codes__c)
            ? floodQr.Carrier_Codes__c.split(',')
            : readFloodCarrierCodes(homeSubmissionPayload);
        FloodPayloadResult floodResult = buildFloodPayloadFromHome(
            homeSubmissionPayload,
            state,
            userSelectedFloodCodes
        );
        if (floodResult == null || String.isBlank(floodResult.payload)) {
            return null;
        }

        floodQr.JSON_Payload__c = floodResult.payload;
        floodQr.Line_of_Business_Type__c = 'FLOOD';
        floodQr.Carrier_Codes__c = floodResult.carrierCodes;
        if (homeQuickQuote != null) {
            floodQr.Quick_Quote__c = homeQuickQuote;
        }

        RI_RatingMasterDTO.FloodBundle bundle = new RI_RatingMasterDTO.FloodBundle();
        bundle.floodPolicyId = floodQr.Policy__c;
        bundle.floodQuoteRequestId = floodQr.Id;
        bundle.floodQr = floodQr;
        bundle.floodPayload = floodResult.payload;
        bundle.carrierCodes = floodResult.carrierCodes;
        bundle.quickQuote = homeQuickQuote;
        return bundle;
    }

    /**
     * Returns card data for the Quotes view's Flood section — one entry per Flood Quote_Request__c
     * paired with any of the supplied Home policy IDs (same account).
     */
    public static List<RI_RatingMasterDTO.FloodCardWrapper> getFloodCardsForPolicies(List<Id> homePolicyIds) {
        List<RI_RatingMasterDTO.FloodCardWrapper> cards = new List<RI_RatingMasterDTO.FloodCardWrapper>();
        List<Quote_Request__c> floodQrs = RI_RatingMasterSelector.queryFloodQuoteRequestsPairedWithHomes(homePolicyIds);
        if (floodQrs.isEmpty()) {
            return cards;
        }

        // Map each Home policy ID to its account for pairing by address match.
        Map<Id, VRNA__Policy__c> homeById = new Map<Id, VRNA__Policy__c>(
            RI_RatingMasterSelector.queryPoliciesForFloodBundle(homePolicyIds)
        );

        // Flood is optional with Home: only surface a Flood card when the Home's current quote
        // still has Flood carriers selected. The paired Flood QR persists even after deselect,
        // so matching on its existence alone would keep showing Flood the user decoupled.
        // Newest Home QR per policy wins.
        Map<Id, Boolean> floodSelectedByHome = new Map<Id, Boolean>();
        for (Quote_Request__c homeQr : RI_RatingMasterSelector.queryHomeQuoteRequestsForPolicies(homePolicyIds)) {
            if (!floodSelectedByHome.containsKey(homeQr.Policy__c)) {
                floodSelectedByHome.put(homeQr.Policy__c, !readFloodCarrierCodes(homeQr.JSON_Payload__c).isEmpty());
            }
        }

        Set<Id> usedFloodIds = new Set<Id>();
        for (Id homePolicyId : homePolicyIds) {
            // Flood decoupled (deselected or never selected) for this Home → no Flood card.
            if (floodSelectedByHome.get(homePolicyId) != true) {
                continue;
            }
            VRNA__Policy__c home = homeById.get(homePolicyId);
            if (home == null) {
                continue;
            }
            for (Quote_Request__c floodQr : floodQrs) {
                if (usedFloodIds.contains(floodQr.Id) || floodQr.Policy__r == null) {
                    continue;
                }
                if (floodQr.Policy__r.VRNA__Account__c != home.VRNA__Account__c) {
                    continue;
                }
                if (!addressesMatch(home, floodQr.Policy__r)) {
                    continue;
                }
                RI_RatingMasterDTO.FloodCardWrapper card = new RI_RatingMasterDTO.FloodCardWrapper();
                card.floodPolicyId = floodQr.Policy__c;
                card.floodQuoteRequestId = floodQr.Id;
                card.pairedHomePolicyId = homePolicyId;
                card.label = 'Flood — ' + (String.isNotBlank(home.Name) ? home.Name : 'Homeowners');
                card.hasTransaction = String.isNotBlank(floodQr.Transaction_Id__c);
                cards.add(card);
                usedFloodIds.add(floodQr.Id);
                break;
            }
        }
        return cards;
    }

    // ── Flood Bundle Helpers ──

    private static Id findOrCreateFloodPolicy(
        Id accountId,
        String street,
        String city,
        String state,
        String postalCode,
        String country,
        String issuingState,
        String department,
        Date effectiveDate,
        Id primaryProducerId,
        Id accountManagerId
    ) {
        VRNA__Policy__c existing = RI_RatingMasterSelector.queryFloodPolicyByAccountAndAddress(
            accountId,
            street,
            city,
            state,
            postalCode
        );
        if (existing != null) {
            // Sync the reused Flood's effective date to the Home's confirmed date
            // so the two policies don't drift. Don't touch Producer / Account
            // Manager — they may have been set deliberately on the existing record.
            if (effectiveDate != null && existing.VRNA__Effective_Date__c != effectiveDate) {
                existing.VRNA__Effective_Date__c = effectiveDate;
                update existing;
            } else {
            }
            return existing.Id;
        }

        VRNA__Policy__c flood = new VRNA__Policy__c();
        flood.VRNA__Account__c = accountId;
        flood.VRNA__Policy_Type__c = 'Flood';
        flood.VRNA__Department__c = String.isNotBlank(department) ? department : 'Personal';
        flood.VRNA__Policy_Issuing_State_picklist__c = String.isNotBlank(issuingState) ? issuingState : state;
        flood.VRNA__Effective_Date__c = effectiveDate;
        flood.VRNA__Status__c = 'Pre-Qualification';
        flood.Creation_Source__c = 'QuickCreate';
        flood.RecordTypeId = UTILS_RecordTypeCache.getRecordTypeId('VRNA__Policy__c', 'Prospective_PL');
        flood.Risk_Address__Street__s = street;
        flood.Risk_Address__City__s = city;
        flood.Risk_Address__StateCode__s = state;
        flood.Risk_Address__PostalCode__s = postalCode;
        if (String.isNotBlank(country)) {
            flood.Risk_Address__CountryCode__s = country;
        }
        if (primaryProducerId != null) {
            flood.VRNA__Primary_Producer__c = primaryProducerId;
        }
        if (accountManagerId != null) {
            flood.VRNA__Account_Manager__c = accountManagerId;
        }
        insert flood;
        return flood.Id;
    }

    /**
     * The Home QR persists the user-selected Flood carrier codes under this internal
     * root key so the selection survives resume. It is stripped before any external
     * (Phoenix or Prism) call — same pattern as `_formEntryData`.
     */
    public static final String FLOOD_CARRIER_CODES_KEY = '_floodCarrierCodes';

    /**
     * Returns a JSON payload string with `_floodCarrierCodes` set to the supplied list.
     * Accepts an empty/blank input payload and produces a minimal map containing only
     * the stash key.
     */
    private static String stashFloodCarrierCodes(String payloadJson, List<String> floodCarrierCodes) {
        Map<String, Object> payload = String.isNotBlank(payloadJson)
            ? (Map<String, Object>) JSON.deserializeUntyped(payloadJson)
            : new Map<String, Object>();
        putFloodCarrierCodes(payload, floodCarrierCodes);
        return JSON.serialize(payload);
    }

    /**
     * Sets / clears the `_floodCarrierCodes` stash on an in-memory payload map.
     * `null` leaves the key untouched (so we don't blow away an earlier stash when a
     * caller doesn't pass codes); an empty list explicitly clears the stash.
     */
    private static void putFloodCarrierCodes(Map<String, Object> payload, List<String> floodCarrierCodes) {
        if (payload == null || floodCarrierCodes == null) {
            return;
        }
        if (floodCarrierCodes.isEmpty()) {
            payload.remove(FLOOD_CARRIER_CODES_KEY);
            return;
        }
        List<String> cleaned = new List<String>();
        for (String code : floodCarrierCodes) {
            if (String.isNotBlank(code)) {
                cleaned.add(code.trim());
            }
        }
        if (cleaned.isEmpty()) {
            payload.remove(FLOOD_CARRIER_CODES_KEY);
        } else {
            payload.put(FLOOD_CARRIER_CODES_KEY, cleaned);
        }
    }

    /**
     * Reads the user-selected Flood carrier codes stashed on a Home QR's payload JSON.
     * Returns an empty list when the key is missing or the payload is blank/invalid.
     */
    public static List<String> readFloodCarrierCodes(String payloadJson) {
        List<String> codes = new List<String>();
        if (String.isBlank(payloadJson)) {
            return codes;
        }
        try {
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(payloadJson);
            Object stashed = payload.get(FLOOD_CARRIER_CODES_KEY);
            if (stashed instanceof List<Object>) {
                for (Object o : (List<Object>) stashed) {
                    if (o != null && String.isNotBlank(String.valueOf(o))) {
                        codes.add(String.valueOf(o));
                    }
                }
            }
        } catch (Exception ignored) {
        }
        return codes;
    }

    private static Quote_Request__c findOrCreateFloodQuoteRequest(Id floodPolicyId, String state) {
        Quote_Request__c existing = RI_RatingMasterSelector.queryLatestQuoteRequestForPolicy(floodPolicyId);
        if (existing != null) {
            return existing;
        }
        Quote_Request__c floodQr = new Quote_Request__c(
            Policy__c = floodPolicyId,
            Line_of_Business_Type__c = 'FLOOD',
            Quoting_State__c = state,
            Status__c = 'Beginning Quoting',
            Source__c = 'QuickCreate',
            Quick_Quote__c = false
        );
        insert floodQr;
        return floodQr;
    }

    /**
     * Clones the Home submission payload and produces a Flood submission payload:
     *  - prism-next LOB section is moved from `home` → `flood`
     *  - `statusOfTransaction.lineOfBusiness` is switched from 'HOME' to 'FLOOD'
     *  - `carriers` array is replaced with the user-selected Flood carrier codes
     *    (or, when the caller passes none, every Flood carrier Phoenix returns —
     *    legacy auto-bundle fallback).
     * Returns both the serialized payload and the comma-joined carrier code list so the
     * caller can stamp Carrier_Codes__c on the Flood Quote_Request__c.
     */
    private static FloodPayloadResult buildFloodPayloadFromHome(
        String homeSubmissionPayload,
        String state,
        List<String> userSelectedFloodCodes
    ) {
        Map<String, Object> payload;
        try {
            payload = (Map<String, Object>) JSON.deserializeUntyped(homeSubmissionPayload);
        } catch (Exception e) {
            return null;
        }

        // prism-next nests policyData under the LOB section. Rename `home` → `flood`
        // so the Flood endpoint sees `flood.policyData`.
        if (payload.containsKey('home')) {
            payload.put('flood', payload.remove('home'));
        }

        // Top-level statusOfTransaction.lineOfBusiness must match the LOB section.
        Object sotObj = payload.get('statusOfTransaction');
        if (sotObj instanceof Map<String, Object>) {
            ((Map<String, Object>) sotObj).put('lineOfBusiness', 'FLOOD');
        }

        // prism-next's Flood schema requires `flood.policyData.dwell.location.address`.
        // Use the root address (the risk/mailing address already on the payload) as the
        // dwelling location address.
        injectFloodDwellLocation(payload);

        List<String> carrierCodes = new List<String>();
        if (userSelectedFloodCodes != null && !userSelectedFloodCodes.isEmpty()) {
            for (String code : userSelectedFloodCodes) {
                if (String.isNotBlank(code)) {
                    carrierCodes.add(code.trim());
                }
            }
        }
        if (carrierCodes.isEmpty()) {
            // Fallback to all Phoenix Flood carriers — preserves legacy behavior when no
            // user selection has been stashed (e.g. older Quote_Request__c records).
            List<RI_RatingMasterDTO.PhoenixCarrier> floodCarriers = RI_RatingMasterPhoenixService.getCarriers(
                'FLOOD',
                state
            );
            for (RI_RatingMasterDTO.PhoenixCarrier carrier : floodCarriers) {
                if (String.isNotBlank(carrier.carrierCode)) {
                    carrierCodes.add(carrier.carrierCode);
                }
            }
        }

        // Look up FLOOD credentials for the running user across the selected carrier codes.
        // Same shape as the prism-next Home submission build — attach `agentCredential` per
        // carrier when one exists. Carriers without a saved credential get just `{code}`.
        Map<String, Agent_Carrier_Credential__c> floodCreds = RI_RatingMasterSelector.queryAgentCredentialsByCarrier(
            UserInfo.getUserId(),
            state,
            'Flood',
            new Set<String>(carrierCodes)
        );
        List<Map<String, Object>> carrierEntries = new List<Map<String, Object>>();
        for (String code : carrierCodes) {
            Map<String, Object> entry = new Map<String, Object>{ 'code' => code };
            Agent_Carrier_Credential__c cred = floodCreds.get(code);
            if (cred != null) {
                entry.put(
                    'agentCredential',
                    new Map<String, Object>{
                        'username' => cred.Username__c,
                        'password' => cred.Password__c,
                        'subcode' => cred.Sub_Code__c
                    }
                );
            }
            carrierEntries.add(entry);
        }
        payload.put('carriers', carrierEntries);

        // Strip the internal stash before sending downstream — same pattern as _formEntryData.
        payload.remove(FLOOD_CARRIER_CODES_KEY);

        FloodPayloadResult result = new FloodPayloadResult();
        result.payload = JSON.serialize(payload);
        result.carrierCodes = String.join(carrierCodes, ',');
        return result;
    }

    private class FloodPayloadResult {
        String payload;
        String carrierCodes;
    }

    private static final Set<String> FLOOD_LOCATION_ADDRESS_KEYS = new Set<String>{
        'line1',
        'line2',
        'city',
        'county',
        'postalCode',
        'stateOrProvinceCode',
        'typeCode'
    };

    /**
     * Ensures `flood.policyData.dwell.location.address` is present, copying from the
     * root `address` block already on the cloned payload. prism-next's Flood validator
     * rejects the request without it.
     */
    private static void injectFloodDwellLocation(Map<String, Object> payload) {
        Object floodObj = payload.get('flood');
        Object addrObj = payload.get('address');
        if (!(floodObj instanceof Map<String, Object>) || !(addrObj instanceof Map<String, Object>)) {
            return;
        }
        Map<String, Object> floodSection = (Map<String, Object>) floodObj;
        Map<String, Object> policyData = (Map<String, Object>) floodSection.get('policyData');
        if (policyData == null) {
            policyData = new Map<String, Object>();
            floodSection.put('policyData', policyData);
        }
        Map<String, Object> dwell = (Map<String, Object>) policyData.get('dwell');
        if (dwell == null) {
            dwell = new Map<String, Object>();
            policyData.put('dwell', dwell);
        }
        Map<String, Object> location = (Map<String, Object>) dwell.get('location');
        if (location == null) {
            location = new Map<String, Object>();
            dwell.put('location', location);
        }
        Map<String, Object> rootAddr = (Map<String, Object>) addrObj;
        Map<String, Object> dwellingAddr = new Map<String, Object>();
        for (String key : FLOOD_LOCATION_ADDRESS_KEYS) {
            Object value = rootAddr.get(key);
            if (value != null) {
                dwellingAddr.put(key, value);
            }
        }
        // prism-next's Flood validator requires typeCode at this path. Fall back to
        // MAILING_ADDRESS if the root address didn't carry one — matches the value
        // already set by the Home/root payload builders.
        if (!dwellingAddr.containsKey('typeCode')) {
            dwellingAddr.put('typeCode', 'MAILING_ADDRESS');
        }
        location.put('address', dwellingAddr);
    }

    private static Boolean addressesMatch(VRNA__Policy__c home, VRNA__Policy__c flood) {
        return stringEquals(home.Risk_Address__Street__s, flood.Risk_Address__Street__s) &&
            stringEquals(home.Risk_Address__City__s, flood.Risk_Address__City__s) &&
            stringEquals(home.Risk_Address__StateCode__s, flood.Risk_Address__StateCode__s) &&
            stringEquals(home.Risk_Address__PostalCode__s, flood.Risk_Address__PostalCode__s);
    }

    private static Boolean stringEquals(String a, String b) {
        return a == null ? b == null : a.equals(b);
    }

    /**
     * Bulk updates VRNA__Effective_Date__c across multiple policies.
     * Input: policyId → ISO date string (yyyy-MM-dd).
     */
    public static void saveEffectiveDates(Map<String, String> effectiveDateByPolicyId) {
        if (effectiveDateByPolicyId == null || effectiveDateByPolicyId.isEmpty()) {
            return;
        }
        List<VRNA__Policy__c> toUpdate = new List<VRNA__Policy__c>();
        Map<Id, Date> newDateByHomeId = new Map<Id, Date>();
        for (String policyId : effectiveDateByPolicyId.keySet()) {
            String dateStr = effectiveDateByPolicyId.get(policyId);
            if (String.isBlank(policyId) || String.isBlank(dateStr)) {
                continue;
            }
            Date parsed = Date.valueOf(dateStr);
            toUpdate.add(new VRNA__Policy__c(Id = policyId, VRNA__Effective_Date__c = parsed));
            newDateByHomeId.put((Id) policyId, parsed);
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
            // Keep paired Flood policies in lockstep with their Home's effective date.
            // Non-Homeowners policies in the input are filtered out inside the helper.
            syncFloodEffectiveDatesFromHomes(newDateByHomeId);
        }
    }

    /**
     * Single-Home convenience wrapper around syncFloodEffectiveDatesFromHomes.
     * Re-queries the Home for its current effective date so callers don't need
     * to pass it in. Used from submitQuote after the past-date auto-correction.
     */
    public static void syncFloodEffectiveDateFromHome(Id homePolicyId) {
        if (homePolicyId == null) {
            return;
        }
        List<VRNA__Policy__c> homes = RI_RatingMasterSelector.queryPoliciesForFloodBundle(new List<Id>{ homePolicyId });
        if (homes.isEmpty() || homes[0].VRNA__Effective_Date__c == null) {
            return;
        }
        syncFloodEffectiveDatesFromHomes(new Map<Id, Date>{ homePolicyId => homes[0].VRNA__Effective_Date__c });
    }

    /**
     * For each Home policy ID in the input, finds its paired Flood policy
     * (same account, same Risk Address, non-written) and syncs its
     * VRNA__Effective_Date__c. Non-Homeowners inputs are skipped. Only
     * invoked from rating master flows — never from a generic trigger.
     */
    private static void syncFloodEffectiveDatesFromHomes(Map<Id, Date> newDateByHomeId) {
        if (newDateByHomeId == null || newDateByHomeId.isEmpty()) {
            return;
        }
        List<VRNA__Policy__c> homes = RI_RatingMasterSelector.queryPoliciesForFloodBundle(
            new List<Id>(newDateByHomeId.keySet())
        );
        List<VRNA__Policy__c> floodsToUpdate = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c home : homes) {
            if (!'Homeowners'.equalsIgnoreCase(home.VRNA__Policy_Type__c)) {
                continue;
            }
            if (home.VRNA__Account__c == null || String.isBlank(home.Risk_Address__Street__s)) {
                continue;
            }
            Date newDate = newDateByHomeId.get(home.Id);
            if (newDate == null) {
                continue;
            }
            VRNA__Policy__c flood = RI_RatingMasterSelector.queryFloodPolicyByAccountAndAddress(
                home.VRNA__Account__c,
                home.Risk_Address__Street__s,
                home.Risk_Address__City__s,
                home.Risk_Address__StateCode__s,
                home.Risk_Address__PostalCode__s
            );
            if (flood != null && flood.VRNA__Effective_Date__c != newDate) {
                flood.VRNA__Effective_Date__c = newDate;
                floodsToUpdate.add(flood);
            }
        }
        if (!floodsToUpdate.isEmpty()) {
            update floodsToUpdate;
        }
    }

    /**
     * Persists the user-edited Risk Address back onto each policy. Any policy
     * whose address actually changed is updated; for Homeowners policies,
     * the paired Flood (matched by the OLD Risk Address + account + non-written)
     * is migrated to the NEW address so the pairing invariant holds.
     *
     * Only invoked from this flow (multi-confirm modal) — not from a generic
     * trigger. If no paired Flood exists at the old address, nothing extra
     * happens here; `prepareFloodBundlesForPolicies` will create one at the
     * new address when the user clicks Confirm.
     */
    public static void saveRiskAddresses(Map<String, Map<String, String>> addressByPolicyId) {
        if (addressByPolicyId == null || addressByPolicyId.isEmpty()) {
            return;
        }
        List<Id> policyIds = new List<Id>();
        for (String pid : addressByPolicyId.keySet()) {
            if (String.isNotBlank(pid)) {
                policyIds.add((Id) pid);
            }
        }
        if (policyIds.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Policy__c> byId = new Map<Id, VRNA__Policy__c>(
            RI_RatingMasterSelector.queryPoliciesForFloodBundle(policyIds)
        );

        List<VRNA__Policy__c> homeUpdates = new List<VRNA__Policy__c>();
        Map<Id, Map<String, String>> oldAddressByHomeId = new Map<Id, Map<String, String>>();
        // County-only changes (address unchanged) need a parallel track:
        // the Home update still happens, but we must NOT trigger the Flood
        // address migration or QR-abandon side effects — those are reserved
        // for true address changes.
        Map<Id, String> countyOnlyByHomeId = new Map<Id, String>();

        for (String pidStr : addressByPolicyId.keySet()) {
            Id pid = (Id) pidStr;
            VRNA__Policy__c policy = byId.get(pid);
            if (policy == null) {
                continue;
            }
            Map<String, String> newAddr = addressByPolicyId.get(pidStr);
            if (newAddr == null) {
                continue;
            }
            Boolean addressChanged = !riskAddressMatches(policy, newAddr);
            String newCounty = newAddr.get('county');
            Boolean countyChanged = !stringEquals(policy.Risk_Address_County__c, newCounty);

            if (!addressChanged && !countyChanged) {
                continue;
            }

            if (addressChanged) {
                oldAddressByHomeId.put(
                    pid,
                    new Map<String, String>{
                        'street' => policy.Risk_Address__Street__s,
                        'city' => policy.Risk_Address__City__s,
                        'state' => policy.Risk_Address__StateCode__s,
                        'postalCode' => policy.Risk_Address__PostalCode__s
                    }
                );

                VRNA__Policy__c u = new VRNA__Policy__c(Id = pid);
                u.Risk_Address__Street__s = newAddr.get('street');
                u.Risk_Address__City__s = newAddr.get('city');
                u.Risk_Address__StateCode__s = newAddr.get('state');
                u.Risk_Address__PostalCode__s = newAddr.get('postalCode');
                if (String.isNotBlank(newAddr.get('country'))) {
                    u.Risk_Address__CountryCode__s = normalizeCountryCode(newAddr.get('country'));
                }
                u.Risk_Address_County__c = newCounty;
                homeUpdates.add(u);
            } else {
                // County-only: address fields stay, just patch the county.
                countyOnlyByHomeId.put(pid, newCounty);
                homeUpdates.add(new VRNA__Policy__c(Id = pid, Risk_Address_County__c = newCounty));
            }
        }

        if (homeUpdates.isEmpty()) {
            return;
        }
        update homeUpdates;

        // Any change — address OR county — invalidates the in-flight QR. The
        // address/county pair gets baked into each QR's JSON_Payload__c at
        // startQuoting and Phoenix won't accept a mid-flow swap, so we abandon
        // every open QR for the touched policies and let the next quoting
        // session create fresh QRs against the new values.
        Set<Id> policyIdsToReset = new Set<Id>();
        policyIdsToReset.addAll(oldAddressByHomeId.keySet());
        policyIdsToReset.addAll(countyOnlyByHomeId.keySet());

        Set<Id> migratedFloodIds = syncFloodAddressesFromHomes(oldAddressByHomeId, addressByPolicyId, byId);
        policyIdsToReset.addAll(migratedFloodIds);

        Set<Id> countyMirroredFloodIds = syncFloodCountyFromHomes(countyOnlyByHomeId, byId);
        policyIdsToReset.addAll(countyMirroredFloodIds);

        abandonQuoteRequestsForPolicies(policyIdsToReset);
    }

    /**
     * For each Home whose county changed but whose address did NOT, find the
     * paired Flood by the (unchanged) address and update only its county.
     * Returns the Set of Flood policy Ids that were touched so callers can
     * include them in the QR-abandon sweep (county is a contracting input on
     * the carrier payload, so any change invalidates the in-flight QR).
     */
    private static Set<Id> syncFloodCountyFromHomes(Map<Id, String> countyByHomeId, Map<Id, VRNA__Policy__c> homeById) {
        Set<Id> mirroredFloodIds = new Set<Id>();
        if (countyByHomeId == null || countyByHomeId.isEmpty()) {
            return mirroredFloodIds;
        }
        List<VRNA__Policy__c> floodUpdates = new List<VRNA__Policy__c>();
        for (Id homeId : countyByHomeId.keySet()) {
            VRNA__Policy__c home = homeById.get(homeId);
            if (home == null || !'Homeowners'.equalsIgnoreCase(home.VRNA__Policy_Type__c)) {
                continue;
            }
            if (home.VRNA__Account__c == null || String.isBlank(home.Risk_Address__Street__s)) {
                continue;
            }
            VRNA__Policy__c flood = RI_RatingMasterSelector.queryFloodPolicyByAccountAndAddress(
                home.VRNA__Account__c,
                home.Risk_Address__Street__s,
                home.Risk_Address__City__s,
                home.Risk_Address__StateCode__s,
                home.Risk_Address__PostalCode__s
            );
            if (flood == null) {
                continue;
            }
            floodUpdates.add(new VRNA__Policy__c(Id = flood.Id, Risk_Address_County__c = countyByHomeId.get(homeId)));
            mirroredFloodIds.add(flood.Id);
        }
        if (!floodUpdates.isEmpty()) {
            update floodUpdates;
        }
        return mirroredFloodIds;
    }

    private static Boolean riskAddressMatches(VRNA__Policy__c p, Map<String, String> addr) {
        return stringEquals(p.Risk_Address__Street__s, addr.get('street')) &&
            stringEquals(p.Risk_Address__City__s, addr.get('city')) &&
            stringEquals(p.Risk_Address__StateCode__s, addr.get('state')) &&
            stringEquals(p.Risk_Address__PostalCode__s, addr.get('postalCode'));
    }

    // lightning-input-address's Google autocomplete populates Country with the
    // full country name ('United States') when a user picks a suggestion, but
    // Risk_Address__CountryCode__s stores the ISO short code ('US'). Normalize
    // known full-name inputs to the code so saves don't hit picklist errors.
    private static final Map<String, String> COUNTRY_NAME_TO_CODE = new Map<String, String>{
        'united states' => 'US',
        'united states of america' => 'US',
        'usa' => 'US',
        'u.s.a.' => 'US',
        'u.s.' => 'US',
        'canada' => 'CA'
    };

    private static String normalizeCountryCode(String raw) {
        if (String.isBlank(raw)) {
            return raw;
        }
        String trimmed = raw.trim();
        // Already a 2-3 char code — just upper-case it.
        if (trimmed.length() <= 3) {
            return trimmed.toUpperCase();
        }
        String key = trimmed.toLowerCase();
        return COUNTRY_NAME_TO_CODE.containsKey(key) ? COUNTRY_NAME_TO_CODE.get(key) : trimmed;
    }

    /**
     * For each Home whose Risk Address changed, look up the paired Flood by the
     * OLD address (same account, non-written). If found, migrate it to the NEW
     * address. If not found, do nothing — Flood creation is handled later by
     * prepareFloodBundlesForPolicies using the new address.
     */
    private static Set<Id> syncFloodAddressesFromHomes(
        Map<Id, Map<String, String>> oldAddressByHomeId,
        Map<String, Map<String, String>> newAddressByPolicyId,
        Map<Id, VRNA__Policy__c> homeById
    ) {
        Set<Id> migratedFloodIds = new Set<Id>();
        if (oldAddressByHomeId == null || oldAddressByHomeId.isEmpty()) {
            return migratedFloodIds;
        }
        List<VRNA__Policy__c> floodUpdates = new List<VRNA__Policy__c>();
        for (Id homeId : oldAddressByHomeId.keySet()) {
            VRNA__Policy__c home = homeById.get(homeId);
            if (home == null) {
                continue;
            }
            if (!'Homeowners'.equalsIgnoreCase(home.VRNA__Policy_Type__c)) {
                continue;
            }
            if (home.VRNA__Account__c == null) {
                continue;
            }
            Map<String, String> oldAddr = oldAddressByHomeId.get(homeId);
            Map<String, String> newAddr = newAddressByPolicyId.get(homeId);
            if (oldAddr == null || newAddr == null) {
                continue;
            }
            if (String.isBlank(oldAddr.get('street'))) {
                continue;
            }

            VRNA__Policy__c flood = RI_RatingMasterSelector.queryFloodPolicyByAccountAndAddress(
                home.VRNA__Account__c,
                oldAddr.get('street'),
                oldAddr.get('city'),
                oldAddr.get('state'),
                oldAddr.get('postalCode')
            );
            if (flood == null) {
                continue;
            }
            VRNA__Policy__c u = new VRNA__Policy__c(Id = flood.Id);
            u.Risk_Address__Street__s = newAddr.get('street');
            u.Risk_Address__City__s = newAddr.get('city');
            u.Risk_Address__StateCode__s = newAddr.get('state');
            u.Risk_Address__PostalCode__s = newAddr.get('postalCode');
            if (String.isNotBlank(newAddr.get('country'))) {
                u.Risk_Address__CountryCode__s = normalizeCountryCode(newAddr.get('country'));
            }
            u.Risk_Address_County__c = newAddr.get('county');
            floodUpdates.add(u);
            migratedFloodIds.add(flood.Id);
        }
        if (!floodUpdates.isEmpty()) {
            update floodUpdates;
        }
        return migratedFloodIds;
    }

    /**
     * Abandons every non-completed Quote_Request__c tied to the given policy IDs.
     * Invoked from saveRiskAddresses when a Home's (or paired Flood's) Risk Address
     * changes, so the next quoting session picks up a fresh QR instead of reusing
     * one whose state/question answers were tied to the old address.
     */
    private static void abandonQuoteRequestsForPolicies(Set<Id> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return;
        }
        List<Quote_Request__c> openQrs = [
            SELECT Id
            FROM Quote_Request__c
            WHERE Policy__c IN :policyIds AND Status__c NOT IN ('Completed', 'Abandoned')
        ];
        if (openQrs.isEmpty()) {
            return;
        }
        for (Quote_Request__c qr : openQrs) {
            qr.Status__c = 'Abandoned';
        }
        update openQrs;
    }

    /**
     * Creates a Quote_Request__c and returns question headers for the LOB.
     */
    public static RI_RatingMasterDTO.StartQuotingResult startQuoting(
        String policyId,
        List<String> carrierCodes,
        Boolean isFullQuote,
        Map<String, String> addressData,
        List<String> floodCarrierCodes
    ) {
        VRNA__Policy__c policy = RI_RatingMasterSelector.queryPolicy(policyId);
        if (policy == null) {
            throw new AuraHandledException('Policy not found: ' + policyId);
        }

        String lobCode = RI_RatingMasterDTO.toLobCode(policy.VRNA__Policy_Type__c);
        // State must reach Phoenix or the Flood question fetch is rejected with
        // "State information is required." The issuing-state picklist is frequently blank
        // on Flood policies, and standalone quoting never runs the address-confirmation
        // step that would supply addressData.state — so fall back to the policy's risk
        // address state, which is the authoritative source the resume path already uses
        // via buildAddressNode (VRNA-12416).
        String state = resolveQuotingState(policy, addressData);
        String carrierCodesStr = String.join(carrierCodes, ',');

        // Build initial JSON payload with address + carriers (Phoenix needs this for first question fetch)
        String initialPayload = buildInitialPayload(carrierCodes, addressData, state, isFullQuote);

        // Create Quote_Request__c with the initial payload
        Quote_Request__c qr = RI_RatingMasterSelector.createQuoteRequest(
            policyId,
            lobCode,
            state,
            carrierCodesStr,
            isFullQuote
        );
        // Save the initial payload and mark stage. Stash the user-selected Flood carrier
        // codes (if any) under _floodCarrierCodes so they survive resume and can be applied
        // to the paired Flood Quote_Request__c at confirm/submit time. Stripped before
        // sending to Phoenix or Prism (same pattern as _formEntryData).
        qr.JSON_Payload__c = stashFloodCarrierCodes(initialPayload, floodCarrierCodes);
        qr.Last_Stage__c = 'Carrier Selection';
        // Link the user-selected Property__c so Phase 2 prefill prefers that specific record.
        // addressData may carry 'selectedPropertyId' when the user chose from the dropdown.
        if (addressData != null && String.isNotBlank(addressData.get('selectedPropertyId'))) {
            qr.Property__c = addressData.get('selectedPropertyId');
        }
        update qr;

        // Fetch question headers from metadata, filtered by full quote flag
        List<Question_Display_Screen__mdt> headers = RI_RatingMasterSelector.queryQuestionHeaders(lobCode, isFullQuote);

        RI_RatingMasterDTO.StartQuotingResult result = new RI_RatingMasterDTO.StartQuotingResult();
        result.quoteRequestId = qr.Id;
        result.headers = new List<RI_RatingMasterDTO.QuestionHeaderWrapper>();

        for (Question_Display_Screen__mdt h : headers) {
            RI_RatingMasterDTO.QuestionHeaderWrapper hw = new RI_RatingMasterDTO.QuestionHeaderWrapper();
            hw.apiName = h.API_Name__c;
            hw.label = h.MasterLabel;
            hw.priority = Integer.valueOf(h.Priority__c);
            result.headers.add(hw);
        }

        return result;
    }

    /**
     * Builds the initial JSON payload that Phoenix needs for the first question fetch.
     * Includes full address and carrier codes.
     */
    /**
     * Resolves the state Phoenix requires for the question fetch, in priority order:
     *   1. Policy issuing-state picklist (authoritative when set — the working Home case).
     *   2. User-confirmed risk address state from the LWC (home-bundle confirmation flow).
     *   3. Policy risk address state (server-side, reliable fallback for standalone Flood
     *      quoting, which never runs the confirmation step). (VRNA-12416)
     */
    private static String resolveQuotingState(VRNA__Policy__c policy, Map<String, String> addressData) {
        String state = policy != null ? policy.VRNA__Policy_Issuing_State_picklist__c : null;
        if (String.isBlank(state) && addressData != null) {
            state = addressData.get('state');
        }
        if (String.isBlank(state) && policy != null) {
            state = policy.Risk_Address__StateCode__s;
        }
        return state;
    }

    private static String buildInitialPayload(
        List<String> carrierCodes,
        Map<String, String> addressData,
        String state,
        Boolean isFullQuote
    ) {
        Map<String, Object> payload = new Map<String, Object>();

        // Address — Phoenix requires line1, city, stateOrProvinceCode, postalCode, typeCode.
        // `state` is already resolved by resolveQuotingState (issuing picklist → confirmed
        // address → risk address state), so Flood fetches always carry it (VRNA-12416).
        Map<String, String> address = new Map<String, String>();
        address.put('stateOrProvinceCode', state);
        address.put('typeCode', 'MAILING_ADDRESS');
        if (addressData != null) {
            if (addressData.containsKey('street')) {
                address.put('line1', addressData.get('street'));
            }
            if (addressData.containsKey('city')) {
                address.put('city', addressData.get('city'));
            }
            if (addressData.containsKey('postalCode')) {
                address.put('postalCode', addressData.get('postalCode'));
            }
            if (addressData.containsKey('county')) {
                address.put('county', addressData.get('county'));
            }
        }
        payload.put('address', address);

        // Carriers — Phoenix needs `fullQuote` on each entry to decide whether to
        // return the full question set or just the Quick Quote subset. Omitting
        // it defaulted Phoenix to the smaller set and caused blank headers on
        // first visit until submit rebuilt the payload with the flag included.
        List<Map<String, Object>> carriers = new List<Map<String, Object>>();
        Boolean fullQuote = isFullQuote == true;
        for (String code : carrierCodes) {
            carriers.add(new Map<String, Object>{ 'code' => code.trim(), 'fullQuote' => fullQuote });
        }
        payload.put('carriers', carriers);

        return JSON.serialize(payload);
    }

    /**
     * Returns carrier data for both tables based on the selected policy.
     * Orchestrates: Phoenix API → Carrier_Attribute__c → Credentials → Appointments → Market Share.
     */
    public static RI_RatingMasterDTO.CarrierDataWrapper getCarrierDataForPolicy(String policyId) {
        // Step 1: Read policy
        VRNA__Policy__c policy = RI_RatingMasterSelector.queryPolicy(policyId);
        if (policy == null) {
            throw new AuraHandledException('Policy not found: ' + policyId);
        }

        String policyType = policy.VRNA__Policy_Type__c;
        String state = policy.VRNA__Policy_Issuing_State_picklist__c;
        String department = policy.VRNA__Department__c;
        String lobCode = RI_RatingMasterDTO.toLobCode(policyType);

        // Step 2: Phoenix API — get available carriers. Wrapped so a Phoenix failure (outage,
        // or an LOB Phoenix doesn't support — e.g. Dwelling Fire, Condominium, Renters) does
        // NOT blank the whole carrier view. On failure the rater table simply comes back empty
        // (no Phoenix-quotable carriers); the explore/market table is independent of Phoenix and
        // still renders. Previously an unsupported-LOB 4xx threw a CalloutException that aborted
        // this method, so the page showed "No markets available" even when market carriers exist.
        List<RI_RatingMasterDTO.PhoenixCarrier> phoenixCarriers = new List<RI_RatingMasterDTO.PhoenixCarrier>();
        try {
            phoenixCarriers = RI_RatingMasterPhoenixService.getCarriers(lobCode, state);
        } catch (Exception phoenixEx) {
            System.debug(
                LoggingLevel.WARN,
                '[RatingMaster] Phoenix getCarriers failed (lob=' +
                    lobCode +
                    ', state=' +
                    state +
                    ') — rater table will be empty, explore/market still renders: ' +
                    phoenixEx.getMessage()
            );
        }
        Set<String> phoenixCodes = RI_RatingMasterPhoenixService.extractCarrierCodes(phoenixCarriers);

        // Build a map of Phoenix carrier data for logo/name enrichment
        Map<String, RI_RatingMasterDTO.PhoenixCarrier> phoenixMap = new Map<String, RI_RatingMasterDTO.PhoenixCarrier>();
        for (RI_RatingMasterDTO.PhoenixCarrier pc : phoenixCarriers) {
            phoenixMap.put(pc.carrierCode, pc);
        }

        // Step 3: Salesforce — rater carriers (Phoenix intersection)
        List<Carrier_Attribute__c> raterAttributes = RI_RatingMasterSelector.queryRaterCarriers(
            phoenixCodes,
            state,
            policyType,
            department
        );

        // Step 4: Salesforce — explore (market) carriers. Purely the non-rater set
        // (Rater_Available__c = FALSE) and intentionally independent of Phoenix: the Phoenix
        // carrier filter applies ONLY to the rater table above. (Previously this also appended
        // queryRaterCarriersNotInPhoenix, letting the live Phoenix response shape the market
        // table — that Phoenix dependency has been removed.)
        List<Carrier_Attribute__c> exploreAttributes = RI_RatingMasterSelector.queryExploreCarriers(
            state,
            policyType,
            department
        );

        // Dedup the explore (market) set by carrier Account, mirroring the legacy
        // ri_MarketAccessTable controller (RI_FilteredCarrierLibraryController.getAvailableCarriers),
        // which collapses multiple Carrier_Attribute__c rows for the same Carrier__c into one.
        // Some carriers have several attribute rows in a single scope (e.g. different DP-form
        // Tags__c values), so without this the market table would render duplicate rows for the
        // same carrier. Using a seen-set keeps the first row per Account and preserves the
        // query's ORDER BY Rating__c DESC.
        Set<Id> seenExploreCarrierIds = new Set<Id>();
        List<Carrier_Attribute__c> dedupedExplore = new List<Carrier_Attribute__c>();
        for (Carrier_Attribute__c ca : exploreAttributes) {
            if (seenExploreCarrierIds.add(ca.Carrier__c)) {
                dedupedExplore.add(ca);
            }
        }
        exploreAttributes = dedupedExplore;

        // Step 5: Collect all carrier account IDs + carrier codes for batch queries
        Set<Id> allCarrierAccountIds = new Set<Id>();
        Set<String> raterCarrierCodes = new Set<String>();
        for (Carrier_Attribute__c ca : raterAttributes) {
            allCarrierAccountIds.add(ca.Carrier__c);
            if (String.isNotBlank(ca.Quoting_Carrier_Code__c)) {
                raterCarrierCodes.add(ca.Quoting_Carrier_Code__c);
            }
        }
        for (Carrier_Attribute__c ca : exploreAttributes) {
            allCarrierAccountIds.add(ca.Carrier__c);
        }

        // Step 6: Credentials (rater carriers only) — delegate to existing quoting flow so the
        // check is scoped by state + LOB (same source used by Market Access / quotingCarriers).
        Set<String> credentialedCodes = buildCredentialedCarrierCodes(policyType, state, raterCarrierCodes);

        // Step 7: Appointments — reuse RNQ status engine so display states match Market Access pattern
        Map<Id, RI_RNQ_AppointmentRequestDto> appointmentMap = buildAppointmentMap(allCarrierAccountIds, state);

        // Step 8: Market share
        Map<Id, Decimal> marketShareMap = buildMarketShareMap(allCarrierAccountIds, policyType, state);

        // Step 9: Merge into CarrierRows
        RI_RatingMasterDTO.CarrierDataWrapper wrapper = new RI_RatingMasterDTO.CarrierDataWrapper();

        wrapper.raterCarriers = buildCarrierRows(
            raterAttributes,
            phoenixMap,
            credentialedCodes,
            appointmentMap,
            marketShareMap,
            true
        );

        wrapper.exploreCarriers = buildCarrierRows(
            exploreAttributes,
            phoenixMap,
            new Set<String>(),
            appointmentMap,
            marketShareMap,
            false
        );

        // Flood section — only when the parent policy is Homeowners. Flood is auto-bundled
        // with Home; the LWC renders this as a paired carrier table so the agent can pick
        // which Flood carriers to quote (and manage their credentials) before submitting.
        wrapper.floodCarriers = new List<RI_RatingMasterDTO.CarrierRow>();
        if ('Homeowners'.equalsIgnoreCase(policyType)) {
            wrapper.floodCarriers = buildFloodCarrierRows(state, department);
        }

        return wrapper;
    }

    private static List<RI_RatingMasterDTO.CarrierRow> buildFloodCarrierRows(String state, String department) {
        List<RI_RatingMasterDTO.PhoenixCarrier> floodPhoenixCarriers = RI_RatingMasterPhoenixService.getCarriers(
            'FLOOD',
            state
        );
        if (floodPhoenixCarriers == null || floodPhoenixCarriers.isEmpty()) {
            return new List<RI_RatingMasterDTO.CarrierRow>();
        }
        Set<String> floodPhoenixCodes = RI_RatingMasterPhoenixService.extractCarrierCodes(floodPhoenixCarriers);
        Map<String, RI_RatingMasterDTO.PhoenixCarrier> floodPhoenixMap = new Map<String, RI_RatingMasterDTO.PhoenixCarrier>();
        for (RI_RatingMasterDTO.PhoenixCarrier pc : floodPhoenixCarriers) {
            floodPhoenixMap.put(pc.carrierCode, pc);
        }

        List<Carrier_Attribute__c> floodAttributes = RI_RatingMasterSelector.queryRaterCarriers(
            floodPhoenixCodes,
            state,
            'Flood',
            department
        );
        if (floodAttributes.isEmpty()) {
            return new List<RI_RatingMasterDTO.CarrierRow>();
        }

        Set<Id> floodCarrierAccountIds = new Set<Id>();
        Set<String> floodCarrierCodes = new Set<String>();
        for (Carrier_Attribute__c ca : floodAttributes) {
            floodCarrierAccountIds.add(ca.Carrier__c);
            if (String.isNotBlank(ca.Quoting_Carrier_Code__c)) {
                floodCarrierCodes.add(ca.Quoting_Carrier_Code__c);
            }
        }

        Set<String> floodCredentialedCodes = buildCredentialedCarrierCodes('Flood', state, floodCarrierCodes);
        Map<Id, RI_RNQ_AppointmentRequestDto> floodAppointmentMap = buildAppointmentMap(floodCarrierAccountIds, state);
        Map<Id, Decimal> floodMarketShareMap = buildMarketShareMap(floodCarrierAccountIds, 'Flood', state);

        return buildCarrierRows(
            floodAttributes,
            floodPhoenixMap,
            floodCredentialedCodes,
            floodAppointmentMap,
            floodMarketShareMap,
            true
        );
    }

    // ── Private Builders ──

    private static List<RI_RatingMasterDTO.CarrierRow> buildCarrierRows(
        List<Carrier_Attribute__c> attributes,
        Map<String, RI_RatingMasterDTO.PhoenixCarrier> phoenixMap,
        Set<String> credentialedCodes,
        Map<Id, RI_RNQ_AppointmentRequestDto> appointmentMap,
        Map<Id, Decimal> marketShareMap,
        Boolean includeCredentials
    ) {
        List<RI_RatingMasterDTO.CarrierRow> rows = new List<RI_RatingMasterDTO.CarrierRow>();
        for (Carrier_Attribute__c ca : attributes) {
            RI_RatingMasterDTO.CarrierRow row = new RI_RatingMasterDTO.CarrierRow();
            row.id = ca.Id;
            row.carrierAccountId = ca.Carrier__c;
            row.name = ca.Carrier__r.Name;
            row.carrierCode = ca.Quoting_Carrier_Code__c;
            row.commission = ca.Commission_Percent__c;
            row.commissionStatement = ca.Carrier__r.Commission_Percentage__c;
            row.portalUrl = ca.Carrier__r.Carrier_Portal_URL__c;
            row.rating = ca.Rating__c;
            row.promotions = ca.Promotions__c;

            // Phoenix enrichment (logo)
            if (phoenixMap.containsKey(ca.Quoting_Carrier_Code__c)) {
                row.logoUrl = phoenixMap.get(ca.Quoting_Carrier_Code__c).carrierLogo;
            } else {
                row.logoUrl = ca.Carrier__r.VRNA__Company_Logo_URL__c;
            }

            // Appointment status — default to Request Now when no record exists
            RI_RNQ_AppointmentRequestDto apptDto = appointmentMap.get(ca.Carrier__c);
            if (apptDto != null) {
                row.appointmentStatus = apptDto.appointmentStatus;
                row.setRequest = apptDto.setRequest;
            } else {
                row.appointmentStatus = APPT_STATUS_REQUEST_NOW;
                row.setRequest = true;
            }
            row.isAppointed = (row.appointmentStatus == APPT_STATUS_APPOINTED);

            // Market share → popularity
            row.popularity = marketShareMap.containsKey(ca.Carrier__c) ? marketShareMap.get(ca.Carrier__c) : 0;

            // Credential status (rater table only)
            if (includeCredentials) {
                row.hasCredential = credentialedCodes.contains(ca.Quoting_Carrier_Code__c);
            }

            rows.add(row);
        }
        return rows;
    }

    private static Set<String> buildCredentialedCarrierCodes(
        String policyType,
        String state,
        Set<String> raterCarrierCodes
    ) {
        // Source-of-truth = Agent_Carrier_Credential__c (where RI_RMCredentialService.save writes
        // and where RI_RMPayloadGenerator reads at quote time). Reading from Enigma here would
        // disagree with what the modal just persisted and the row would stay on "Set Login".
        return RI_RatingMasterSelector.queryCredentialedCarrierCodes(
            UserInfo.getUserId(),
            state,
            policyType,
            raterCarrierCodes
        );
    }

    private static Map<Id, RI_RNQ_AppointmentRequestDto> buildAppointmentMap(Set<Id> carrierAccountIds, String state) {
        Map<Id, RI_RNQ_AppointmentRequestDto> result = new Map<Id, RI_RNQ_AppointmentRequestDto>();
        if (carrierAccountIds.isEmpty()) {
            return result;
        }
        List<String> idList = new List<String>();
        for (Id cid : carrierAccountIds) {
            idList.add(String.valueOf(cid));
        }
        for (RI_RNQ_AppointmentRequestDto dto : RI_RNQCarrierAppointment.getCarrierAppointmentRequests(idList, state)) {
            if (dto != null && dto.carrierAccountId != null) {
                result.put((Id) dto.carrierAccountId, dto);
            }
        }
        return result;
    }

    private static Map<Id, Decimal> buildMarketShareMap(Set<Id> carrierAccountIds, String policyType, String state) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();
        if (carrierAccountIds.isEmpty()) {
            return result;
        }
        for (
            Policy_Market_Share__c pms : RI_RatingMasterSelector.queryMarketShare(carrierAccountIds, policyType, state)
        ) {
            result.put(pms.Account__c, pms.Market_Share__c);
        }
        return result;
    }
}
