/**
 * Service layer for Rating Master.
 * Orchestrates Phoenix API + Salesforce data and merges results for the LWC.
 */
public with sharing class RI_RatingMasterService {
    // Appointment status mapping — maps Appointment__c.Carrier_Appointment_Status__c to UI display
    private static final Set<String> APPOINTED_STATUSES = new Set<String>{
        'Completed; Appointed',
        'Completed; Just in Time Appointment',
        'Completed; Login Only Sent'
    };
    private static final Set<String> IN_PROGRESS_STATUSES = new Set<String>{
        'Applied',
        'Followed Up',
        'Initiated',
        'Not Started'
    };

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
            System.debug('[RatingMaster] No existing session for policy ' + policyId);
            return session;
        }

        session.hasExistingSession = true;
        session.quoteRequestId = qr.Id;
        session.lastStage = qr.Last_Stage__c;
        session.status = qr.Status__c;
        session.carrierCodes = qr.Carrier_Codes__c;
        session.isFullQuote = qr.Quick_Quote__c != true;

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

        System.debug(
            '[RatingMaster] Existing session found: QR=' +
                qr.Id +
                ', lastStage=' +
                qr.Last_Stage__c +
                ', resumeIndex=' +
                session.resumeHeaderIndex
        );
        return session;
    }

    /**
     * Updates carrier codes and full quote flag on an existing Quote_Request__c.
     * Also updates the carriers array in JSON_Payload__c.
     */
    public static List<RI_RatingMasterDTO.QuestionHeaderWrapper> updateQuoteRequestCarriers(
        String quoteRequestId,
        List<String> carrierCodes,
        Boolean isFullQuote
    ) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found: ' + quoteRequestId);
        }

        String carrierCodesStr = String.join(carrierCodes, ',');
        qr.Carrier_Codes__c = carrierCodesStr;
        qr.Quick_Quote__c = !isFullQuote;

        // Update carriers array in JSON_Payload__c
        if (String.isNotBlank(qr.JSON_Payload__c)) {
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(qr.JSON_Payload__c);
            List<Map<String, String>> carriers = new List<Map<String, String>>();
            for (String code : carrierCodes) {
                carriers.add(new Map<String, String>{ 'code' => code.trim() });
            }
            payload.put('carriers', carriers);
            qr.JSON_Payload__c = JSON.serialize(payload);
        }

        update qr;
        System.debug('[RatingMaster] Updated QR carriers: ' + carrierCodesStr + ', fullQuote: ' + isFullQuote);

        // Return refreshed headers based on current isFullQuote flag
        String lobCode = qr.Line_of_Business_Type__c;
        List<Question_Display_Screen__mdt> headerRecords = RI_RatingMasterSelector.queryQuestionHeaders(lobCode, isFullQuote);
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
            RI_RatingMasterDTO.MultiPolicyConfirmation item = new RI_RatingMasterDTO.MultiPolicyConfirmation();
            item.policyId = p.Id;
            item.policyName = p.Name;
            item.policyType = p.VRNA__Policy_Type__c;
            item.lobCode = RI_RatingMasterDTO.toLobCode(p.VRNA__Policy_Type__c);
            item.effectiveDate = p.VRNA__Effective_Date__c != null
                ? String.valueOf(p.VRNA__Effective_Date__c)
                : null;
            if (item.lobCode == 'AUTO') {
                item.lobWarning = 'Carriers quote up to 1 month ahead for auto policies.';
            } else if (item.lobCode == 'HOME' || item.lobCode == 'FLOOD') {
                item.lobWarning = 'Carriers quote up to 6 months ahead for home policies.';
            }
            item.addresses = new List<RI_RatingMasterDTO.AddressOption>();

            // Risk Address — only if the Policy has Risk_Address__Street__s populated
            if (String.isNotBlank(p.Risk_Address__Street__s)) {
                RI_RatingMasterDTO.AddressOption risk = new RI_RatingMasterDTO.AddressOption();
                risk.type = 'RISK';
                risk.label = 'Risk Address';
                risk.street = p.Risk_Address__Street__s;
                risk.city = p.Risk_Address__City__s;
                risk.state = p.Risk_Address__StateCode__s;
                risk.postalCode = p.Risk_Address__PostalCode__s;
                risk.country = p.Risk_Address__CountryCode__s;
                item.addresses.add(risk);
            }

            // Mailing Address — only if related Account has ShippingStreet populated
            if (p.VRNA__Account__r != null && String.isNotBlank(p.VRNA__Account__r.ShippingStreet)) {
                RI_RatingMasterDTO.AddressOption mail = new RI_RatingMasterDTO.AddressOption();
                mail.type = 'MAILING';
                mail.label = 'Mailing Address';
                mail.street = p.VRNA__Account__r.ShippingStreet;
                mail.city = p.VRNA__Account__r.ShippingCity;
                mail.state = p.VRNA__Account__r.ShippingStateCode;
                mail.postalCode = p.VRNA__Account__r.ShippingPostalCode;
                mail.country = p.VRNA__Account__r.ShippingCountryCode;
                item.addresses.add(mail);
            }

            results.add(item);
        }
        return results;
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
        for (String policyId : effectiveDateByPolicyId.keySet()) {
            String dateStr = effectiveDateByPolicyId.get(policyId);
            if (String.isBlank(policyId) || String.isBlank(dateStr)) {
                continue;
            }
            toUpdate.add(new VRNA__Policy__c(
                Id = policyId,
                VRNA__Effective_Date__c = Date.valueOf(dateStr)
            ));
        }
        System.debug('[RatingMaster] saveEffectiveDates — updating ' + toUpdate.size() + ' policies');
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    /**
     * Creates a Quote_Request__c and returns question headers for the LOB.
     */
    public static RI_RatingMasterDTO.StartQuotingResult startQuoting(
        String policyId,
        List<String> carrierCodes,
        Boolean isFullQuote,
        Map<String, String> addressData
    ) {
        VRNA__Policy__c policy = RI_RatingMasterSelector.queryPolicy(policyId);
        if (policy == null) {
            throw new AuraHandledException('Policy not found: ' + policyId);
        }

        String lobCode = RI_RatingMasterDTO.toLobCode(policy.VRNA__Policy_Type__c);
        String state = policy.VRNA__Policy_Issuing_State_picklist__c;
        String carrierCodesStr = String.join(carrierCodes, ',');

        System.debug(
            '[RatingMaster] startQuoting — LOB: ' +
                lobCode +
                ', state: ' +
                state +
                ', carriers: ' +
                carrierCodesStr +
                ', fullQuote: ' +
                isFullQuote
        );

        // Build initial JSON payload with address + carriers (Phoenix needs this for first question fetch)
        String initialPayload = buildInitialPayload(carrierCodes, addressData, state);

        // Create Quote_Request__c with the initial payload
        Quote_Request__c qr = RI_RatingMasterSelector.createQuoteRequest(
            policyId,
            lobCode,
            state,
            carrierCodesStr,
            isFullQuote
        );
        // Save the initial payload and mark stage
        qr.JSON_Payload__c = initialPayload;
        qr.Last_Stage__c = 'Carrier Selection';
        // Link the user-selected Property__c so Phase 2 prefill prefers that specific record.
        // addressData may carry 'selectedPropertyId' when the user chose from the dropdown.
        if (addressData != null && String.isNotBlank(addressData.get('selectedPropertyId'))) {
            qr.Property__c = addressData.get('selectedPropertyId');
        }
        update qr;
        System.debug('[RatingMaster] Quote_Request__c created with initial payload: ' + qr.Id);

        // Fetch question headers from metadata, filtered by full quote flag
        List<Question_Display_Screen__mdt> headers = RI_RatingMasterSelector.queryQuestionHeaders(lobCode, isFullQuote);
        System.debug('[RatingMaster] Question headers for ' + lobCode + ': ' + headers.size());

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
    private static String buildInitialPayload(
        List<String> carrierCodes,
        Map<String, String> addressData,
        String state
    ) {
        Map<String, Object> payload = new Map<String, Object>();

        // Address — Phoenix requires line1, city, stateOrProvinceCode, postalCode, typeCode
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

        // Carriers
        List<Map<String, String>> carriers = new List<Map<String, String>>();
        for (String code : carrierCodes) {
            carriers.add(new Map<String, String>{ 'code' => code.trim() });
        }
        payload.put('carriers', carriers);

        String result = JSON.serialize(payload);
        System.debug('[RatingMaster] Initial payload: ' + result);
        return result;
    }

    /**
     * Returns carrier data for both tables based on the selected policy.
     * Orchestrates: Phoenix API → Carrier_Attribute__c → Credentials → Appointments → Market Share.
     */
    public static RI_RatingMasterDTO.CarrierDataWrapper getCarrierDataForPolicy(String policyId) {
        // Step 1: Read policy
        System.debug('[RatingMaster] Step 1: Loading policy ' + policyId);
        VRNA__Policy__c policy = RI_RatingMasterSelector.queryPolicy(policyId);
        if (policy == null) {
            throw new AuraHandledException('Policy not found: ' + policyId);
        }

        String policyType = policy.VRNA__Policy_Type__c;
        String state = policy.VRNA__Policy_Issuing_State_picklist__c;
        String department = policy.VRNA__Department__c;
        String lobCode = RI_RatingMasterDTO.toLobCode(policyType);
        System.debug(
            '[RatingMaster] Policy loaded — type: ' +
                policyType +
                ', state: ' +
                state +
                ', dept: ' +
                department +
                ', lobCode: ' +
                lobCode
        );

        // Step 2: Phoenix API — get available carriers
        System.debug('[RatingMaster] Step 2: Calling Phoenix API for LOB=' + lobCode + ' state=' + state);
        List<RI_RatingMasterDTO.PhoenixCarrier> phoenixCarriers = RI_RatingMasterPhoenixService.getCarriers(
            lobCode,
            state
        );
        Set<String> phoenixCodes = RI_RatingMasterPhoenixService.extractCarrierCodes(phoenixCarriers);
        System.debug(
            '[RatingMaster] Phoenix returned ' +
                phoenixCarriers.size() +
                ' carriers (after integration type filter). Codes: ' +
                phoenixCodes
        );

        // Build a map of Phoenix carrier data for logo/name enrichment
        Map<String, RI_RatingMasterDTO.PhoenixCarrier> phoenixMap = new Map<String, RI_RatingMasterDTO.PhoenixCarrier>();
        for (RI_RatingMasterDTO.PhoenixCarrier pc : phoenixCarriers) {
            phoenixMap.put(pc.carrierCode, pc);
        }

        // Step 3: Salesforce — rater carriers (Phoenix intersection)
        System.debug(
            '[RatingMaster] Step 3: Querying Carrier_Attribute__c (rater=true) with ' +
                phoenixCodes.size() +
                ' Phoenix codes'
        );
        List<Carrier_Attribute__c> raterAttributes = RI_RatingMasterSelector.queryRaterCarriers(
            phoenixCodes,
            state,
            policyType,
            department
        );
        System.debug('[RatingMaster] Rater carriers found: ' + raterAttributes.size());

        // Step 4: Salesforce — explore carriers (no Phoenix requirement)
        System.debug('[RatingMaster] Step 4: Querying Carrier_Attribute__c (rater=false) for explore market');
        List<Carrier_Attribute__c> exploreAttributes = RI_RatingMasterSelector.queryExploreCarriers(
            state,
            policyType,
            department
        );
        System.debug('[RatingMaster] Explore carriers found: ' + exploreAttributes.size());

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
        System.debug(
            '[RatingMaster] Total unique carrier accounts: ' +
                allCarrierAccountIds.size() +
                ', rater codes for credential check: ' +
                raterCarrierCodes
        );

        // Step 6: Credentials (rater carriers only)
        System.debug('[RatingMaster] Step 6: Checking credentials for agent ' + UserInfo.getUserId());
        Set<String> credentialedCodes = RI_RatingMasterSelector.queryCredentialedCarrierCodes(
            UserInfo.getUserId(),
            raterCarrierCodes
        );
        System.debug('[RatingMaster] Carriers with credentials: ' + credentialedCodes);

        // Step 7: Appointments
        System.debug(
            '[RatingMaster] Step 7: Querying appointments for ' +
                allCarrierAccountIds.size() +
                ' carriers in state ' +
                state
        );
        Map<Id, Boolean> appointmentMap = buildAppointmentMap(allCarrierAccountIds, state);
        System.debug('[RatingMaster] Appointment statuses resolved: ' + appointmentMap.size());

        // Step 8: Market share
        System.debug('[RatingMaster] Step 8: Querying market share');
        Map<Id, Decimal> marketShareMap = buildMarketShareMap(allCarrierAccountIds, policyType, state);
        System.debug('[RatingMaster] Market share entries: ' + marketShareMap.size());

        // Step 9: Merge into CarrierRows
        System.debug('[RatingMaster] Step 9: Merging all data into carrier rows');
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

        System.debug(
            '[RatingMaster] Done — rater rows: ' +
                wrapper.raterCarriers.size() +
                ', explore rows: ' +
                wrapper.exploreCarriers.size()
        );
        return wrapper;
    }

    // ── Private Builders ──

    private static List<RI_RatingMasterDTO.CarrierRow> buildCarrierRows(
        List<Carrier_Attribute__c> attributes,
        Map<String, RI_RatingMasterDTO.PhoenixCarrier> phoenixMap,
        Set<String> credentialedCodes,
        Map<Id, Boolean> appointmentMap,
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

            // Appointment status
            row.isAppointed = appointmentMap.containsKey(ca.Carrier__c) ? appointmentMap.get(ca.Carrier__c) : false;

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

    private static Map<Id, Boolean> buildAppointmentMap(Set<Id> carrierAccountIds, String state) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();
        if (carrierAccountIds.isEmpty()) {
            return result;
        }
        for (Appointment__c appt : RI_RatingMasterSelector.queryAppointments(carrierAccountIds, state)) {
            String status = appt.Carrier_Appointment_Status__c;
            if (APPOINTED_STATUSES.contains(status)) {
                result.put(appt.Carrier__c, true);
            } else if (!result.containsKey(appt.Carrier__c) && IN_PROGRESS_STATUSES.contains(status)) {
                result.put(appt.Carrier__c, false);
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