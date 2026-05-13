/**
 * @description Outbound projection of VRNA__Policy__c for the REST mirror.
 *              Identity fields (`policyId`, `accountId`, and every nested
 *              `*Id` on drivers / vehicles / coverages / locations /
 *              beneficiaries) carry the Salesforce Id so consumers can
 *              round-trip back into the platform. Legacy_*Id__c columns
 *              remain available internally for inbound lookups by external
 *              key. Lookup-backed identity fields project as structured
 *              Ref objects (UserRef keyed on Username, AccountRef keyed on
 *              Account.Id, CarrierRef keyed on Carrier_Short_Name__c,
 *              PolicyRef keyed on Policy.Id).
 *
 *              submittedBy is still JSON-stashed (no dedicated SF column).
 *              All other lookup/metadata fields now read from real columns.
 *
 *              Agency Meta details (phone, timing, etc.) are surfaced when the
 *              policy's VRNA__Branch__c value matches a Agency_Meta__c record
 *              (see RI_PolicyReadDTO.fromRecords).
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields, PMD.ExcessivePublicCount, PMD.CyclomaticComplexity')
public class RI_PolicyReadDTO {
    public String policyId;
    public String accountId;
    public String policyNumber;
    public String status;
    public String policyType;
    public String department;
    public String effectiveDate;
    public String expirationDate;
    public String boundDate;
    public String cancellationDate;
    public String cancellationReason;
    public Decimal annualPremium;
    public Decimal annualizedPremium;
    public Decimal targetPremium;
    public String billingFrequency;
    public String billingType;
    public String paymentType;
    public String payMode;
    public Boolean billedViaBroker;
    public String agency;
    public String branch;
    public String agencyCode;
    public Boolean house;
    public String policyIssuingState;
    public String limitCategory;
    public String oldProducer;
    public UserRef primaryProducer;
    public UserRef customerServiceRep;
    public UserRef accountManager;
    public AccountRef subProducer;
    public AccountRef billingCompany;
    public CarrierRef issuingCarrier;
    public PolicyRef priorExpiredPolicy;
    public PolicyRef supersededBy;
    public UserRef owner;
    public UserRef createdBy;
    public AddressRef riskAddress;
    public AgencyMetaRef agencyMeta;
    // Read-only summaries
    public String renewalSummary;
    public String comparisonSummary;
    public String policySummary;
    // JSON-stashed (no SF column) — `submittedBy` is a flat string; the
    // other entries below are nested sub-trees stashed at ingest time
    // because they have no dedicated SObject (mortgagee on its own,
    // life-insured details, workers-comp classification codes,
    // umbrella underlying-policies list, GL operations description, etc.).
    public String submittedBy;
    public Object mortgagee;
    public Object lifeInsured;
    public Object workersComp;
    public Object umbrella;
    public Object generalLiability;
    public Object truckingOperations;
    public Object flags;
    // LOB sub-trees projected from live child SObjects. Populated by the
    // bulk-aware fromRecord overload; null for the single-arg variant.
    public List<RI_CapPolicyDTO.Driver> drivers;
    public List<RI_CapPolicyDTO.Vehicle> vehicles;
    public List<RI_CapPolicyDTO.Coverage> coverages;
    public RI_CapPolicyDTO.Property property;
    public List<RI_CapPolicyDTO.Location> locations;
    public List<RI_CapPolicyDTO.Beneficiary> beneficiaries;
    public List<RI_CapPolicyDTO.QuotedCarrier> quotedCarriers;
    // Multi-select risk flag picklists, projected as keyed arrays. Each
    // SObject column is a semicolon-delimited multiselect; this block
    // splits it into a list so callers don't have to.
    public RiskFlags riskFlags;
    // Envelope linkage
    public String submissionId;
    public String creationSource;
    public Datetime createdAt;
    public Datetime updatedAt;

    /**
     * @description Pre-loaded child-record bundle that the bulk
     *              fromRecord overload uses to project LOB sub-trees
     *              without per-policy SOQL. Built by RI_CapSearchService
     *              by grouping bulk-loaded child records by Policy__c.
     */
    public class LobChildren {
        public List<Driver__c> drivers;
        public List<Vehicle__c> vehicles;
        public List<RI_Coverage__c> coverages;
        public Property__c property;
        public List<RI_Location__c> locations;
        public List<RI_Beneficiary__c> beneficiaries;
        public List<Proposed_Carrier__c> quotedCarriers;
    }

    public class UserRef {
        public String username;
        public String fullName;
        public String email;
        public String phone;
        public String eightByEightAgentId;
        public Boolean isActive;
    }

    public class AccountRef {
        public String accountId;
        public String name;
    }

    public class CarrierRef {
        public String code;
        public String name;
    }

    public class PolicyRef {
        public String policyId;
        public String policyNumber;
    }

    public class AddressRef {
        public String street;
        public String city;
        public String state;
        public String postalCode;
        public String country;
    }

    public class RiskFlags {
        // Single-select picklist (Risk_Category__c). One of:
        // Critical | High | Moderate | Low.
        public String riskCategory;
        public List<String> carrierRelatedRisks;
        public List<String> claimsRelatedRisks;
        public List<String> coverageRelatedRisks;
        public List<String> documentsRelatedRisks;
        public List<String> engagementRelatedRisks;
        public List<String> paymentRelatedRisks;
        public List<String> peopleRelatedRisks;
        public List<String> riskProfileRelatedRisks;
    }

    public class AgencyMetaRef {
        public String agencyName;
        public String phone;
        public String timing;
        public String assignmentType;
        public Boolean insuredCommunication;
        public String obQueueId;
    }

    /**
     * @description Single-record convenience that performs its own Agency_Meta__c
     *              lookup. Used by GET /policies/{policyId}.
     */
    public static RI_PolicyReadDTO fromRecord(VRNA__Policy__c p) {
        return fromRecord(p, loadAgencyMeta(new List<VRNA__Policy__c>{ p }));
    }

    public static RI_PolicyReadDTO fromRecord(VRNA__Policy__c p, Map<String, Agency_Meta__c> agencyMetaByBranch) {
        RI_PolicyReadDTO dto = new RI_PolicyReadDTO();
        dto.policyId = p.Id;
        // Embedded `accountId` carries the SF Account.Id so consumers can
        // round-trip back into Salesforce without needing the legacy id
        // (which may be null for non-CAP-ingested accounts).
        dto.accountId = p.VRNA__Account__c;
        dto.policyNumber = p.VRNA__Policy_Number__c;
        dto.status = p.VRNA__Status__c;
        dto.policyType = p.VRNA__Policy_Type__c;
        dto.department = p.VRNA__Department__c;
        dto.effectiveDate = p.VRNA__Effective_Date__c == null ? null : String.valueOf(p.VRNA__Effective_Date__c);
        dto.expirationDate = p.VRNA__Expiration_Date__c == null ? null : String.valueOf(p.VRNA__Expiration_Date__c);
        dto.boundDate = p.VRNA__Date_First_Written__c == null ? null : String.valueOf(p.VRNA__Date_First_Written__c);
        dto.cancellationDate = p.VRNA__Cancellation_Date__c == null
            ? null
            : String.valueOf(p.VRNA__Cancellation_Date__c);
        dto.cancellationReason = (String) safeGet(p, 'VRNA__Cancellation_Reason__c');
        dto.annualPremium = p.VRNA__Initial_Premium_Amount__c;
        dto.annualizedPremium = (Decimal) safeGet(p, 'VRNA__Annualized_Premium__c');
        dto.targetPremium = (Decimal) safeGet(p, 'VRNA__Target_Premium__c');
        dto.billingFrequency = p.VRNA__Billing_Frequency__c;
        dto.billingType = p.VRNA__Billing_Type__c;
        dto.paymentType = p.Payment_Type__c;
        dto.payMode = p.Pay_Mode__c;
        dto.billedViaBroker = p.Billed_Via_Broker__c;
        dto.agency = p.VRNA__Agency__c;
        dto.branch = p.VRNA__Branch__c;
        dto.agencyCode = (String) safeGet(p, 'VRNA__Agency_Code__c');
        dto.house = (Boolean) safeGet(p, 'VRNA__House__c');
        dto.policyIssuingState = p.VRNA__Policy_Issuing_State_picklist__c;
        dto.limitCategory = p.Limit_Category__c;
        dto.oldProducer = p.Old_Producer__c;
        dto.primaryProducer = projectUserSafe(p, 'VRNA__Primary_Producer__r');
        dto.customerServiceRep = projectUserSafe(p, 'Customer_Service_Representative__r');
        dto.accountManager = projectUserSafe(p, 'VRNA__Account_Manager__r');
        dto.subProducer = projectAccountSafe(p, 'VRNA__Sub_Producer__r');
        dto.billingCompany = projectAccountSafe(p, 'VRNA__Billing_Company__r');
        dto.issuingCarrier = projectCarrierSafe(p, 'VRNA__Issuing_Carrier__r');
        dto.priorExpiredPolicy = projectPolicySafe(p, 'VRNA__Prior_Expired_Policy__r');
        dto.supersededBy = projectPolicySafe(p, 'VRNA__Superseded_By__r');
        // Owner is polymorphic (User or Group); only project when it's actually a User.
        dto.owner = projectUserSafe(p, 'Owner');
        dto.createdBy = projectUserSafe(p, 'CreatedBy');
        dto.riskAddress = projectRiskAddress(p);
        dto.renewalSummary = (String) safeGet(p, 'Renewal_Summary__c');
        dto.comparisonSummary = (String) safeGet(p, 'Comparison_Summary__c');
        dto.policySummary = (String) safeGet(p, 'Policy_Summary__c');

        // Agency Meta: match VRNA__Branch__c against Agency_Meta__c.Agency_Name__c.
        if (String.isNotBlank(p.VRNA__Branch__c) && agencyMetaByBranch != null) {
            Agency_Meta__c meta = agencyMetaByBranch.get(p.VRNA__Branch__c);
            if (meta != null) {
                AgencyMetaRef ref = new AgencyMetaRef();
                ref.agencyName = meta.Agency_Name__c;
                ref.phone = meta.Phone__c;
                ref.timing = meta.Timing__c;
                ref.assignmentType = meta.Assignment_Type__c;
                ref.insuredCommunication = meta.Insured_Communication__c;
                ref.obQueueId = meta.OB_Queue_Id__c;
                dto.agencyMeta = ref;
            }
        }

        dto.riskFlags = projectRiskFlags(p);

        // submittedBy is still JSON-stashed (no dedicated SF column for it).
        applyDetailJson(dto, p.Policy_Details_JSON__c);

        dto.submissionId = p.Submission_Id__c;
        dto.creationSource = p.Creation_Source__c;
        dto.createdAt = p.CreatedDate;
        dto.updatedAt = p.LastModifiedDate;
        return dto;
    }

    public static List<RI_PolicyReadDTO> fromRecords(List<VRNA__Policy__c> policies) {
        Map<String, Agency_Meta__c> agencyMetaByBranch = loadAgencyMeta(policies);
        List<RI_PolicyReadDTO> out = new List<RI_PolicyReadDTO>();
        for (VRNA__Policy__c p : policies) {
            out.add(fromRecord(p, agencyMetaByBranch));
        }
        return out;
    }

    /**
     * @description Bulk variant that accepts a pre-loaded agency-meta map so
     *              the caller can amortize one SOQL across many calls. Used
     *              by RI_CapSearchService for /cap/list and /cap/search.
     */
    public static List<RI_PolicyReadDTO> fromRecords(
        List<VRNA__Policy__c> policies,
        Map<String, Agency_Meta__c> agencyMetaByBranch
    ) {
        return fromRecords(policies, agencyMetaByBranch, null);
    }

    /**
     * @description Full bulk variant — accepts pre-loaded agency-meta plus
     *              the LOB child records keyed by the policy SF Id. Used by
     *              /cap/list, /cap/search, and the single-record GET so the
     *              response carries drivers / vehicles / coverages / etc.
     *              under each policy.
     */
    public static List<RI_PolicyReadDTO> fromRecords(
        List<VRNA__Policy__c> policies,
        Map<String, Agency_Meta__c> agencyMetaByBranch,
        Map<Id, LobChildren> lobByPolicyId
    ) {
        List<RI_PolicyReadDTO> out = new List<RI_PolicyReadDTO>();
        Map<String, Agency_Meta__c> effective = agencyMetaByBranch == null
            ? new Map<String, Agency_Meta__c>()
            : agencyMetaByBranch;
        for (VRNA__Policy__c p : policies) {
            LobChildren lob = lobByPolicyId == null ? null : lobByPolicyId.get(p.Id);
            out.add(fromRecord(p, effective, lob));
        }
        return out;
    }

    /**
     * @description Single-record projection with LOB sub-trees pre-loaded.
     *              When `lob` is null, the policy projects column-level
     *              fields only (same as the no-LOB overload).
     */
    public static RI_PolicyReadDTO fromRecord(
        VRNA__Policy__c p,
        Map<String, Agency_Meta__c> agencyMetaByBranch,
        LobChildren lob
    ) {
        RI_PolicyReadDTO dto = fromRecord(p, agencyMetaByBranch);
        if (lob != null) {
            dto.drivers = projectDrivers(lob.drivers);
            dto.vehicles = projectVehicles(lob.vehicles, lob.drivers);
            dto.coverages = projectCoverages(lob.coverages);
            dto.property = projectProperty(lob.property);
            dto.locations = projectLocations(lob.locations);
            dto.beneficiaries = projectBeneficiaries(lob.beneficiaries);
            dto.quotedCarriers = projectQuotedCarriers(lob.quotedCarriers);
        }
        return dto;
    }

    @TestVisible
    private static Map<String, Agency_Meta__c> loadAgencyMeta(List<VRNA__Policy__c> policies) {
        Map<String, Agency_Meta__c> byBranch = new Map<String, Agency_Meta__c>();
        Set<String> branches = new Set<String>();
        for (VRNA__Policy__c p : policies) {
            if (String.isNotBlank(p.VRNA__Branch__c)) {
                branches.add(p.VRNA__Branch__c);
            }
        }
        if (branches.isEmpty()) {
            return byBranch;
        }
        try {
            for (Agency_Meta__c m : [
                SELECT Agency_Name__c, Phone__c, Timing__c, Assignment_Type__c, Insured_Communication__c, OB_Queue_Id__c
                FROM Agency_Meta__c
                WHERE Agency_Name__c IN :branches
            ]) {
                byBranch.put(m.Agency_Name__c, m);
            }
        } catch (Exception e) {
            // Agency_Meta__c may not be readable by the running profile; the
            // policy response should still succeed without agencyMeta in that case.
        }
        return byBranch;
    }

    /**
     * @description Safely projects a User reference via getSObject. Returns null
     *              if the relationship is missing, the related record isn't a
     *              User (e.g., Owner is a Queue/Group), or the cast fails.
     */
    private static UserRef projectUserSafe(VRNA__Policy__c p, String relName) {
        try {
            SObject related = p.getSObject(relName);
            if (related == null || !(related instanceof User)) {
                return null;
            }
            User u = (User) related;
            UserRef ref = new UserRef();
            ref.username = u.Username;
            ref.fullName = u.Name;
            ref.email = u.Email;
            ref.phone = (String) safeGet(u, 'Phone');
            ref.eightByEightAgentId = (String) safeGet(u, 'Eightx8_Agent_ID__c');
            ref.isActive = (Boolean) safeGet(u, 'IsActive');
            return ref;
        } catch (Exception ignored) {
            return null;
        }
    }

    private static AccountRef projectAccountSafe(VRNA__Policy__c p, String relName) {
        try {
            SObject related = p.getSObject(relName);
            if (related == null || !(related instanceof Account)) {
                return null;
            }
            Account a = (Account) related;
            AccountRef ref = new AccountRef();
            ref.accountId = a.Id;
            ref.name = a.Name;
            return ref;
        } catch (Exception ignored) {
            return null;
        }
    }

    private static CarrierRef projectCarrierSafe(VRNA__Policy__c p, String relName) {
        try {
            SObject related = p.getSObject(relName);
            if (related == null || !(related instanceof Account)) {
                return null;
            }
            Account a = (Account) related;
            CarrierRef ref = new CarrierRef();
            ref.code = (String) safeGet(a, 'Carrier_Short_Name__c');
            ref.name = a.Name;
            return ref;
        } catch (Exception ignored) {
            return null;
        }
    }

    private static PolicyRef projectPolicySafe(VRNA__Policy__c p, String relName) {
        try {
            SObject related = p.getSObject(relName);
            if (related == null || !(related instanceof VRNA__Policy__c)) {
                return null;
            }
            VRNA__Policy__c rel = (VRNA__Policy__c) related;
            PolicyRef ref = new PolicyRef();
            ref.policyId = rel.Id;
            ref.policyNumber = rel.VRNA__Policy_Number__c;
            return ref;
        } catch (Exception ignored) {
            return null;
        }
    }

    /**
     * @description Projects the 8 multiselect risk-flag picklists on the
     *              policy into a typed RiskFlags block. Each SObject column
     *              stores selections as a semicolon-delimited string; this
     *              helper splits each into a List<String>, omitting blanks.
     *              Returns an empty RiskFlags object (with null lists)
     *              when the policy has no selections, so the key always
     *              appears in the response.
     */
    private static RiskFlags projectRiskFlags(VRNA__Policy__c p) {
        RiskFlags rf = new RiskFlags();
        rf.riskCategory = (String) safeGet(p, 'Risk_Category__c');
        rf.carrierRelatedRisks = splitMultiselect((String) safeGet(p, 'Carrier_Related_Risk__c'));
        rf.claimsRelatedRisks = splitMultiselect((String) safeGet(p, 'Claims_Related_Risk__c'));
        rf.coverageRelatedRisks = splitMultiselect((String) safeGet(p, 'Coverage_Related_Risk__c'));
        rf.documentsRelatedRisks = splitMultiselect((String) safeGet(p, 'Documents_Related_Risk__c'));
        rf.engagementRelatedRisks = splitMultiselect((String) safeGet(p, 'Engagement_Related_Risk__c'));
        rf.paymentRelatedRisks = splitMultiselect((String) safeGet(p, 'Payment_Related_Risk__c'));
        rf.peopleRelatedRisks = splitMultiselect((String) safeGet(p, 'People_Related_Risk__c'));
        rf.riskProfileRelatedRisks = splitMultiselect((String) safeGet(p, 'Risk_Profile_Related_Risk__c'));
        return rf;
    }

    private static List<String> splitMultiselect(String raw) {
        if (String.isBlank(raw)) {
            return null;
        }
        List<String> out = new List<String>();
        for (String token : raw.split(';')) {
            String trimmed = token == null ? '' : token.trim();
            if (String.isNotBlank(trimmed)) {
                out.add(trimmed);
            }
        }
        return out.isEmpty() ? null : out;
    }

    private static AddressRef projectRiskAddress(VRNA__Policy__c p) {
        // Risk_Address__c is a compound Address field. The Apex cast can fail
        // when the runtime returns a typed object that isn't directly cast-able
        // (some org versions); guard the projection in try/catch so a bad cast
        // doesn't cause a 500 on the policy read.
        try {
            Object raw = p.get('Risk_Address__c');
            if (raw == null) {
                return null;
            }
            if (raw instanceof Address) {
                Address addr = (Address) raw;
                AddressRef ref = new AddressRef();
                ref.street = addr.getStreet();
                ref.city = addr.getCity();
                ref.state = addr.getState();
                ref.postalCode = addr.getPostalCode();
                ref.country = addr.getCountry();
                return ref;
            }
        } catch (Exception ignored) {
            // Compound Address access can throw on orgs without the feature; skip silently.
        }
        return null;
    }

    private static Object safeGet(SObject rec, String fieldName) {
        try {
            return rec.get(fieldName);
        } catch (Exception ignored) {
            return null;
        }
    }

    private static void applyDetailJson(RI_PolicyReadDTO dto, String rawJson) {
        if (String.isBlank(rawJson)) {
            return;
        }
        try {
            Object parsed = JSON.deserializeUntyped(rawJson);
            if (!(parsed instanceof Map<String, Object>)) {
                return;
            }
            Map<String, Object> detailMap = (Map<String, Object>) parsed;
            dto.submittedBy = stringFrom(detailMap, 'submittedBy');
            // Nested sub-trees stashed at ingest time because they have no
            // dedicated SObject. Pass through as untyped JSON so the wire
            // shape matches what the caller originally sent.
            dto.mortgagee = detailMap.get('mortgagee');
            dto.lifeInsured = detailMap.get('lifeInsured');
            dto.workersComp = detailMap.get('workersComp');
            dto.umbrella = detailMap.get('umbrella');
            dto.generalLiability = detailMap.get('generalLiability');
            dto.truckingOperations = detailMap.get('truckingOperations');
            dto.flags = detailMap.get('flags');
        } catch (Exception ignored) {
            // ignore parse errors — JSON content is best-effort metadata
        }
    }

    private static String stringFrom(Map<String, Object> detailMap, String key) {
        Object val = detailMap.get(key);
        return val == null ? null : String.valueOf(val);
    }

    // ---- LOB sub-tree projections (live SObject → CAP DTO) -----------------
    // Each `project*` helper mirrors the field mapping in
    // RI_CapPolicyQueueable.upsert* in reverse. Fields the queueable does
    // NOT persist (e.g., vehicle.color, driver.industry) stay null in the
    // projection — they were never written, so we can't reconstruct them.

    private static List<RI_CapPolicyDTO.Driver> projectDrivers(List<Driver__c> rows) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.Driver> out = new List<RI_CapPolicyDTO.Driver>();
        for (Driver__c d : rows) {
            RI_CapPolicyDTO.Driver dto = new RI_CapPolicyDTO.Driver();
            dto.driverId = d.Id;
            dto.firstName = d.First_Name__c;
            dto.middleName = d.Middle_Name__c;
            dto.lastName = d.Last_Name__c;
            dto.dateOfBirth = d.Date_of_Birth__c == null ? null : String.valueOf(d.Date_of_Birth__c);
            dto.licenseNumber = d.Driver_License__c;
            dto.licenseState = d.State__c;
            dto.isPrimary = d.Primary_Driver__c;
            dto.relationship = d.Relationship_To__c;
            dto.gender = d.Gender__c;
            dto.maritalStatus = d.Marital_Status__c;
            dto.licenseStatus = d.License_Status__c;
            dto.firstLicensedDate = d.Date_First_Licensed__c == null ? null : String.valueOf(d.Date_First_Licensed__c);
            dto.yearsExperience = d.Years_Experience__c == null ? null : Integer.valueOf(d.Years_Experience__c);
            dto.occupation = d.Occupation__c;
            out.add(dto);
        }
        return out;
    }

    private static List<RI_CapPolicyDTO.Vehicle> projectVehicles(List<Vehicle__c> rows, List<Driver__c> drivers) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        // Reverse-lookup from Driver SF Id back to license number so we can
        // surface `primaryDriverRef` the way it came in.
        Map<Id, String> driverLicenseById = new Map<Id, String>();
        if (drivers != null) {
            for (Driver__c d : drivers) {
                if (d.Id != null && String.isNotBlank(d.Driver_License__c)) {
                    driverLicenseById.put(d.Id, d.Driver_License__c);
                }
            }
        }
        Map<String, String> reverseOwnership = new Map<String, String>{
            'OWNNOPAYMENT' => 'owned',
            'OWNMAKINGPAYMENT' => 'financed',
            'LEASED' => 'leased'
        };
        List<RI_CapPolicyDTO.Vehicle> out = new List<RI_CapPolicyDTO.Vehicle>();
        for (Vehicle__c v : rows) {
            RI_CapPolicyDTO.Vehicle dto = new RI_CapPolicyDTO.Vehicle();
            dto.vehicleId = v.Id;
            dto.vin = v.VIN__c;
            if (String.isNotBlank(v.Year__c)) {
                try {
                    dto.year = Integer.valueOf(v.Year__c);
                } catch (Exception ignored) {
                    // year column is text; ignore non-numeric values.
                }
            }
            dto.make = v.Make__c;
            dto.model = v.Model__c;
            if (String.isNotBlank(v.Ownership_Type__c) && reverseOwnership.containsKey(v.Ownership_Type__c)) {
                dto.ownershipType = reverseOwnership.get(v.Ownership_Type__c);
            }
            dto.annualMileage = v.Annual_Mileage__c == null ? null : Integer.valueOf(v.Annual_Mileage__c);
            dto.costNew = v.New_Cost_Amount__c;
            dto.insuredValue = v.Market_Value__c;
            dto.registeredState = v.Registered_State__c;
            if (v.Primary_Driver__c != null && driverLicenseById.containsKey(v.Primary_Driver__c)) {
                dto.primaryDriverRef = driverLicenseById.get(v.Primary_Driver__c);
            }
            RI_CapPolicyDTO.VehicleFeatures features = new RI_CapPolicyDTO.VehicleFeatures();
            features.antiLockBrakes = (Boolean) safeGet(v, 'Anti_Lock_Brakes__c');
            Object antiTheft = safeGet(v, 'Anti_Theft_Device__c');
            features.antiTheft = antiTheft != null && String.isNotBlank(String.valueOf(antiTheft));
            dto.features = features;
            out.add(dto);
        }
        return out;
    }

    private static List<RI_CapPolicyDTO.Coverage> projectCoverages(List<RI_Coverage__c> rows) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.Coverage> out = new List<RI_CapPolicyDTO.Coverage>();
        for (RI_Coverage__c c : rows) {
            RI_CapPolicyDTO.Coverage dto = new RI_CapPolicyDTO.Coverage();
            dto.coverageId = c.Id;
            dto.type = c.Coverage_Type__c;
            dto.coverageCode = c.Coverage_Code__c;
            dto.perPersonLimit = c.Per_Person_Limit__c;
            dto.perOccurrenceLimit = c.Per_Occurrence_Limit__c;
            dto.aggregateLimit = c.Aggregate_Limit__c;
            dto.limit_x = c.Limit__c;
            dto.deductible = c.Deductible__c;
            dto.deductibleType = c.Deductible_Type__c;
            dto.faceAmount = c.Face_Amount__c;
            dto.dailyLimit = c.Daily_Limit__c;
            dto.perDisablementLimit = c.Per_Disablement_Limit__c;
            dto.maxDays = c.Max_Days__c == null ? null : Integer.valueOf(c.Max_Days__c);
            dto.appliesTo = c.Applies_To__c;
            dto.waitingPeriodDays = c.Waiting_Period_Days__c == null ? null : Integer.valueOf(c.Waiting_Period_Days__c);
            dto.percentOfA = c.Percent_Of_A__c;
            out.add(dto);
        }
        return out;
    }

    private static RI_CapPolicyDTO.Property projectProperty(Property__c row) {
        if (row == null) {
            return null;
        }
        RI_CapPolicyDTO.Property dto = new RI_CapPolicyDTO.Property();
        dto.dwellingType = (String) safeGet(row, 'Dwelling_Type__c');
        dto.occupancy = (String) safeGet(row, 'Occupancy__c');
        Object yb = safeGet(row, 'Year_Built__c');
        if (yb != null) {
            try {
                dto.yearBuilt = Integer.valueOf(String.valueOf(yb));
            } catch (Exception ignored) {
            }
        }
        Object sf = safeGet(row, 'Square_Footage__c');
        if (sf != null) {
            try {
                dto.squareFeet = Integer.valueOf(String.valueOf(sf));
            } catch (Exception ignored) {
            }
        }
        dto.constructionType = (String) safeGet(row, 'Construction_Type__c');
        dto.constructionStyle = (String) safeGet(row, 'Construction_Style__c');
        dto.buildingQuality = (String) safeGet(row, 'Building_Quality__c');
        dto.condition = (String) safeGet(row, 'Building_Condition__c');
        Object br = safeGet(row, 'Number_of_Bed_Rooms__c');
        if (br != null) {
            try {
                dto.bedrooms = Integer.valueOf(String.valueOf(br));
            } catch (Exception ignored) {
            }
        }
        Object fb = safeGet(row, 'Number_of_Full_Baths__c');
        if (fb != null) {
            try {
                dto.fullBaths = Integer.valueOf(String.valueOf(fb));
            } catch (Exception ignored) {
            }
        }
        Object hb = safeGet(row, 'Number_of_Half_Baths__c');
        if (hb != null) {
            try {
                dto.halfBaths = Integer.valueOf(String.valueOf(hb));
            } catch (Exception ignored) {
            }
        }
        dto.roofMaterial = (String) safeGet(row, 'Roof_Material_Type__c');
        // Address (top-level on Property)
        String pstreet = (String) safeGet(row, 'Property_Street__c');
        String pcity = (String) safeGet(row, 'Property_City__c');
        String pstate = (String) safeGet(row, 'Property_State__c');
        String pzip = (String) safeGet(row, 'Property_Postal_Code__c');
        if (pstreet != null || pcity != null || pstate != null || pzip != null) {
            RI_CapDTO.Address addr = new RI_CapDTO.Address();
            addr.street = pstreet;
            addr.city = pcity;
            addr.state = pstate;
            addr.postalCode = pzip;
            dto.address = addr;
        }
        // Valuation
        Object rc = safeGet(row, 'Dwelling_Replacement_Cost__c');
        Object amv = safeGet(row, 'Assessed_Market_Value__c');
        if (rc != null || amv != null) {
            RI_CapPolicyDTO.PropertyValuation val = new RI_CapPolicyDTO.PropertyValuation();
            val.replacementCost = (Decimal) rc;
            val.assessedMarketValue = (Decimal) amv;
            dto.valuation = val;
        }
        // Basement
        Object bsmPresent = safeGet(row, 'Basement__c');
        Object bsmType = safeGet(row, 'Basement_Type__c');
        if (bsmPresent != null || bsmType != null) {
            RI_CapPolicyDTO.PropertyBasement bsm = new RI_CapPolicyDTO.PropertyBasement();
            bsm.present = (Boolean) bsmPresent;
            bsm.type = (String) bsmType;
            dto.basement = bsm;
        }
        // HVAC
        Object hvacAC = safeGet(row, 'Air_Conditioning_Type__c');
        if (hvacAC != null) {
            RI_CapPolicyDTO.PropertyHvac hvac = new RI_CapPolicyDTO.PropertyHvac();
            hvac.airConditioning = (String) hvacAC;
            dto.hvac = hvac;
        }
        // Security
        Object burglar = safeGet(row, 'Burglar_Protection_Device__c');
        if (burglar != null) {
            RI_CapPolicyDTO.PropertySecurity sec = new RI_CapPolicyDTO.PropertySecurity();
            sec.burglarAlarm = (Boolean) burglar;
            dto.security = sec;
        }
        // Fire protection
        Object hydrantFt = safeGet(row, 'Distance_To_Fire_Hydrant__c');
        Object stationMi = safeGet(row, 'Distance_To_Fire_Station__c');
        if (hydrantFt != null || stationMi != null) {
            RI_CapPolicyDTO.PropertyFireProtection fp = new RI_CapPolicyDTO.PropertyFireProtection();
            if (hydrantFt != null) {
                try {
                    fp.distanceToHydrantFt = Integer.valueOf(String.valueOf(hydrantFt));
                } catch (Exception ignored) {
                }
            }
            fp.distanceToStationMiles = (Decimal) stationMi;
            dto.fireProtection = fp;
        }
        // Exposures
        Object bizOnPremises = safeGet(row, 'Business_On_Premises__c');
        if (bizOnPremises != null) {
            RI_CapPolicyDTO.PropertyExposures exp = new RI_CapPolicyDTO.PropertyExposures();
            exp.businessOnPremises = (Boolean) bizOnPremises;
            dto.exposures = exp;
        }
        return dto;
    }

    private static List<RI_CapPolicyDTO.Location> projectLocations(List<RI_Location__c> rows) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.Location> out = new List<RI_CapPolicyDTO.Location>();
        for (RI_Location__c l : rows) {
            RI_CapPolicyDTO.Location dto = new RI_CapPolicyDTO.Location();
            dto.locationId = l.Id;
            dto.isPrimary = l.Is_Primary__c;
            if (
                String.isNotBlank(l.Street__c) ||
                String.isNotBlank(l.City__c) ||
                String.isNotBlank(l.State__c) ||
                String.isNotBlank(l.Postal_Code__c)
            ) {
                RI_CapDTO.Address addr = new RI_CapDTO.Address();
                addr.street = l.Street__c;
                addr.city = l.City__c;
                addr.state = l.State__c;
                addr.postalCode = l.Postal_Code__c;
                addr.country = l.Country__c;
                dto.address = addr;
            }
            dto.buildingOwnership = l.Building_Ownership__c;
            dto.yearBuilt = l.Year_Built__c == null ? null : Integer.valueOf(l.Year_Built__c);
            dto.squareFeet = l.Square_Feet__c == null ? null : Integer.valueOf(l.Square_Feet__c);
            dto.constructionType = l.Construction_Type__c;
            dto.occupancyType = l.Occupancy_Type__c;
            dto.buildingLimit = l.Building_Limit__c;
            dto.businessPersonalPropertyLimit = l.BPP_Limit__c;
            dto.roofYear = l.Roof_Year__c == null ? null : Integer.valueOf(l.Roof_Year__c);
            dto.sprinklerSystem = l.Sprinkler_System__c;
            dto.alarmSystem = l.Alarm_System__c;
            out.add(dto);
        }
        return out;
    }

    private static List<RI_CapPolicyDTO.Beneficiary> projectBeneficiaries(List<RI_Beneficiary__c> rows) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.Beneficiary> out = new List<RI_CapPolicyDTO.Beneficiary>();
        for (RI_Beneficiary__c b : rows) {
            RI_CapPolicyDTO.Beneficiary dto = new RI_CapPolicyDTO.Beneficiary();
            dto.beneficiaryId = b.Id;
            dto.firstName = b.First_Name__c;
            dto.middleName = b.Middle_Name__c;
            dto.lastName = b.Last_Name__c;
            dto.dateOfBirth = b.Date_of_Birth__c == null ? null : String.valueOf(b.Date_of_Birth__c);
            dto.relationship = b.Relationship__c;
            dto.percentage = b.Percentage__c;
            dto.type = b.Type__c;
            out.add(dto);
        }
        return out;
    }

    private static List<RI_CapPolicyDTO.QuotedCarrier> projectQuotedCarriers(List<Proposed_Carrier__c> rows) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.QuotedCarrier> out = new List<RI_CapPolicyDTO.QuotedCarrier>();
        for (Proposed_Carrier__c q : rows) {
            RI_CapPolicyDTO.QuotedCarrier dto = new RI_CapPolicyDTO.QuotedCarrier();
            dto.name = q.Carrier_Name__c;
            dto.code = q.Quoting_Carrier_Code__c;
            dto.premium = q.Premium__c;
            dto.status = q.Status__c;
            dto.term = q.Policy_Term__c;
            dto.failureReason = q.Comments__c;
            out.add(dto);
        }
        return out;
    }
}
