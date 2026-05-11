/**
 * @description Async per-policy processor for the Submission API.
 *              Upserts VRNA__Policy__c and its children (coverages, locations,
 *              drivers, vehicles, property, proposed carriers), writes LOB-specific
 *              sub-trees to Policy_Details_JSON__c, and appends per-policy result to the
 *              Submission__c envelope. One Queueable per policy to keep governor-limit
 *              headroom. Migrated to Submission__c in Phase 1 (see ADR-011); the
 *              callback/webhook dispatch path was removed.
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.CognitiveComplexity, PMD.ExcessiveClassLength, PMD.ApexCRUDViolation')
public without sharing class RI_SubmissionPolicyQueueable implements Queueable {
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
        'trucking' => 'Truckers'
    };

    private final RI_SubmissionPolicyDTO.PolicyDTO policy;
    private final Integer policyIndex;
    private final Integer totalPolicies;
    private final Id accountId;
    private final Id envelopeId;
    private final String submissionId;
    private final Boolean isLast;

    public RI_SubmissionPolicyQueueable(
        RI_SubmissionPolicyDTO.PolicyDTO policy,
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

    public void execute(QueueableContext ctx) {
        Map<String, Object> eventData = new Map<String, Object>();
        eventData.put('policyIndex', policyIndex);
        eventData.put('policyId', policy == null ? null : policy.policyId);
        try {
            VRNA__Policy__c upserted = upsertPolicy();
            eventData.put('salesforcePolicyId', upserted.Id);
            eventData.put('lineOfBusiness', policy.lineOfBusiness);
            upsertChildren(upserted);
            eventData.put('status', 'ok');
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
        VRNA__Policy__c p = new VRNA__Policy__c();
        if (String.isNotBlank(policy.policyId)) {
            p.Legacy_PolicyId__c = policy.policyId;
        }
        p.VRNA__Account__c = accountId;
        p.Submission_Id__c = submissionId;
        p.Submission__c = envelopeId;
        p.Creation_Source__c = RI_SubmissionIngestService.POLICY_CREATION_SOURCE;
        p.VRNA__Primary_Producer__c = UserInfo.getUserId();

        // Policy_Type__c and Department__c are restricted picklists whose valid values can
        // depend on RecordType (not just the field-level active set). Setting them here is
        // best-effort: we skip the assignment if the describe doesn't show the value active,
        // AND we trap a subsequent DML rejection so the rest of the upsert still succeeds.
        String lobKey = policy.lineOfBusiness == null ? '' : policy.lineOfBusiness.toLowerCase();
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

        Map<String, Object> detailJson = policy.toPolicyDetailJson();
        if (!detailJson.isEmpty()) {
            p.Policy_Details_JSON__c = JSON.serialize(detailJson);
        }

        Schema.SObjectField extIdField = VRNA__Policy__c.Legacy_PolicyId__c;
        try {
            doPolicyUpsert(p, extIdField);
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
                doPolicyUpsert(p, extIdField);
            } else {
                throw ex;
            }
        }
        return p;
    }

    private void doPolicyUpsert(VRNA__Policy__c p, Schema.SObjectField extIdField) {
        if (String.isNotBlank(p.Legacy_PolicyId__c)) {
            Database.upsert(p, extIdField, true);
        } else {
            Database.insert(p, true);
        }
    }

    private void upsertChildren(VRNA__Policy__c policyRec) {
        upsertCoverages(policyRec.Id);
        upsertLocations(policyRec.Id);
        Map<String, Id> driverByLicense = upsertDrivers(policyRec.Id);
        upsertVehicles(policyRec.Id, driverByLicense);
        Id propertyId = upsertProperty(policyRec.Id);
        upsertBeneficiaries(policyRec.Id);
        upsertQuotedCarriers(policyRec.Id);
        // After all asset records exist, mirror them onto the underwriting
        // schedule (VRNA__PL_Schedule__c / VRNA__PL_Vehicle__c). The PL_*_Assets__c
        // back-pointers tell the BeforeInsert trigger NOT to create duplicate assets.
        createSchedulesForAssets(policyRec.Id, propertyId);
    }

    private void upsertCoverages(Id policyId) {
        if (policy.coverages == null || policy.coverages.isEmpty()) {
            return;
        }
        List<RI_Coverage__c> records = new List<RI_Coverage__c>();
        for (RI_SubmissionPolicyDTO.Coverage c : policy.coverages) {
            if (c == null || String.isBlank(c.type)) {
                continue;
            }
            RI_Coverage__c sf = new RI_Coverage__c();
            sf.Policy__c = policyId;
            sf.Coverage_Type__c = c.type;
            sf.Legacy_CoverageId__c = String.isNotBlank(c.coverageId) ? c.coverageId : policy.policyId + ':' + c.type;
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
            Database.upsert(records, RI_Coverage__c.Legacy_CoverageId__c, false);
        }
    }

    private void upsertLocations(Id policyId) {
        if (policy.locations == null || policy.locations.isEmpty()) {
            return;
        }
        List<RI_Location__c> records = new List<RI_Location__c>();
        Integer idx = 0;
        for (RI_SubmissionPolicyDTO.Location loc : policy.locations) {
            if (loc == null) {
                continue;
            }
            RI_Location__c sf = new RI_Location__c();
            sf.Policy__c = policyId;
            sf.Legacy_LocationId__c = String.isNotBlank(loc.locationId)
                ? loc.locationId
                : policy.policyId + ':loc:' + idx;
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
            Database.upsert(records, RI_Location__c.Legacy_LocationId__c, false);
        }
    }

    private Map<String, Id> upsertDrivers(Id policyId) {
        Map<String, Id> byLicense = new Map<String, Id>();
        if (policy.drivers == null || policy.drivers.isEmpty()) {
            return byLicense;
        }
        List<Driver__c> records = new List<Driver__c>();
        for (RI_SubmissionPolicyDTO.Driver d : policy.drivers) {
            if (d == null) {
                continue;
            }
            Driver__c sf = new Driver__c();
            sf.Policy__c = policyId;
            sf.Account__c = accountId;
            sf.Legacy_DriverId__c = String.isNotBlank(d.driverId)
                ? d.driverId
                : policy.policyId + ':drv:' + d.licenseNumber;
            sf.First_Name__c = d.firstName;
            sf.Middle_Name__c = d.middleName;
            sf.Last_Name__c = d.lastName;
            sf.Date_of_Birth__c = parseDate(d.dateOfBirth);
            sf.Driver_License__c = d.licenseNumber;
            sf.State__c = d.licenseState;
            sf.Primary_Driver__c = d.isPrimary == true;
            sf.Relationship_To__c = d.relationship;
            sf.Gender__c = d.gender;
            sf.Marital_Status__c = d.maritalStatus;
            sf.License_Status__c = d.licenseStatus;
            sf.Date_First_Licensed__c = parseDate(d.firstLicensedDate);
            sf.Years_Experience__c = d.yearsExperience;
            sf.Occupation__c = d.occupation;
            records.add(sf);
        }
        if (records.isEmpty()) {
            return byLicense;
        }
        Database.upsert(records, Driver__c.Legacy_DriverId__c, false);
        for (Driver__c saved : records) {
            if (String.isNotBlank(saved.Driver_License__c) && saved.Id != null) {
                byLicense.put(saved.Driver_License__c, saved.Id);
            }
        }
        return byLicense;
    }

    private void upsertVehicles(Id policyId, Map<String, Id> driverByLicense) {
        if (policy.vehicles == null || policy.vehicles.isEmpty()) {
            return;
        }
        List<Vehicle__c> records = new List<Vehicle__c>();
        for (RI_SubmissionPolicyDTO.Vehicle v : policy.vehicles) {
            if (v == null) {
                continue;
            }
            Vehicle__c sf = new Vehicle__c();
            sf.Policy__c = policyId;
            sf.Account__c = accountId;
            sf.Legacy_VehicleId__c = String.isNotBlank(v.vehicleId) ? v.vehicleId : policy.policyId + ':veh:' + v.vin;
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
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.upsert(records, Vehicle__c.Legacy_VehicleId__c, false);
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
        if (policy.mortgagee != null) {
            prop.Mortgagee_Full_Name__c = policy.mortgagee.name;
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

    private void applyPropertySubObjects(Property__c prop, RI_SubmissionPolicyDTO.Property pdto) {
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
        for (RI_SubmissionPolicyDTO.Beneficiary b : policy.beneficiaries) {
            if (b == null) {
                continue;
            }
            RI_Beneficiary__c sf = new RI_Beneficiary__c();
            sf.Policy__c = policyId;
            sf.Submission__c = envelopeId;
            sf.Legacy_BeneficiaryId__c = String.isNotBlank(b.beneficiaryId)
                ? b.beneficiaryId
                : policy.policyId +
                  ':ben:' +
                  (b.lastName == null ? '' : b.lastName) +
                  ':' +
                  (b.firstName == null ? '' : b.firstName);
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
            Database.upsert(records, RI_Beneficiary__c.Legacy_BeneficiaryId__c, false);
        }
    }

    private void upsertQuotedCarriers(Id policyId) {
        if (policy.quotedCarriers == null || policy.quotedCarriers.isEmpty()) {
            return;
        }
        List<Proposed_Carrier__c> records = new List<Proposed_Carrier__c>();
        for (RI_SubmissionPolicyDTO.QuotedCarrier q : policy.quotedCarriers) {
            if (q == null) {
                continue;
            }
            Proposed_Carrier__c sf = new Proposed_Carrier__c();
            sf.Policy__c = policyId;
            sf.Carrier_Name__c = q.name;
            sf.Quoting_Carrier_Code__c = q.code;
            sf.Premium__c = q.premium;
            sf.Status__c = q.status;
            sf.Policy_Term__c = q.term;
            sf.Comments__c = q.failureReason;
            records.add(sf);
        }
        if (!records.isEmpty()) {
            Database.insert(records, false);
        }
    }

    /**
     * @description Creates VRNA__PL_Schedule__c (drivers, locations) and VRNA__PL_Vehicle__c
     *              records to mirror the asset records into the underwriting schedule.
     *              Each schedule record is created with PL_*_Assets__c back-pointing at the
     *              existing asset so the BeforeInsert trigger does NOT create a duplicate.
     *              Field-to-field mappings come from Field_Pairing__mdt via RI_ScheduleHelper.
     */
    private void createSchedulesForAssets(Id policyId, Id propertyId) {
        List<SObject> schedulesToInsert = new List<SObject>();

        // Drivers → VRNA__PL_Schedule__c (PL Drivers record type)
        if (policy.drivers != null && !policy.drivers.isEmpty()) {
            // Re-fetch the inserted Driver__c records (we need their Ids).
            Map<String, Driver__c> driversByLicense = new Map<String, Driver__c>();
            for (Driver__c d : [
                SELECT
                    Id,
                    Driver_License__c,
                    First_Name__c,
                    Middle_Name__c,
                    Last_Name__c,
                    Date_of_Birth__c,
                    Date_First_Licensed__c,
                    State__c,
                    Occupation__c
                FROM Driver__c
                WHERE Policy__c = :policyId
            ]) {
                if (String.isNotBlank(d.Driver_License__c)) {
                    driversByLicense.put(d.Driver_License__c, d);
                }
            }
            for (RI_SubmissionPolicyDTO.Driver dto : policy.drivers) {
                if (dto == null || String.isBlank(dto.licenseNumber)) {
                    continue;
                }
                Driver__c sfDriver = driversByLicense.get(dto.licenseNumber);
                if (sfDriver == null) {
                    continue;
                }
                try {
                    VRNA__PL_Schedule__c sched = RI_ScheduleHelper.createScheduleFromObjectWithType('Driver', sfDriver);
                    sched.VRNA__Policy__c = policyId;
                    sched.PL_Driver_Assets__c = sfDriver.Id; // prevents trigger from creating a duplicate Driver
                    schedulesToInsert.add(sched);
                } catch (Exception e) {
                    Logger.warn('Skipping driver schedule for ' + dto.licenseNumber + ': ' + e.getMessage());
                }
            }
        }

        // Property (homeowners) → VRNA__PL_Schedule__c (Locations record type)
        if (propertyId != null) {
            List<Property__c> propRows = [
                SELECT
                    Id,
                    Year_Built__c,
                    Square_Footage__c,
                    Property_Street__c,
                    Property_City__c,
                    Property_State__c,
                    Property_Postal_Code__c
                FROM Property__c
                WHERE Id = :propertyId
                LIMIT 1
            ];
            if (!propRows.isEmpty()) {
                try {
                    VRNA__PL_Schedule__c sched = RI_ScheduleHelper.createScheduleFromObjectWithType(
                        'Property',
                        propRows[0]
                    );
                    sched.VRNA__Policy__c = policyId;
                    sched.PL_Property_Assets__c = propRows[0].Id;
                    schedulesToInsert.add(sched);
                } catch (Exception e) {
                    Logger.warn('Skipping property schedule: ' + e.getMessage());
                }
            }
        }

        if (!schedulesToInsert.isEmpty()) {
            Database.insert(schedulesToInsert, false);
        }

        // Vehicles → VRNA__PL_Vehicle__c
        if (policy.vehicles != null && !policy.vehicles.isEmpty()) {
            Map<String, Vehicle__c> vehiclesByVin = new Map<String, Vehicle__c>();
            for (Vehicle__c v : [
                SELECT Id, VIN__c, Year__c, Make__c, Model__c, Annual_Mileage__c, Vehicle_Usage_Code__c
                FROM Vehicle__c
                WHERE Policy__c = :policyId
            ]) {
                if (String.isNotBlank(v.VIN__c)) {
                    vehiclesByVin.put(v.VIN__c, v);
                }
            }
            List<VRNA__PL_Vehicle__c> plVehicles = new List<VRNA__PL_Vehicle__c>();
            for (RI_SubmissionPolicyDTO.Vehicle dto : policy.vehicles) {
                if (dto == null || String.isBlank(dto.vin)) {
                    continue;
                }
                Vehicle__c sfVehicle = vehiclesByVin.get(dto.vin);
                if (sfVehicle == null) {
                    continue;
                }
                try {
                    VRNA__PL_Vehicle__c plVeh = (VRNA__PL_Vehicle__c) buildPlVehicle(sfVehicle, policyId);
                    if (plVeh != null) {
                        plVehicles.add(plVeh);
                    }
                } catch (Exception e) {
                    Logger.warn('Skipping vehicle schedule for ' + dto.vin + ': ' + e.getMessage());
                }
            }
            if (!plVehicles.isEmpty()) {
                Database.insert(plVehicles, false);
            }
        }
    }

    private VRNA__PL_Vehicle__c buildPlVehicle(Vehicle__c sfVehicle, Id policyId) {
        VRNA__PL_Vehicle__c plVeh = new VRNA__PL_Vehicle__c();
        // PL_Vehicle_Assets__c points back at the existing Vehicle__c so the BeforeInsert
        // trigger does not create a duplicate asset.
        plVeh.PL_Vehicle_Assets__c = sfVehicle.Id;
        // Apply Field_Pairing__mdt mappings (Vehicle ↔ PL_Vehicle) where applicable.
        List<Field_Pairing__mdt> pairings = RI_ScheduleHelper.filterPairings(
            RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'),
            'PL_Vehicle'
        );
        for (Field_Pairing__mdt p : pairings) {
            Object val = sfVehicle.get(p.Field_1__c);
            if (val == null) {
                continue;
            }
            try {
                plVeh.put(p.Field_2__c, RI_ScheduleHelper.convertValue(val, p));
            } catch (Exception e) {
                // skip unmappable
            }
        }
        // VRNA__PL_Vehicle__c parent link to policy. Field name varies by managed-package
        // version; use put() with try/catch to be tolerant.
        try {
            plVeh.put('VRNA__Policy__c', policyId);
        } catch (Exception ignored) {
            // some versions of the package may not expose a Policy__c field on PL_Vehicle directly;
            // the back-pointer on the Vehicle__c (Policy__c) is the authoritative link in that case.
        }
        return plVeh;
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
            env.Ingest_Status__c = 'partial';
        } else if (anyFailed) {
            env.Ingest_Status__c = 'failed';
        } else {
            env.Ingest_Status__c = 'completed';
        }
        Database.update(env, false);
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
