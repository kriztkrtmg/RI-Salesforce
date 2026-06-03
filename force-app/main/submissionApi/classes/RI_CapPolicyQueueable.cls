/**
 * @description Async per-policy processor for the Submission API.
 *              Upserts VRNA__Policy__c and its children (coverages, locations,
 *              drivers, vehicles, property, proposed carriers) and appends per-policy
 *              result to the Submission__c envelope. One Queueable per policy to keep
 *              governor-limit headroom. Migrated to Submission__c in Phase 1
 *              (see ADR-011); the callback/webhook dispatch path was removed.
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.CognitiveComplexity, PMD.ExcessiveClassLength, PMD.ApexCRUDViolation')
public without sharing class RI_CapPolicyQueueable implements Queueable {
    private static final Map<String, String> OWNERSHIP_MAP = new Map<String, String>{
        'owned' => 'OWNNOPAYMENT',
        'financed' => 'OWNMAKINGPAYMENT',
        'leased' => 'LEASED'
    };
    private static final Map<String, String> LOB_TO_VRNA_TYPE = new Map<String, String>{
        'personal_auto' => 'Personal Auto',
        'homeowners' => 'Homeowners',
        'life' => 'Life',
        'commercial_auto' => 'Business Automobile',
        'bop' => 'BOP Liability',
        'general_liability' => 'General Liability',
        'commercial_property' => 'Commercial Property',
        'workers_compensation' => 'Worker\'s Compensation',
        'umbrella' => 'Commercial Umbrella',
        // schema v2: 'trucking' is now a department; the LOB code is 'trucker'.
        'trucker' => 'Truckers'
    };

    // CAP ingest creates new submissions at the Prospective stage. LOB family decides
    // which Prospective_*_LOB RecordType to use. Without an explicit assignment here,
    // an integration user that has no profile-level default Account/Policy RecordType
    // gets CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY on insert.
    private static final Map<String, String> LOB_TO_POLICY_RECORD_TYPE = new Map<String, String>{
        'personal_auto' => 'Prospective_PL_LOB',
        'homeowners' => 'Prospective_PL_LOB',
        'life' => 'Prospective_Basic_Benefits',
        'commercial_auto' => 'Prospective_P_C_LOB',
        'bop' => 'Prospective_P_C_LOB',
        'general_liability' => 'Prospective_P_C_LOB',
        'commercial_property' => 'Prospective_P_C_LOB',
        'workers_compensation' => 'Prospective_P_C_LOB',
        'umbrella' => 'Prospective_P_C_LOB',
        'trucking' => 'Prospective_P_C_LOB'
    };

    private final RI_CapPolicyDTO.PolicyDTO policy;
    private final Integer policyIndex;
    private final Integer totalPolicies;
    private final Id accountId;
    private final Id envelopeId;
    private final String submissionId;
    private final Boolean isLast;

    public RI_CapPolicyQueueable(
        RI_CapPolicyDTO.PolicyDTO policy,
        Integer policyIndex,
        Integer totalPolicies,
        Id accountId,
        Id envelopeId,
        String submissionId,
        Boolean isLast
    ) {
        this.policy = policy;
        this.policyIndex = policyIndex;
        this.totalPolicies = totalPolicies;
        this.accountId = accountId;
        this.envelopeId = envelopeId;
        this.submissionId = submissionId;
        this.isLast = isLast;
    }

    // Set by doPolicyUpsert: true when the Policy was matched to an existing
    // record by (accountId, policyNumber) and updated in place; false when a
    // fresh record was inserted. Drives outcome reporting and the atomic
    // replace-children pattern below.
    @TestVisible
    private Boolean wasExistingPolicyUpdate = false;

    public void execute(QueueableContext ctx) {
        Map<String, Object> eventData = new Map<String, Object>();
        eventData.put('policyIndex', policyIndex);
        eventData.put('policyId', policy == null ? null : policy.policyId);
        try {
            VRNA__Policy__c upserted = upsertPolicy();
            eventData.put('lineOfBusiness', policy.lineOfBusiness);
            eventData.put('action', wasExistingPolicyUpdate ? 'updated_existing' : 'created');
            upsertChildren(upserted);
            insertStatusLink(upserted);
            eventData.put('status', 'ok');
            eventData.put('policyId', upserted.Id);
            // Surface per-driver outcomes (created/failed with errors[]) so
            // restricted-picklist or validation-rule rejections don't disappear.
            if (lastDriverOutcomes != null && !lastDriverOutcomes.isEmpty()) {
                eventData.put('driverOutcomes', lastDriverOutcomes);
            }
            appendResult(eventData);
        } catch (Exception e) {
            Logger.error('Submission policy queueable failed: ' + e.getMessage() + ' | policyIndex=' + policyIndex);
            eventData.put('status', 'failed');
            eventData.put('error', e.getMessage());
            appendResult(eventData);
        } finally {
            if (isLast) {
                finalizeEnvelope();
            }
            Logger.saveLog();
        }
    }

    private VRNA__Policy__c upsertPolicy() {
        // Server owns identity. Plain insert; no Legacy_PolicyId__c written —
        // the public CAP contract surfaces the Salesforce Id only.
        VRNA__Policy__c p = new VRNA__Policy__c();
        p.VRNA__Account__c = accountId;
        // Suppress the VRNA managed-package validation triggers (e.g.
        // savePolicyStatusPriorToXLC) which contain SOQL referencing fields
        // that may not match the subscriber org's schema. Stop_Validation is
        // the package's per-record bypass flag.
        p.VRNA__Stop_Validation__c = true;
        // Creation_Source__c is a restricted picklist with RecordType-specific filters;
        // describe doesn't expose those, so leave unset rather than risk a save-time reject.
        p.VRNA__Primary_Producer__c = UserInfo.getUserId();

        String lobKey = policy.lineOfBusiness == null ? '' : policy.lineOfBusiness.toLowerCase();
        if (LOB_TO_POLICY_RECORD_TYPE.containsKey(lobKey)) {
            Id rtId = UTILS_RecordTypeCache.getRecordTypeId('VRNA__Policy__c', LOB_TO_POLICY_RECORD_TYPE.get(lobKey));
            if (rtId != null) {
                p.RecordTypeId = rtId;
            }
        }

        // Policy_Type__c and Department__c are restricted picklists whose valid values can
        // depend on RecordType (not just the field-level active set). Setting them here is
        // best-effort: we skip the assignment if the describe doesn't show the value active,
        // AND we trap a subsequent DML rejection so the rest of the upsert still succeeds.
        if (LOB_TO_VRNA_TYPE.containsKey(lobKey)) {
            String candidate = LOB_TO_VRNA_TYPE.get(lobKey);
            if (isActivePicklistValue(VRNA__Policy__c.VRNA__Policy_Type__c, candidate)) {
                p.VRNA__Policy_Type__c = candidate;
            }
        }
        if (String.isNotBlank(policy.department)) {
            String dept = capitalize(policy.department);
            if (isActivePicklistValue(VRNA__Policy__c.VRNA__Department__c, dept)) {
                p.VRNA__Department__c = dept;
            }
        }
        p.VRNA__Effective_Date__c = parseDate(policy.effectiveDate);
        p.VRNA__Expiration_Date__c = parseDate(policy.expirationDate);
        if (String.isNotBlank(policy.policyNumber)) {
            p.VRNA__Policy_Number__c = policy.policyNumber;
        }
        p.VRNA__Status__c = String.isNotBlank(policy.status) ? policy.status : 'Submission to Underwriters';
        // schema v2: optional caller-supplied RecordType DeveloperName (resolved via cache).
        if (String.isNotBlank(policy.recordType)) {
            Id rtId = UTILS_RecordTypeCache.getRecordTypeId('VRNA__Policy__c', policy.recordType);
            if (rtId != null) {
                p.RecordTypeId = rtId;
            }
        }
        // schema v2: optional Active_Policy__c flag (defaults to org/field default when null).
        if (policy.isActive != null) {
            p.Active_Policy__c = policy.isActive;
        }
        if (policy.boundDate != null) {
            p.VRNA__Date_First_Written__c = parseDate(policy.boundDate);
        }
        if (policy.premium != null && policy.premium.annual != null) {
            p.VRNA__Initial_Premium_Amount__c = policy.premium.annual;
        }
        if (policy.billing != null) {
            if (String.isNotBlank(policy.billing.frequency)) {
                String freq = capitalize(policy.billing.frequency);
                if (isActivePicklistValue(VRNA__Policy__c.VRNA__Billing_Frequency__c, freq)) {
                    p.VRNA__Billing_Frequency__c = freq;
                }
            }
            if (String.isNotBlank(policy.billing.type)) {
                String btype = capitalize(policy.billing.type);
                if (isActivePicklistValue(VRNA__Policy__c.VRNA__Billing_Type__c, btype)) {
                    p.VRNA__Billing_Type__c = btype;
                }
            }
        }
        // --- Column-backed fields added per QA feedback -------------------------
        if (String.isNotBlank(policy.cancellationDate)) {
            p.VRNA__Cancellation_Date__c = parseDate(policy.cancellationDate);
        }
        if (String.isNotBlank(policy.agency) && isActivePicklistValue(VRNA__Policy__c.VRNA__Agency__c, policy.agency)) {
            p.VRNA__Agency__c = policy.agency;
        }
        if (String.isNotBlank(policy.branch) && isActivePicklistValue(VRNA__Policy__c.VRNA__Branch__c, policy.branch)) {
            p.VRNA__Branch__c = policy.branch;
        }
        if (
            String.isNotBlank(policy.paymentType) &&
            isActivePicklistValue(VRNA__Policy__c.Payment_Type__c, policy.paymentType)
        ) {
            p.Payment_Type__c = policy.paymentType;
        }
        if (
            String.isNotBlank(policy.policyIssuingState) &&
            isActivePicklistValue(VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c, policy.policyIssuingState)
        ) {
            p.VRNA__Policy_Issuing_State_picklist__c = policy.policyIssuingState;
        }
        if (
            String.isNotBlank(policy.limitCategory) &&
            isActivePicklistValue(VRNA__Policy__c.Limit_Category__c, policy.limitCategory)
        ) {
            p.Limit_Category__c = policy.limitCategory;
        }
        if (String.isNotBlank(policy.oldProducer)) {
            p.Old_Producer__c = policy.oldProducer;
        }
        if (policy.billing != null && String.isNotBlank(policy.billing.payMode)) {
            String pm = capitalize(policy.billing.payMode);
            if (isActivePicklistValue(VRNA__Policy__c.Pay_Mode__c, pm)) {
                p.Pay_Mode__c = pm;
            }
        }
        // Flag/checkbox columns
        if (policy.flags != null) {
            if (policy.flags.billedViaBroker != null) {
                p.Billed_Via_Broker__c = policy.flags.billedViaBroker;
            }
        }
        // CCV_Policy__c — accepted on write; filtered on read (per ADR; user's request).
        if (policy.flags != null && policy.flags.isCCV != null) {
            p.CCV_Policy__c = policy.flags.isCCV;
        }
        // Lookup-backed fields: resolve caller-supplied external keys to SF Ids in
        // bulk SOQL passes (one per parent SObject type), then assign. Each inbound
        // wrapper exposes the resolution key under a single field:
        //   UserIn.username, AccountIn.accountId, PolicyIn.policyId, CarrierIn.code.
        String primaryProducerKey = userKey(policy.primaryProducer);
        String customerServiceRepKey = userKey(policy.customerServiceRep);
        String accountManagerKey = userKey(policy.accountManager);
        String subProducerKey = accountKey(policy.subProducer);
        String billingCompanyKey = accountKey(policy.billingCompany);
        String priorExpiredPolicyKey = policyKey(policy.priorExpiredPolicy);
        String supersededByKey = policyKey(policy.supersededBy);
        String issuingCarrierKey = carrierKey(policy.issuingCarrier);
        if (String.isBlank(issuingCarrierKey) && policy.carrier != null) {
            issuingCarrierKey = policy.carrier.code;
        }

        Set<String> usernames = new Set<String>();
        Set<String> accountExtIds = new Set<String>();
        Set<String> policyExtIds = new Set<String>();
        Set<String> carrierCodes = new Set<String>();
        if (String.isNotBlank(primaryProducerKey)) {
            usernames.add(primaryProducerKey);
        }
        if (String.isNotBlank(customerServiceRepKey)) {
            usernames.add(customerServiceRepKey);
        }
        if (String.isNotBlank(accountManagerKey)) {
            usernames.add(accountManagerKey);
        }
        if (String.isNotBlank(subProducerKey)) {
            accountExtIds.add(subProducerKey);
        }
        if (String.isNotBlank(billingCompanyKey)) {
            accountExtIds.add(billingCompanyKey);
        }
        if (String.isNotBlank(priorExpiredPolicyKey)) {
            policyExtIds.add(priorExpiredPolicyKey);
        }
        if (String.isNotBlank(supersededByKey)) {
            policyExtIds.add(supersededByKey);
        }
        if (String.isNotBlank(issuingCarrierKey)) {
            carrierCodes.add(issuingCarrierKey);
        }

        Map<String, Id> userByUsername = new Map<String, Id>();
        if (!usernames.isEmpty()) {
            for (User u : [SELECT Id, Username FROM User WHERE Username IN :usernames]) {
                userByUsername.put(u.Username, u.Id);
            }
        }
        Map<String, Id> accountByLegacyId = new Map<String, Id>();
        if (!accountExtIds.isEmpty()) {
            for (Account a : [
                SELECT Id, Legacy_AccountId__c
                FROM Account
                WHERE Legacy_AccountId__c IN :accountExtIds
            ]) {
                accountByLegacyId.put(a.Legacy_AccountId__c, a.Id);
            }
        }
        Map<String, Id> policyByLegacyId = new Map<String, Id>();
        if (!policyExtIds.isEmpty()) {
            for (VRNA__Policy__c policyRec : [
                SELECT Id, Legacy_PolicyId__c
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c IN :policyExtIds
            ]) {
                policyByLegacyId.put(policyRec.Legacy_PolicyId__c, policyRec.Id);
            }
        }
        Map<String, Id> carrierByCode = new Map<String, Id>();
        if (!carrierCodes.isEmpty()) {
            // Resolve carrier by Carrier_Short_Name__c (used internally as the carrier code).
            for (Account a : [
                SELECT Id, Carrier_Short_Name__c
                FROM Account
                WHERE Carrier_Short_Name__c IN :carrierCodes
            ]) {
                if (String.isNotBlank(a.Carrier_Short_Name__c)) {
                    carrierByCode.put(a.Carrier_Short_Name__c, a.Id);
                }
            }
        }

        if (String.isNotBlank(primaryProducerKey) && userByUsername.containsKey(primaryProducerKey)) {
            p.VRNA__Primary_Producer__c = userByUsername.get(primaryProducerKey);
        }
        if (String.isNotBlank(customerServiceRepKey) && userByUsername.containsKey(customerServiceRepKey)) {
            p.Customer_Service_Representative__c = userByUsername.get(customerServiceRepKey);
        }
        if (String.isNotBlank(accountManagerKey) && userByUsername.containsKey(accountManagerKey)) {
            p.VRNA__Account_Manager__c = userByUsername.get(accountManagerKey);
        }
        if (String.isNotBlank(subProducerKey) && accountByLegacyId.containsKey(subProducerKey)) {
            p.VRNA__Sub_Producer__c = accountByLegacyId.get(subProducerKey);
        }
        if (String.isNotBlank(billingCompanyKey) && accountByLegacyId.containsKey(billingCompanyKey)) {
            p.VRNA__Billing_Company__c = accountByLegacyId.get(billingCompanyKey);
        }
        if (String.isNotBlank(priorExpiredPolicyKey) && policyByLegacyId.containsKey(priorExpiredPolicyKey)) {
            p.VRNA__Prior_Expired_Policy__c = policyByLegacyId.get(priorExpiredPolicyKey);
        }
        if (String.isNotBlank(supersededByKey) && policyByLegacyId.containsKey(supersededByKey)) {
            p.VRNA__Superseded_By__c = policyByLegacyId.get(supersededByKey);
        }
        if (String.isNotBlank(issuingCarrierKey) && carrierByCode.containsKey(issuingCarrierKey)) {
            p.VRNA__Issuing_Carrier__c = carrierByCode.get(issuingCarrierKey);
        }

        // Text + boolean + premium columns that don't need ID resolution
        if (String.isNotBlank(policy.agencyCode)) {
            p.VRNA__Agency_Code__c = policy.agencyCode;
        }
        if (String.isNotBlank(policy.cancellationReason)) {
            p.VRNA__Cancellation_Reason__c = policy.cancellationReason;
        }
        if (policy.premium != null && policy.premium.target != null) {
            p.VRNA__Target_Premium__c = policy.premium.target;
        }
        // VRNA__House__c — driven by flags.isHouse or the explicit string `house`.
        Boolean houseValue = null;
        if (policy.flags != null && policy.flags.isHouse != null) {
            houseValue = policy.flags.isHouse;
        }
        if (String.isNotBlank(policy.house)) {
            houseValue = 'true'.equalsIgnoreCase(policy.house);
        }
        if (houseValue != null) {
            p.VRNA__House__c = houseValue;
        }

        try {
            doPolicyUpsert(p);
        } catch (DmlException ex) {
            // Fall back if a restricted picklist rejected our best-guess value (e.g. record-type
            // restrictions invalidate a field-level active value). Clear the offending fields
            // and retry once so the rest of the policy still lands.
            if (ex.getMessage().contains('restricted picklist')) {
                if (ex.getMessage().contains('VRNA__Policy_Type__c')) {
                    p.VRNA__Policy_Type__c = null;
                }
                if (ex.getMessage().contains('VRNA__Department__c')) {
                    p.VRNA__Department__c = null;
                }
                if (ex.getMessage().contains('VRNA__Billing_Frequency__c')) {
                    p.VRNA__Billing_Frequency__c = null;
                }
                if (ex.getMessage().contains('VRNA__Billing_Type__c')) {
                    p.VRNA__Billing_Type__c = null;
                }
                if (ex.getMessage().contains('VRNA__Status__c')) {
                    p.VRNA__Status__c = null;
                }
                if (ex.getMessage().contains('VRNA__Agency__c')) {
                    p.VRNA__Agency__c = null;
                }
                if (ex.getMessage().contains('VRNA__Branch__c')) {
                    p.VRNA__Branch__c = null;
                }
                if (ex.getMessage().contains('Payment_Type__c')) {
                    p.Payment_Type__c = null;
                }
                if (ex.getMessage().contains('Pay_Mode__c')) {
                    p.Pay_Mode__c = null;
                }
                if (ex.getMessage().contains('VRNA__Policy_Issuing_State_picklist__c')) {
                    p.VRNA__Policy_Issuing_State_picklist__c = null;
                }
                if (ex.getMessage().contains('Limit_Category__c')) {
                    p.Limit_Category__c = null;
                }
                doPolicyUpsert(p);
            } else {
                throw ex;
            }
        }
        return p;
    }

    private void doPolicyUpsert(VRNA__Policy__c p) {
        // Policy-level dedupe: when (accountId, policyNumber) matches an existing
        // Policy on this account, update it in place instead of creating a
        // duplicate. Empty policyNumber falls through to plain insert.
        if (p.Id == null && p.VRNA__Account__c != null && String.isNotBlank(p.VRNA__Policy_Number__c)) {
            List<VRNA__Policy__c> existing = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :p.VRNA__Account__c AND VRNA__Policy_Number__c = :p.VRNA__Policy_Number__c
                LIMIT 1
            ];
            if (!existing.isEmpty()) {
                p.Id = existing[0].Id;
                wasExistingPolicyUpdate = true;
                Database.update(p, true);
                return;
            }
        }
        // Plain insert — server owns identity, no Legacy_PolicyId__c written.
        wasExistingPolicyUpdate = false;
        Database.insert(p, true);
    }

    private void upsertChildren(VRNA__Policy__c policyRec) {
        // When the Policy was matched to an existing record and updated,
        // atomically replace its children so the result reflects the new
        // envelope rather than a union of old + new. Matches the PATCH
        // delete-then-insert pattern documented in the OpenAPI spec.
        if (wasExistingPolicyUpdate) {
            deleteExistingChildren(policyRec.Id);
        }
        upsertCoverages(policyRec.Id);
        upsertLocations(policyRec.Id);
        Map<String, Id> driverByLicense = upsertDrivers(policyRec.Id);
        upsertVehicles(policyRec.Id, driverByLicense);
        Id propertyId = upsertProperty(policyRec.Id);
        upsertBeneficiaries(policyRec.Id);
        upsertAdditionalInsureds(policyRec.Id);
        upsertClassificationCodes(policyRec.Id);
        // policies[].quotedCarriers[] was retired — CAP intake does not carry
        // carrier-quote data. See ADR-0011 superseded note.
        // After all asset records exist, mirror them onto the underwriting
        // schedule (VRNA__PL_Schedule__c / VRNA__PL_Vehicle__c). Idempotent —
        // see RI_PolicyScheduleService.
        RI_PolicyScheduleService.mirrorAll(policyRec.Id, propertyId);
    }

    // Atomic delete of all child records linked to a Policy. Called only on
    // the update path so the freshly-inserted children from the new POST
    // envelope replace the prior set instead of accumulating.
    //
    // Two layers get cleaned:
    //   1. Renegade-custom source-of-truth records (`Driver__c`, `Vehicle__c`,
    //      `RI_Coverage__c`, `RI_Location__c`, `RI_Beneficiary__c`) — all share
    //      the `Policy__c` lookup field name.
    //   2. VRNA-managed mirror records (`VRNA__PL_Schedule__c`,
    //      `VRNA__PL_Vehicle__c`) — these would otherwise orphan after step 1
    //      because `RI_PolicyScheduleService.mirrorAll` only skips records
    //      already mirrored; it doesn't clean up stale ones.
    // Property__c is reused/upserted in-place (see upsertProperty); no delete.
    private void deleteExistingChildren(Id policyId) {
        List<SObject> toDelete = new List<SObject>();
        toDelete.addAll([SELECT Id FROM RI_Coverage__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM RI_Location__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM RI_Beneficiary__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM RI_Additional_Insured__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM RI_Classification_Code__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM Driver__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM Vehicle__c WHERE Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM VRNA__PL_Schedule__c WHERE VRNA__Policy__c = :policyId]);
        toDelete.addAll([SELECT Id FROM VRNA__PL_Vehicle__c WHERE VRNA__Policy__c = :policyId]);
        if (!toDelete.isEmpty()) {
            Database.delete(toDelete, false);
        }
    }

    private void upsertCoverages(Id policyId) {
        if (policy.coverages == null || policy.coverages.isEmpty()) {
            return;
        }
        List<RI_Coverage__c> records = new List<RI_Coverage__c>();
        for (RI_CapPolicyDTO.Coverage c : policy.coverages) {
            if (c == null || String.isBlank(c.type)) {
                continue;
            }
            RI_Coverage__c sf = new RI_Coverage__c();
            sf.Policy__c = policyId;
            sf.Coverage_Type__c = c.type;
            sf.Coverage_Code__c = c.coverageCode;
            sf.Per_Person_Limit__c = c.perPersonLimit;
            sf.Per_Occurrence_Limit__c = c.perOccurrenceLimit;
            sf.Aggregate_Limit__c = c.aggregateLimit;
            sf.Limit__c = c.limit_x;
            sf.Deductible__c = c.deductible;
            sf.Deductible_Type__c = c.deductibleType;
            sf.Face_Amount__c = c.faceAmount;
            sf.Daily_Limit__c = c.dailyLimit;
            sf.Per_Disablement_Limit__c = c.perDisablementLimit;
            sf.Max_Days__c = c.maxDays;
            sf.Applies_To__c = c.appliesTo;
            sf.Waiting_Period_Days__c = c.waitingPeriodDays;
            sf.Percent_Of_A__c = c.percentOfA;
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    private void upsertLocations(Id policyId) {
        if (policy.locations == null || policy.locations.isEmpty()) {
            return;
        }
        List<RI_Location__c> records = new List<RI_Location__c>();
        Integer idx = 0;
        for (RI_CapPolicyDTO.Location loc : policy.locations) {
            if (loc == null) {
                continue;
            }
            RI_Location__c sf = new RI_Location__c();
            sf.Policy__c = policyId;
            sf.Is_Primary__c = loc.isPrimary == true;
            if (loc.address != null) {
                sf.Street__c = loc.address.street;
                sf.City__c = loc.address.city;
                sf.State__c = loc.address.state;
                sf.Postal_Code__c = loc.address.postalCode;
                sf.Country__c = loc.address.country;
            }
            sf.Building_Ownership__c = loc.buildingOwnership;
            sf.Year_Built__c = loc.yearBuilt;
            sf.Square_Feet__c = loc.squareFeet;
            sf.Construction_Type__c = loc.constructionType;
            sf.Occupancy_Type__c = loc.occupancyType;
            sf.Building_Limit__c = loc.buildingLimit;
            sf.BPP_Limit__c = loc.businessPersonalPropertyLimit;
            sf.Roof_Year__c = loc.roofYear;
            sf.Sprinkler_System__c = loc.sprinklerSystem == true;
            sf.Alarm_System__c = loc.alarmSystem == true;
            records.add(sf);
            idx++;
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    // Wire-format → SF restricted-picklist translation maps. Driver__c picklists
    // use SOC-style codes / uppercase forms; the CAP DTO accepts human-friendly
    // wire values. Without translation, `Database.insert(..., false)` silently
    // drops every driver row on INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST.
    private static final Map<String, String> DRIVER_GENDER_MAP = new Map<String, String>{
        'M' => 'MALE',
        'MALE' => 'MALE',
        'F' => 'FEMALE',
        'FEMALE' => 'FEMALE',
        'TRANSGENDER' => 'Transgender',
        'NON_BINARY' => 'Non-binary/non-confirming',
        'NON-BINARY' => 'Non-binary/non-confirming',
        'NOT_COLLECTED' => 'Not Collected / No Response',
        'NOT_SPECIFIED' => 'NOT_SPECIFIED',
        'UNKNOWN' => 'Unknown'
    };
    private static final Map<String, String> DRIVER_MARITAL_MAP = new Map<String, String>{
        'SINGLE' => 'SINGLE',
        'MARRIED' => 'MARRIED',
        'WIDOWED' => 'WIDOWED',
        'DIVORCED' => 'DIVORCED',
        'SEPARATED' => 'SEPARATED',
        'DOMESTIC_PARTNER' => 'DOMESTICPARTNER',
        'DOMESTICPARTNER' => 'DOMESTICPARTNER',
        'OTHER' => 'OTHER',
        'UNKNOWN' => 'Unknown'
    };
    private static final Map<String, String> DRIVER_RELATIONSHIP_MAP = new Map<String, String>{
        'SELF' => 'Insured',
        'INSURED' => 'Insured',
        'PRIMARY_INSURED' => 'Insured',
        'SPOUSE' => 'Spouse',
        'CHILD' => 'Child',
        'PARENT' => 'Parent',
        'BROTHER' => 'Brother/Sister',
        'SISTER' => 'Brother/Sister',
        'SIBLING' => 'Brother/Sister',
        'BROTHER_SISTER' => 'Brother/Sister',
        'RELATIVE' => 'Relative',
        'SIGNIFICANT_OTHER' => 'Significant Other',
        'EMPLOYEE' => 'Employee',
        'OTHER' => 'Other'
    };

    // Last per-driver insert outcomes; surfaced in the queueable's eventData.
    @TestVisible
    private List<Map<String, Object>> lastDriverOutcomes;

    private Map<String, Id> upsertDrivers(Id policyId) {
        lastDriverOutcomes = new List<Map<String, Object>>();
        Map<String, Id> byLicense = new Map<String, Id>();
        if (policy.drivers == null || policy.drivers.isEmpty()) {
            return byLicense;
        }
        List<Driver__c> records = new List<Driver__c>();
        List<RI_CapPolicyDTO.Driver> inputDrivers = new List<RI_CapPolicyDTO.Driver>();
        for (RI_CapPolicyDTO.Driver d : policy.drivers) {
            if (d == null) {
                continue;
            }
            Driver__c sf = new Driver__c();
            sf.Policy__c = policyId;
            sf.Account__c = accountId;
            sf.First_Name__c = d.firstName;
            sf.Middle_Name__c = d.middleName;
            sf.Last_Name__c = d.lastName;
            sf.Date_of_Birth__c = parseDate(d.dateOfBirth);
            sf.Driver_License__c = d.licenseNumber;
            // State__c is a restricted picklist of state codes — wire 'CO' matches.
            if (String.isNotBlank(d.licenseState) && isActivePicklistValue(Driver__c.State__c, d.licenseState)) {
                sf.State__c = d.licenseState;
            }
            sf.Primary_Driver__c = d.isPrimary == true;
            // Translate wire value → SF restricted picklist value, gate by active set.
            if (String.isNotBlank(d.relationship)) {
                String mapped = DRIVER_RELATIONSHIP_MAP.get(d.relationship.toUpperCase());
                if (mapped != null && isActivePicklistValue(Driver__c.Relationship_To__c, mapped)) {
                    sf.Relationship_To__c = mapped;
                }
            }
            if (String.isNotBlank(d.gender)) {
                String mapped = DRIVER_GENDER_MAP.get(d.gender.toUpperCase());
                if (mapped != null && isActivePicklistValue(Driver__c.Gender__c, mapped)) {
                    sf.Gender__c = mapped;
                }
            }
            if (String.isNotBlank(d.maritalStatus)) {
                String mapped = DRIVER_MARITAL_MAP.get(d.maritalStatus.toUpperCase());
                if (mapped != null && isActivePicklistValue(Driver__c.Marital_Status__c, mapped)) {
                    sf.Marital_Status__c = mapped;
                }
            }
            // License_Status__c, Occupation__c are picklists but we don't have a
            // canonical wire→SF map yet — gate them through isActivePicklistValue
            // so wire values matching SF values pass through, others silently skip.
            if (
                String.isNotBlank(d.licenseStatus) &&
                isActivePicklistValue(Driver__c.License_Status__c, d.licenseStatus)
            ) {
                sf.License_Status__c = d.licenseStatus;
            }
            sf.Date_First_Licensed__c = parseDate(d.firstLicensedDate);
            sf.Years_Experience__c = d.yearsExperience;
            if (String.isNotBlank(d.occupation) && isActivePicklistValue(Driver__c.Occupation__c, d.occupation)) {
                sf.Occupation__c = d.occupation;
            }
            // CDL license class — required by the validator for trucker LOB.
            // Picklist values A/B/C; gate against active set to absorb future
            // value-set restrictions without rejecting the whole row.
            if (
                String.isNotBlank(d.licenseClass) && isActivePicklistValue(Driver__c.License_Class__c, d.licenseClass)
            ) {
                sf.License_Class__c = d.licenseClass;
            }
            records.add(sf);
            inputDrivers.add(d);
        }
        if (records.isEmpty()) {
            return byLicense;
        }
        // Partial-success insert with per-row outcome capture (no more silent
        // swallowing of restricted-picklist/validation-rule rejections).
        Database.SaveResult[] srs = Database.insert(records, false);
        for (Integer i = 0; i < srs.size(); i++) {
            Database.SaveResult sr = srs[i];
            Driver__c rec = records[i];
            RI_CapPolicyDTO.Driver inp = inputDrivers[i];
            Map<String, Object> entry = new Map<String, Object>{
                'driverIndex' => i,
                'licenseNumber' => inp.licenseNumber,
                'firstName' => inp.firstName,
                'lastName' => inp.lastName
            };
            if (sr.isSuccess()) {
                entry.put('driverId', sr.getId());
                entry.put('status', 'created');
                if (String.isNotBlank(rec.Driver_License__c)) {
                    byLicense.put(rec.Driver_License__c, sr.getId());
                }
            } else {
                entry.put('driverId', null);
                entry.put('status', 'failed');
                List<Map<String, Object>> errs = new List<Map<String, Object>>();
                for (Database.Error err : sr.getErrors()) {
                    errs.add(
                        new Map<String, Object>{
                            'code' => String.valueOf(err.getStatusCode()),
                            'message' => err.getMessage(),
                            'fields' => err.getFields()
                        }
                    );
                    Logger.error(
                        'Driver ' +
                            i +
                            ' (' +
                            inp.firstName +
                            ' ' +
                            inp.lastName +
                            ') insert failed: ' +
                            err.getStatusCode() +
                            ' ' +
                            err.getMessage()
                    );
                }
                entry.put('errors', errs);
            }
            lastDriverOutcomes.add(entry);
        }
        return byLicense;
    }

    private void upsertVehicles(Id policyId, Map<String, Id> driverByLicense) {
        if (policy.vehicles == null || policy.vehicles.isEmpty()) {
            return;
        }
        List<Vehicle__c> records = new List<Vehicle__c>();
        for (RI_CapPolicyDTO.Vehicle v : policy.vehicles) {
            if (v == null) {
                continue;
            }
            Vehicle__c sf = new Vehicle__c();
            sf.Policy__c = policyId;
            sf.Account__c = accountId;
            sf.VIN__c = v.vin;
            sf.Year__c = v.year == null ? null : String.valueOf(v.year);
            sf.Make__c = v.make;
            sf.Model__c = v.model;
            if (String.isNotBlank(v.ownershipType) && OWNERSHIP_MAP.containsKey(v.ownershipType.toLowerCase())) {
                sf.Ownership_Type__c = OWNERSHIP_MAP.get(v.ownershipType.toLowerCase());
            }
            sf.Annual_Mileage__c = v.annualMileage;
            sf.New_Cost_Amount__c = v.costNew;
            sf.Market_Value__c = v.insuredValue;
            sf.Registered_State__c = v.registeredState;
            if (v.features != null) {
                sf.Anti_Lock_Brakes__c = v.features.antiLockBrakes == true;
                if (v.features.antiTheft == true) {
                    sf.Anti_Theft_Device__c = 'ALARM';
                }
            }
            if (String.isNotBlank(v.primaryDriverRef) && driverByLicense.containsKey(v.primaryDriverRef)) {
                sf.Primary_Driver__c = driverByLicense.get(v.primaryDriverRef);
            }
            // Trucker LOB rating inputs — required on POST by the validator.
            if (v.gvwr != null) {
                sf.GVWR__c = v.gvwr;
            }
            // Wire values class_1..class_8; gate against active picklist set.
            if (
                String.isNotBlank(v.vehicleClass) && isActivePicklistValue(Vehicle__c.Vehicle_Class__c, v.vehicleClass)
            ) {
                sf.Vehicle_Class__c = v.vehicleClass;
            }
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    private Id upsertProperty(Id policyId) {
        if (policy.property == null) {
            return null;
        }
        Property__c prop;
        List<Property__c> found = [SELECT Id FROM Property__c WHERE Policy__c = :policyId LIMIT 1];
        prop = found.isEmpty() ? new Property__c() : found[0];
        prop.Policy__c = policyId;
        prop.Account__c = accountId;
        if (isActivePicklistValue(Property__c.Dwelling_Type__c, policy.property.dwellingType)) {
            prop.Dwelling_Type__c = policy.property.dwellingType;
        }
        if (isActivePicklistValue(Property__c.Occupancy__c, policy.property.occupancy)) {
            prop.Occupancy__c = policy.property.occupancy;
        }
        prop.Year_Built__c = policy.property.yearBuilt == null ? null : String.valueOf(policy.property.yearBuilt);
        prop.Square_Footage__c = policy.property.squareFeet;
        if (isActivePicklistValue(Property__c.Construction_Type__c, policy.property.constructionType)) {
            prop.Construction_Type__c = policy.property.constructionType;
        }
        if (isActivePicklistValue(Property__c.Construction_Style__c, policy.property.constructionStyle)) {
            prop.Construction_Style__c = policy.property.constructionStyle;
        }
        if (isActivePicklistValue(Property__c.Building_Quality__c, policy.property.buildingQuality)) {
            prop.Building_Quality__c = policy.property.buildingQuality;
        }
        if (isActivePicklistValue(Property__c.Building_Condition__c, policy.property.condition)) {
            prop.Building_Condition__c = policy.property.condition;
        }
        prop.Number_of_Bed_Rooms__c = policy.property.bedrooms;
        prop.Number_of_Full_Baths__c = policy.property.fullBaths;
        prop.Number_of_Half_Baths__c = policy.property.halfBaths;
        prop.Roof_Material_Type__c = policy.property.roofMaterial;
        if (policy.property.address != null) {
            prop.Property_Street__c = policy.property.address.street;
            prop.Property_City__c = policy.property.address.city;
            prop.Property_State__c = policy.property.address.state;
            prop.Property_Postal_Code__c = policy.property.address.postalCode;
        }
        if (policy.property.valuation != null) {
            prop.Dwelling_Replacement_Cost__c = policy.property.valuation.replacementCost;
            prop.Assessed_Market_Value__c = policy.property.valuation.assessedMarketValue;
        }
        // mortgagee nests under property now (was a top-level policy block).
        if (policy.property.mortgagee != null) {
            prop.Mortgagee_Full_Name__c = policy.property.mortgagee.name;
        }
        applyPropertySubObjects(prop, policy.property);
        Database.SaveResult sr = prop.Id == null ? Database.insert(prop, false) : Database.update(prop, false);
        if (!sr.isSuccess()) {
            String err = '';
            for (Database.Error e : sr.getErrors()) {
                err += e.getStatusCode() + ':' + e.getMessage() + '/' + String.join(e.getFields(), ',') + ';';
            }
            Logger.warn('Property upsert rejected: ' + err);
            throw new CalloutException('Property upsert rejected: ' + err);
        }
        return prop.Id;
    }

    private void applyPropertySubObjects(Property__c prop, RI_CapPolicyDTO.Property pdto) {
        if (pdto == null) {
            return;
        }
        if (pdto.basement != null) {
            prop.Basement__c = pdto.basement.present == true;
            if (isActivePicklistValue(Property__c.Basement_Type__c, pdto.basement.type)) {
                prop.Basement_Type__c = pdto.basement.type;
            }
        }
        if (
            pdto.hvac != null && isActivePicklistValue(Property__c.Air_Conditioning_Type__c, pdto.hvac.airConditioning)
        ) {
            prop.Air_Conditioning_Type__c = pdto.hvac.airConditioning;
        }
        if (pdto.security != null) {
            // Property__c.Burglar_Protection_Device__c and Door_Locks__c are Checkbox columns
            // — they only carry "is there one", not the spec's richer string. Map presence ⇒ true.
            if (pdto.security.burglarAlarm != null) {
                prop.Burglar_Protection_Device__c = pdto.security.burglarAlarm == true;
            }
            if (String.isNotBlank(pdto.security.doorLocks)) {
                prop.Door_Locks__c = true;
            }
        }
        if (pdto.fireProtection != null) {
            prop.Distance_To_Fire_Hydrant__c = pdto.fireProtection.distanceToHydrantFt == null
                ? null
                : Decimal.valueOf(pdto.fireProtection.distanceToHydrantFt);
            prop.Distance_To_Fire_Station__c = pdto.fireProtection.distanceToStationMiles;
        }
        if (pdto.exposures != null) {
            prop.Business_On_Premises__c = pdto.exposures.businessOnPremises == true;
            // Animal_Exposure__c is a Checkbox: presence of any animal classification ⇒ true.
            if (String.isNotBlank(pdto.exposures.animals)) {
                prop.Animal_Exposure__c = true;
            }
        }
        // electrical.updated / updateYear → no direct columns yet; deferred to a Phase 2 follow-up
        // per ADR-011 §D7. Left unmapped intentionally; the validator does not require these.
    }

    private void upsertBeneficiaries(Id policyId) {
        if (policy.beneficiaries == null || policy.beneficiaries.isEmpty()) {
            return;
        }
        List<RI_Beneficiary__c> records = new List<RI_Beneficiary__c>();
        for (RI_CapPolicyDTO.Beneficiary b : policy.beneficiaries) {
            if (b == null) {
                continue;
            }
            RI_Beneficiary__c sf = new RI_Beneficiary__c();
            sf.Policy__c = policyId;
            sf.First_Name__c = b.firstName;
            sf.Middle_Name__c = b.middleName;
            sf.Last_Name__c = b.lastName;
            sf.Date_of_Birth__c = parseDate(b.dateOfBirth);
            if (isActivePicklistValue(RI_Beneficiary__c.Relationship__c, b.relationship)) {
                sf.Relationship__c = b.relationship;
            }
            sf.Percentage__c = b.percentage;
            if (isActivePicklistValue(RI_Beneficiary__c.Type__c, b.type)) {
                sf.Type__c = b.type;
            }
            // ssn: never persisted (validator rejects non-null values per ADR-006 D3)
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    private void upsertAdditionalInsureds(Id policyId) {
        // GL co-insureds. Validator requires `name` when the block is supplied;
        // address fields are optional and stored verbatim (no picklist gating).
        if (policy.additionalInsureds == null || policy.additionalInsureds.isEmpty()) {
            return;
        }
        List<RI_Additional_Insured__c> records = new List<RI_Additional_Insured__c>();
        for (RI_CapPolicyDTO.AdditionalInsured ai : policy.additionalInsureds) {
            if (ai == null || String.isBlank(ai.name)) {
                continue;
            }
            RI_Additional_Insured__c sf = new RI_Additional_Insured__c();
            sf.Policy__c = policyId;
            sf.Insured_Name__c = ai.name;
            if (ai.address != null) {
                sf.Street__c = ai.address.street;
                sf.City__c = ai.address.city;
                sf.State__c = ai.address.state;
                sf.Postal_Code__c = ai.address.postalCode;
            }
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    private void upsertClassificationCodes(Id policyId) {
        // WC NCCI class codes. Validator requires code + payroll when the block
        // is supplied; description and rate are optional.
        if (policy.classificationCodes == null || policy.classificationCodes.isEmpty()) {
            return;
        }
        List<RI_Classification_Code__c> records = new List<RI_Classification_Code__c>();
        for (RI_CapPolicyDTO.ClassificationCode cc : policy.classificationCodes) {
            if (cc == null || String.isBlank(cc.code)) {
                continue;
            }
            RI_Classification_Code__c sf = new RI_Classification_Code__c();
            sf.Policy__c = policyId;
            sf.Code__c = cc.code;
            sf.Description__c = cc.description;
            sf.Payroll__c = cc.payroll;
            sf.Rate__c = cc.rate;
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    /**
     * Insert one RI_Submission_Policy_Status__c row linking this policy back
     * to the parent Submission envelope. Carries the caller-supplied
     * correlation ids (xSubmissionId from the envelope, xPolicyId from the
     * policy DTO) so the outbound callback handler can echo them to AH.
     * Best-effort — a failure here must not roll back the policy upsert, so
     * we trap and surface the error in the per-policy outcome JSON.
     */
    private void insertStatusLink(VRNA__Policy__c upserted) {
        if (upserted == null || upserted.Id == null || envelopeId == null) {
            return;
        }
        String externalSubmissionId = null;
        List<Submission__c> envelopes = [
            SELECT External_Submission_Id__c
            FROM Submission__c
            WHERE Id = :envelopeId
            LIMIT 1
        ];
        if (!envelopes.isEmpty()) {
            externalSubmissionId = envelopes[0].External_Submission_Id__c;
        }
        RI_Submission_Policy_Status__c link = new RI_Submission_Policy_Status__c(
            Submission__c = envelopeId,
            Policy__c = upserted.Id,
            External_Submission_Id__c = externalSubmissionId,
            External_Policy_Id__c = policy == null ? null : policy.xPolicyId,
            Status__c = 'Unclaimed'
        );
        Database.SaveResult sr = Database.insert(link, false);
        if (!sr.isSuccess()) {
            Logger.warn(
                'Status link insert failed for policy ' +
                    upserted.Id +
                    ' (envelope ' +
                    envelopeId +
                    '): ' +
                    sr.getErrors()[0].getMessage()
            );
        }
    }

    private void appendResult(Map<String, Object> resultEntry) {
        List<Submission__c> envelopes = [
            SELECT Id, Policy_Outcomes_JSON__c
            FROM Submission__c
            WHERE Id = :envelopeId
            FOR UPDATE
        ];
        if (envelopes.isEmpty()) {
            return;
        }
        Submission__c env = envelopes[0];
        List<Object> current = new List<Object>();
        if (String.isNotBlank(env.Policy_Outcomes_JSON__c)) {
            try {
                current = (List<Object>) JSON.deserializeUntyped(env.Policy_Outcomes_JSON__c);
            } catch (Exception e) {
                current = new List<Object>();
            }
        }
        current.add(resultEntry);
        env.Policy_Outcomes_JSON__c = JSON.serialize(current);
        Database.update(env, false);
    }

    private void finalizeEnvelope() {
        List<Submission__c> envelopes = [
            SELECT Id, Policy_Outcomes_JSON__c
            FROM Submission__c
            WHERE Id = :envelopeId
            LIMIT 1
        ];
        if (envelopes.isEmpty()) {
            return;
        }
        Submission__c env = envelopes[0];
        Boolean anyFailed = false;
        Boolean anyOk = false;
        if (String.isNotBlank(env.Policy_Outcomes_JSON__c)) {
            try {
                for (Object o : (List<Object>) JSON.deserializeUntyped(env.Policy_Outcomes_JSON__c)) {
                    Map<String, Object> entry = (Map<String, Object>) o;
                    if ('failed' == entry.get('status')) {
                        anyFailed = true;
                    } else if ('ok' == entry.get('status')) {
                        anyOk = true;
                    }
                }
            } catch (Exception ignored) {
                // leave defaults
            }
        }
        if (anyFailed && anyOk) {
            env.Status__c = 'partial';
        } else if (anyFailed) {
            env.Status__c = 'failed';
        } else {
            env.Status__c = 'completed';
        }
        Database.update(env, false);
        // Submission has reached a terminal state — fire any pending webhook
        // deliveries. enqueueForParent is a no-op when no callback was
        // registered at POST time (callbackUrl was blank).
        RI_CallbackService.enqueueForParent(envelopeId);
    }

    private static Date parseDate(String iso) {
        if (String.isBlank(iso)) {
            return null;
        }
        try {
            return Date.valueOf(iso);
        } catch (Exception e) {
            return null;
        }
    }

    private static String capitalize(String s) {
        if (String.isBlank(s)) {
            return s;
        }
        return s.substring(0, 1).toUpperCase() + s.substring(1);
    }

    private static Map<String, Set<String>> activeValuesCache = new Map<String, Set<String>>();

    /**
     * @description Returns true when the candidate value is an active picklist entry for the
     *              given field. Restricted picklists that reject unknown values otherwise
     *              fail the entire DML; this gate lets us skip the assignment safely.
     */
    @TestVisible
    private static Boolean isActivePicklistValue(Schema.SObjectField field, String value) {
        if (String.isBlank(value) || field == null) {
            return false;
        }
        String cacheKey = String.valueOf(field);
        Set<String> values = activeValuesCache.get(cacheKey);
        if (values == null) {
            values = new Set<String>();
            for (Schema.PicklistEntry entry : field.getDescribe().getPicklistValues()) {
                if (entry.isActive()) {
                    values.add(entry.getValue());
                }
            }
            activeValuesCache.put(cacheKey, values);
        }
        return values.contains(value);
    }

    // Lookup-Ref accessors. Each returns the resolution key on the Ref
    // (Username / Legacy_AccountId__c / Legacy_PolicyId__c / Carrier code),
    // or null if the Ref is missing.
    private static String userKey(RI_PolicyReadDTO.UserRef ref) {
        return ref == null ? null : ref.username;
    }

    private static String accountKey(RI_PolicyReadDTO.AccountRef ref) {
        return ref == null ? null : ref.accountId;
    }

    private static String policyKey(RI_PolicyReadDTO.PolicyRef ref) {
        return ref == null ? null : ref.policyId;
    }

    private static String carrierKey(RI_PolicyReadDTO.CarrierRef ref) {
        return ref == null ? null : ref.code;
    }
}
