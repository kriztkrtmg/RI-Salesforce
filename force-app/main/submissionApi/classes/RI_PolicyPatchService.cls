/**
 * @description PATCH services for VRNA__Policy__c and its child collections.
 *              All lookups are by Legacy_PolicyId__c / Legacy_*Id__c external IDs.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_PolicyPatchService {
    public static VRNA__Policy__c patch(String policyId, RI_PolicyPatchDTO dto) {
        if (String.isBlank(policyId)) {
            throw new RI_MissingParamException('policyId path parameter is required');
        }
        if (dto == null) {
            throw new RI_MissingParamException('PATCH body is required');
        }
        VRNA__Policy__c policy = loadPolicy(policyId);
        apply(policy, dto);
        Database.update(policy, true);
        return policy;
    }

    public static List<RI_Coverage__c> patchCoverages(String policyId, RI_PolicyPatchDTO.CoverageCollection dto) {
        VRNA__Policy__c policy = loadPolicy(policyId);
        if (dto == null || dto.coverages == null || dto.coverages.isEmpty()) {
            throw new RI_MissingParamException('coverages[] is required');
        }
        return upsertCoverages(policy, policyId, dto.coverages);
    }

    /**
     * @description Builds RI_Coverage__c rows attached to the policy and replaces
     *              any existing coverages on the policy with the new set
     *              (delete-then-insert). Shared by POST /policies and
     *              PATCH /policies/{id}/coverages. Replace semantics keep
     *              PATCH idempotent without depending on an external-id field
     *              for upsert. No-ops on empty input so create-path callers
     *              can invoke unconditionally. The `policyExternalId` argument
     *              is retained for signature compatibility with callers and
     *              for future audit hooks; it is no longer used in the upsert
     *              key now that Legacy_CoverageId__c has been retired.
     */
    public static List<RI_Coverage__c> upsertCoverages(
        VRNA__Policy__c policy,
        String policyExternalId,
        List<RI_CapPolicyDTO.Coverage> coverages
    ) {
        if (coverages == null || coverages.isEmpty()) {
            return new List<RI_Coverage__c>();
        }
        List<RI_Coverage__c> records = new List<RI_Coverage__c>();
        for (RI_CapPolicyDTO.Coverage c : coverages) {
            if (c == null || String.isBlank(c.type)) {
                continue;
            }
            RI_Coverage__c sf = new RI_Coverage__c();
            sf.Policy__c = policy.Id;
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
            sf.Max_Days__c = c.maxDays;
            sf.Applies_To__c = c.appliesTo;
            sf.Waiting_Period_Days__c = c.waitingPeriodDays;
            sf.Percent_Of_A__c = c.percentOfA;
            records.add(sf);
        }
        if (records.isEmpty()) {
            return records;
        }
        // Atomic replace: drop existing coverages on this policy, then insert the
        // new set. Required for PATCH idempotency in the absence of a unique
        // external id on RI_Coverage__c.
        List<RI_Coverage__c> existing = [SELECT Id FROM RI_Coverage__c WHERE Policy__c = :policy.Id];
        if (!existing.isEmpty()) {
            delete existing;
        }
        Database.insert(records, true);
        return records;
    }

    public static List<Driver__c> patchDrivers(String policyId, RI_PolicyPatchDTO.DriverCollection dto) {
        VRNA__Policy__c policy = loadPolicy(policyId);
        if (dto == null || dto.drivers == null || dto.drivers.isEmpty()) {
            throw new RI_MissingParamException('drivers[] is required');
        }
        return upsertDrivers(policy, policyId, dto.drivers);
    }

    /**
     * @description Builds + upserts Driver__c rows attached to the policy and
     *              mirrors them onto VRNA__PL_Schedule__c. Shared by POST
     *              /policies and PATCH /policies/{id}/drivers. No-ops on
     *              empty input.
     */
    public static List<Driver__c> upsertDrivers(
        VRNA__Policy__c policy,
        String policyExternalId,
        List<RI_CapPolicyDTO.Driver> drivers
    ) {
        if (drivers == null || drivers.isEmpty()) {
            return new List<Driver__c>();
        }
        List<Driver__c> records = new List<Driver__c>();
        for (RI_CapPolicyDTO.Driver d : drivers) {
            if (d == null) {
                continue;
            }
            Driver__c sf = new Driver__c();
            sf.Policy__c = policy.Id;
            sf.Account__c = policy.VRNA__Account__c;
            sf.Legacy_DriverId__c = String.isNotBlank(d.driverId)
                ? d.driverId
                : policyExternalId + ':drv:' + d.licenseNumber;
            sf.First_Name__c = d.firstName;
            sf.Last_Name__c = d.lastName;
            sf.Middle_Name__c = d.middleName;
            if (String.isNotBlank(d.dateOfBirth)) {
                try {
                    sf.Date_of_Birth__c = Date.valueOf(d.dateOfBirth);
                } catch (Exception ignored) {
                }
            }
            sf.Driver_License__c = d.licenseNumber;
            sf.State__c = d.licenseState;
            sf.Primary_Driver__c = d.isPrimary == true;
            sf.Relationship_To__c = d.relationship;
            sf.Gender__c = d.gender;
            sf.Marital_Status__c = d.maritalStatus;
            sf.License_Status__c = d.licenseStatus;
            sf.Years_Experience__c = d.yearsExperience;
            sf.Occupation__c = d.occupation;
            records.add(sf);
        }
        if (records.isEmpty()) {
            return records;
        }
        Database.upsert(records, Driver__c.Legacy_DriverId__c, true);
        // Mirror onto VRNA__PL_Schedule__c. Idempotent: only previously-unmirrored
        // drivers get new schedule rows.
        RI_PolicyScheduleService.mirrorDrivers(policy.Id);
        return records;
    }

    public static List<Vehicle__c> patchVehicles(String policyId, RI_PolicyPatchDTO.VehicleCollection dto) {
        VRNA__Policy__c policy = loadPolicy(policyId);
        if (dto == null || dto.vehicles == null || dto.vehicles.isEmpty()) {
            throw new RI_MissingParamException('vehicles[] is required');
        }
        return upsertVehicles(policy, policyId, dto.vehicles);
    }

    /**
     * @description Builds + upserts Vehicle__c rows attached to the policy and
     *              mirrors them onto VRNA__PL_Vehicle__c. Shared by POST
     *              /policies and PATCH /policies/{id}/vehicles. No-ops on
     *              empty input.
     */
    public static List<Vehicle__c> upsertVehicles(
        VRNA__Policy__c policy,
        String policyExternalId,
        List<RI_CapPolicyDTO.Vehicle> vehicles
    ) {
        if (vehicles == null || vehicles.isEmpty()) {
            return new List<Vehicle__c>();
        }
        Map<String, String> ownerMap = new Map<String, String>{
            'owned' => 'OWNNOPAYMENT',
            'financed' => 'OWNMAKINGPAYMENT',
            'leased' => 'LEASED'
        };
        List<Vehicle__c> records = new List<Vehicle__c>();
        for (RI_CapPolicyDTO.Vehicle v : vehicles) {
            if (v == null) {
                continue;
            }
            Vehicle__c sf = new Vehicle__c();
            sf.Policy__c = policy.Id;
            sf.Account__c = policy.VRNA__Account__c;
            sf.Legacy_VehicleId__c = String.isNotBlank(v.vehicleId) ? v.vehicleId : policyExternalId + ':veh:' + v.vin;
            sf.VIN__c = v.vin;
            sf.Year__c = v.year == null ? null : String.valueOf(v.year);
            sf.Make__c = v.make;
            sf.Model__c = v.model;
            if (String.isNotBlank(v.ownershipType) && ownerMap.containsKey(v.ownershipType.toLowerCase())) {
                sf.Ownership_Type__c = ownerMap.get(v.ownershipType.toLowerCase());
            }
            sf.Annual_Mileage__c = v.annualMileage;
            sf.New_Cost_Amount__c = v.costNew;
            sf.Market_Value__c = v.insuredValue;
            sf.Registered_State__c = v.registeredState;
            records.add(sf);
        }
        if (records.isEmpty()) {
            return records;
        }
        Database.upsert(records, Vehicle__c.Legacy_VehicleId__c, true);
        RI_PolicyScheduleService.mirrorVehicles(policy.Id);
        return records;
    }

    private static VRNA__Policy__c loadPolicy(String policyId) {
        if (String.isBlank(policyId)) {
            throw new RI_MissingParamException('policyId path parameter is required');
        }
        String trimmed = policyId.trim();
        // Accept either the external policy id or the platform internal id —
        // same fallback rule as RI_PolicyApiService.read().
        Boolean internalForm = RI_RestPathUtil.looksLikeInternalId(trimmed);
        String soql =
            'SELECT Id, Legacy_PolicyId__c, VRNA__Account__c, VRNA__Policy_Number__c, ' +
            'VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Expiration_Date__c, ' +
            'VRNA__Date_First_Written__c, VRNA__Initial_Premium_Amount__c, ' +
            'VRNA__Billing_Frequency__c, VRNA__Billing_Type__c, LastModifiedDate ' +
            'FROM VRNA__Policy__c ' +
            (internalForm
                ? 'WHERE (Id = :trimmed OR Legacy_PolicyId__c = :trimmed) '
                : 'WHERE Legacy_PolicyId__c = :trimmed ') +
            'LIMIT 1';
        List<VRNA__Policy__c> found = Database.queryWithBinds(
            soql,
            new Map<String, Object>{ 'trimmed' => trimmed },
            AccessLevel.SYSTEM_MODE
        );
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Policy matches policyId=' + policyId);
        }
        return found[0];
    }

    private static void apply(VRNA__Policy__c policy, RI_PolicyPatchDTO dto) {
        if (String.isNotBlank(dto.policyNumber)) {
            policy.VRNA__Policy_Number__c = dto.policyNumber;
        }
        if (String.isNotBlank(dto.status)) {
            policy.VRNA__Status__c = dto.status;
        }
        if (String.isNotBlank(dto.effectiveDate)) {
            try {
                policy.VRNA__Effective_Date__c = Date.valueOf(dto.effectiveDate);
            } catch (Exception ignored) {
            }
        }
        if (String.isNotBlank(dto.expirationDate)) {
            try {
                policy.VRNA__Expiration_Date__c = Date.valueOf(dto.expirationDate);
            } catch (Exception ignored) {
            }
        }
        if (String.isNotBlank(dto.boundDate)) {
            try {
                policy.VRNA__Date_First_Written__c = Date.valueOf(dto.boundDate);
            } catch (Exception ignored) {
            }
        }
        if (dto.premium != null && dto.premium.annual != null) {
            policy.VRNA__Initial_Premium_Amount__c = dto.premium.annual;
        }
        if (dto.billing != null) {
            if (String.isNotBlank(dto.billing.frequency)) {
                policy.VRNA__Billing_Frequency__c = dto.billing.frequency;
            }
            if (String.isNotBlank(dto.billing.type)) {
                policy.VRNA__Billing_Type__c = dto.billing.type;
            }
        }
    }
}
