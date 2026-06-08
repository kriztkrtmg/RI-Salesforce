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
    // Schema v2 additions: symmetric with the POST request body.
    // recordType is the DeveloperName of VRNA__Policy__c.RecordTypeId
    // (e.g., "Prospective_PL_LOB"). isActive surfaces Active_Policy__c.
    public String recordType;
    public Boolean isActive;
    public String lineOfBusiness;
    public String department;
    public String effectiveDate;
    public String expirationDate;
    public String boundDate;
    public String cancellationDate;
    public String cancellationReason;
    // `annualPremium` reflects the current in-force annual premium
    // (`VRNA__Current_Annual_Premium__c`) — it tracks endorsements / renewals
    // over the policy term. `initialPremium` is the originally-bound amount
    // (`VRNA__Initial_Premium_Amount__c`) and stays fixed for the life of the
    // policy. `renewalPriceIncreasePct` compares annualPremium across terms.
    public Decimal annualPremium;
    public Decimal initialPremium;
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
    // Renewal-scoring inputs surfaced for the W-02 renewal agent (BRD-W02 §8.2a).
    // Read-only — written by Salesforce automations / agent UI, not via this API.
    public String agentOfRecord;
    public String customerTier;
    // Server-derived scoring fields. See `api-gaps-renewal-scoring.md` for the
    // canonical formula behind each. All are computed in fromRecord(...) from
    // columns / relationships pulled in querySelectPolicies — the engine reads
    // these directly and never has to chase additional GETs.
    public Decimal renewalPriceIncreasePct;
    // Forward-looking sibling of `renewalPriceIncreasePct`: compares this
    // policy's initial premium to the policy that supersedes it
    // (VRNA__Superseded_By__r). Surfaces the upcoming-term increment for
    // at-risk renewal flagging. Null when no superseded-by policy exists.
    public Decimal supersededPriceIncreasePct;
    public Boolean carrierNonRenewal;
    public Boolean previousTermCarrierNonRenewed;
    public String policyTag;
    // Cross-sell opportunity count, computed from the account's existing
    // policy lineup vs. the expected lineup per account type (BRD-W02 §8.2a).
    // Null on the bulk /cap/list path (governor-limit safety); populated on
    // single-record GET /policies/{id} and the embedded policy reads on
    // /cap/{accountId}. Engine consumers should treat null as "not loaded",
    // not "zero opportunities".
    public Integer crossSellOpportunities;
    // Manual flag indicating renewal payment has been received from the insured.
    // Projected from VRNA__Policy__c.Renewal_Payment_Confirmed__c.
    public Boolean renewalPaymentConfirmed;
    public UserRef primaryProducer;
    public UserRef customerServiceRep;
    public UserRef accountManager;
    public AccountRef subProducer;
    public AccountRef billingCompany;
    public CarrierRef issuingCarrier;
    public PolicyRef priorExpiredPolicy;
    public PolicyRef supersededBy;
    // Nested column-level projections of the related policies referenced by
    // VRNA__Prior_Expired_Policy__c and VRNA__Superseded_By__c. Carry the
    // same scalar/lookup/agencyMeta/riskFlags shape as the parent policy
    // (including `renewalPaymentConfirmed`), but DO NOT carry LOB sub-trees
    // (drivers/vehicles/coverages/property/locations/beneficiaries/quotedCarriers)
    // and DO NOT carry their own nested supersededPolicy/priorPolicy —
    // recursion is bounded at one level. Lightweight PolicyRef stubs above
    // (`priorExpiredPolicy`, `supersededBy`) remain for back-compat.
    public RI_PolicyReadDTO priorPolicy;
    public RI_PolicyReadDTO supersededPolicy;
    public UserRef owner;
    public UserRef createdBy;
    public AddressRef riskAddress;
    public AgencyMetaRef agencyMeta;
    // Read-only summaries
    public String renewalSummary;
    public String comparisonSummary;
    public String policySummary;
    // LOB sub-trees projected from live child SObjects. Populated by the
    // bulk-aware fromRecord overload; null for the single-arg variant.
    public List<RI_CapPolicyDTO.Driver> drivers;
    public List<RI_CapPolicyDTO.Vehicle> vehicles;
    public List<RI_CapPolicyDTO.Coverage> coverages;
    public RI_CapPolicyDTO.Property property;
    public List<RI_CapPolicyDTO.Location> locations;
    public List<RI_CapPolicyDTO.Beneficiary> beneficiaries;
    public List<RI_CapPolicyDTO.AdditionalInsured> additionalInsureds;
    public List<RI_CapPolicyDTO.ClassificationCode> classificationCodes;
    // Read-only — populated by downstream quoting workflows
    // (CAP intake does not write Proposed_Carrier__c).
    public List<RI_CapPolicyDTO.QuotedCarrier> quotedCarriers;
    // Multi-select risk flag picklists, projected as keyed arrays. Each
    // SObject column is a semicolon-delimited multiselect; this block
    // splits it into a list so callers don't have to.
    public RiskFlags riskFlags;
    // Envelope linkage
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
        public List<RI_Additional_Insured__c> additionalInsureds;
        public List<RI_Classification_Code__c> classificationCodes;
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
        // Server-derived: remap of the prior expired policy's current-term
        // claims flags (BRD-W02 §8.2 Cat 3). Empty / null when there is no
        // prior policy, or when the prior policy has no claims flags set.
        public List<String> priorTermClaims;
        // Server-derived from VRNA__Change_Request_Endorsement__c + the same
        // policy's current-term claims flags (BRD-W02 §8.2 Cat 6).
        //   `Endorsements_This_Term` — ≥1 endorsement effective in current term
        //   `No_Endorsement_or_Claim_This_Term` — zero endorsements + no claims flags
        // `Open_Service_Requests` is NOT emitted: Case has no Policy lookup
        // in the current data model. Tracked as a remaining gap.
        public List<String> serviceRelatedRisks;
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
        Map<String, Agency_Meta__c> agencyMetaByBranch = loadAgencyMeta(new List<VRNA__Policy__c>{ p });
        RI_PolicyReadDTO dto = fromRecord(p, agencyMetaByBranch);
        // Single-record entry point also loads the renewal-scoring extras that
        // can't be expressed in the main SOQL (endorsement child query, account
        // policy lineup). These are intentionally NOT loaded on the bulk path
        // (governor-limit safety on /cap/list pages) — callers needing them in
        // bulk should call fromRecord(p) per policy or wait for a bulkified
        // loader. See `api-gaps-renewal-scoring.md`.
        applyRenewalScoringExtras(dto, p);
        // Nested supersededPolicy / priorPolicy: one extra SOQL on this path.
        attachNestedPolicies(dto, p, loadNestedPolicies(new List<VRNA__Policy__c>{ p }, agencyMetaByBranch));
        return dto;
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
        // Schema v2: surface the RecordType DeveloperName and Active_Policy__c
        // flag so the read shape matches the POST body.
        if (p.RecordType != null) {
            dto.recordType = p.RecordType.DeveloperName;
        }
        dto.isActive = (Boolean) safeGet(p, 'Active_Policy__c');
        // Project the VRNA__Policy_Type__c picklist label back to the CAP
        // wire code (e.g. `Personal Auto` → `personal_auto`) so GET responses
        // are symmetric with POST request bodies. Unknown labels fall through
        // unchanged so we don't silently drop data.
        String lobCode = RI_PolicyApiService.vrnaTypeToLob(p.VRNA__Policy_Type__c);
        dto.lineOfBusiness = lobCode != null ? lobCode : p.VRNA__Policy_Type__c;
        dto.department = String.isBlank(p.VRNA__Department__c) ? null : p.VRNA__Department__c.toLowerCase();
        // CAP wire override: any policy stored under VRNA__Department__c='Trucking'
        // is projected as department='commercial' on read. The trucking
        // department is internal SF storage only — it never appears on the
        // wire. The stored value still drives POST validation via the
        // dept↔LOB matrix (POST may still send department=trucking inbound
        // for back-compat).
        if ('trucking'.equals(dto.department)) {
            dto.department = 'commercial';
        }
        dto.effectiveDate = p.VRNA__Effective_Date__c == null ? null : String.valueOf(p.VRNA__Effective_Date__c);
        dto.expirationDate = p.VRNA__Expiration_Date__c == null ? null : String.valueOf(p.VRNA__Expiration_Date__c);
        dto.boundDate = p.VRNA__Date_First_Written__c == null ? null : String.valueOf(p.VRNA__Date_First_Written__c);
        dto.cancellationDate = p.VRNA__Cancellation_Date__c == null
            ? null
            : String.valueOf(p.VRNA__Cancellation_Date__c);
        dto.cancellationReason = (String) safeGet(p, 'VRNA__Cancellation_Reason__c');
        dto.annualPremium = (Decimal) safeGet(p, 'VRNA__Current_Annual_Premium__c');
        dto.initialPremium = p.VRNA__Initial_Premium_Amount__c;
        dto.annualizedPremium = (Decimal) safeGet(p, 'VRNA__Annualized_Premium__c');
        dto.targetPremium = (Decimal) safeGet(p, 'VRNA__Target_Premium__c');
        dto.billingFrequency = p.VRNA__Billing_Frequency__c;
        dto.billingType = p.VRNA__Billing_Type__c;
        dto.paymentType = p.Payment_Type__c;
        dto.payMode = p.Pay_Mode__c;
        dto.billedViaBroker = p.Billed_Via_Broker__c;
        dto.renewalPaymentConfirmed = (Boolean) safeGet(p, 'Renewal_Payment_Confirmed__c');
        dto.agency = p.VRNA__Agency__c;
        dto.branch = p.VRNA__Branch__c;
        dto.agencyCode = (String) safeGet(p, 'VRNA__Agency_Code__c');
        dto.house = (Boolean) safeGet(p, 'VRNA__House__c');
        dto.policyIssuingState = p.VRNA__Policy_Issuing_State_picklist__c;
        dto.limitCategory = p.Limit_Category__c;
        dto.oldProducer = p.Old_Producer__c;
        dto.agentOfRecord = (String) safeGet(p, 'Agent_of_Record__c');
        // Customer tier lives on the parent Account; getSObject + safeGet
        // keeps the projection defensive when the relationship wasn't queried
        // (matches the projectUserSafe pattern used elsewhere in this class).
        dto.customerTier = projectAccountTier(p);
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

        // ----- Server-derived renewal-scoring fields (BRD-W02 §8.2a) -----
        dto.renewalPriceIncreasePct = computeRenewalPriceIncreasePct(p);
        dto.supersededPriceIncreasePct = computeSupersededPriceIncreasePct(p);
        dto.carrierNonRenewal = isCarrierNonRenewal(dto.riskFlags);
        dto.previousTermCarrierNonRenewed = isPreviousTermCarrierNonRenewed(p);
        dto.policyTag = derivePolicyTag(p);

        dto.creationSource = p.Creation_Source__c;
        dto.createdAt = p.CreatedDate;
        dto.updatedAt = p.LastModifiedDate;
        return dto;
    }

    public static List<RI_PolicyReadDTO> fromRecords(List<VRNA__Policy__c> policies) {
        Map<String, Agency_Meta__c> agencyMetaByBranch = loadAgencyMeta(policies);
        Map<Id, RI_PolicyReadDTO> nestedById = loadNestedPolicies(policies, agencyMetaByBranch);
        List<RI_PolicyReadDTO> out = new List<RI_PolicyReadDTO>();
        for (VRNA__Policy__c p : policies) {
            RI_PolicyReadDTO dto = fromRecord(p, agencyMetaByBranch);
            attachNestedPolicies(dto, p, nestedById);
            out.add(dto);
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
        // One additional bulk SOQL: load every nested supersededBy /
        // priorExpiredPolicy referenced by this batch so each parent can
        // attach its column-level projection without per-row SOQL.
        Map<Id, RI_PolicyReadDTO> nestedById = loadNestedPolicies(policies, effective);
        for (VRNA__Policy__c p : policies) {
            LobChildren lob = lobByPolicyId == null ? null : lobByPolicyId.get(p.Id);
            RI_PolicyReadDTO dto = fromRecord(p, effective, lob);
            attachNestedPolicies(dto, p, nestedById);
            out.add(dto);
        }
        return out;
    }

    /**
     * @description Bulk-loads the related policies referenced by
     *              VRNA__Superseded_By__c / VRNA__Prior_Expired_Policy__c on
     *              `parents`, projects each to a column-level RI_PolicyReadDTO
     *              (no LOB sub-trees, no further-nested supersededPolicy /
     *              priorPolicy), and returns a map keyed on the nested policy
     *              SF Id. Empty when neither lookup is set on any parent.
     *
     *              Reuses the parent's pre-loaded `agencyMetaByBranch` so we
     *              don't issue a duplicate Agency_Meta__c read. The nested
     *              projection's agency-meta block resolves only when the
     *              nested policy's branch matches an entry already in that
     *              map; missing branches surface as a null agencyMeta block.
     */
    @TestVisible
    private static Map<Id, RI_PolicyReadDTO> loadNestedPolicies(
        List<VRNA__Policy__c> parents,
        Map<String, Agency_Meta__c> agencyMetaByBranch
    ) {
        Map<Id, RI_PolicyReadDTO> out = new Map<Id, RI_PolicyReadDTO>();
        if (parents == null || parents.isEmpty()) {
            return out;
        }
        Set<Id> ids = new Set<Id>();
        for (VRNA__Policy__c p : parents) {
            Id sup = (Id) safeGet(p, 'VRNA__Superseded_By__c');
            Id pri = (Id) safeGet(p, 'VRNA__Prior_Expired_Policy__c');
            if (sup != null) {
                ids.add(sup);
            }
            if (pri != null) {
                ids.add(pri);
            }
        }
        if (ids.isEmpty()) {
            return out;
        }
        List<VRNA__Policy__c> nested;
        try {
            nested = RI_PolicyApiService.findByPolicySfIds(ids);
        } catch (Exception ignored) {
            // Best-effort: if the nested lookup fails (FLS, missing field,
            // etc.) the parent still renders without the nested block.
            return out;
        }
        Map<String, Agency_Meta__c> effective = agencyMetaByBranch == null
            ? new Map<String, Agency_Meta__c>()
            : agencyMetaByBranch;
        for (VRNA__Policy__c n : nested) {
            // Two-arg overload — projects scalars + lookup refs + agencyMeta
            // + riskFlags. Does NOT set supersededPolicy / priorPolicy or
            // LOB sub-trees, so recursion is bounded at one level.
            out.put(n.Id, fromRecord(n, effective));
        }
        return out;
    }

    /**
     * @description Attaches the nested column-level supersededPolicy /
     *              priorPolicy projections to `dto` from a pre-loaded map.
     *              No-op when `nestedById` is null/empty or neither lookup
     *              is set on the parent.
     */
    private static void attachNestedPolicies(
        RI_PolicyReadDTO dto,
        VRNA__Policy__c p,
        Map<Id, RI_PolicyReadDTO> nestedById
    ) {
        if (nestedById == null || nestedById.isEmpty()) {
            return;
        }
        Id sup = (Id) safeGet(p, 'VRNA__Superseded_By__c');
        if (sup != null) {
            dto.supersededPolicy = nestedById.get(sup);
        }
        Id pri = (Id) safeGet(p, 'VRNA__Prior_Expired_Policy__c');
        if (pri != null) {
            dto.priorPolicy = nestedById.get(pri);
        }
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
            // Read-only — populated by downstream quoting workflows, not by CAP intake.
            dto.quotedCarriers = projectQuotedCarriers(lob.quotedCarriers);
            dto.additionalInsureds = projectAdditionalInsureds(lob.additionalInsureds);
            dto.classificationCodes = projectClassificationCodes(lob.classificationCodes);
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

    /**
     * @description Safely projects the parent Account's Customer_Tier__c.
     *              Returns null when the relationship wasn't queried or the
     *              field is empty.
     */
    private static String projectAccountTier(VRNA__Policy__c p) {
        try {
            SObject related = p.getSObject('VRNA__Account__r');
            if (related == null || !(related instanceof Account)) {
                return null;
            }
            return (String) safeGet((Account) related, 'Customer_Tier__c');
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
        rf.priorTermClaims = derivePriorTermClaims(p);
        return rf;
    }

    // Remap from the prior policy's current-term claims flags. The agent's
    // scoring profile keys on these Prior_Term_* values, so the remap is
    // canonical (not just cosmetic).
    private static final Map<String, String> CLAIMS_TO_PRIOR_TERM = new Map<String, String>{
        'Recent_Claims_Filed' => 'Prior_Term_Recent_Claims',
        'Multiple_Claims' => 'Prior_Term_Multiple_Claims',
        'High_Severity_Claims' => 'Prior_Term_High_Severity',
        'Open_or_Unresolved_Claims' => 'Prior_Term_Open_or_Unresolved_Claims'
    };

    private static List<String> derivePriorTermClaims(VRNA__Policy__c p) {
        SObject priorRaw;
        try {
            priorRaw = p.getSObject('VRNA__Prior_Expired_Policy__r');
        } catch (Exception ignored) {
            return null;
        }
        if (priorRaw == null || !(priorRaw instanceof VRNA__Policy__c)) {
            return null;
        }
        List<String> priorClaims = splitMultiselect(
            (String) safeGet((VRNA__Policy__c) priorRaw, 'Claims_Related_Risk__c')
        );
        if (priorClaims == null || priorClaims.isEmpty()) {
            return null;
        }
        List<String> out = new List<String>();
        for (String flag : priorClaims) {
            String mapped = CLAIMS_TO_PRIOR_TERM.get(flag);
            if (mapped != null) {
                out.add(mapped);
            }
        }
        return out.isEmpty() ? null : out;
    }

    /**
     * @description (BRD-W02 §8.2a +60) True when the carrier non-renewed the
     *              current policy. Derived from `riskFlags.carrierRelatedRisks`
     *              membership rather than a dedicated boolean column.
     *              Returns null when the array itself is null (callers can
     *              distinguish "no risk flags loaded" from "no non-renewal").
     */
    private static Boolean isCarrierNonRenewal(RiskFlags rf) {
        if (rf == null || rf.carrierRelatedRisks == null) {
            return null;
        }
        return rf.carrierRelatedRisks.contains('Carrier_Non_Renewal');
    }

    /**
     * @description (BRD-W02 §8.2a +20) True when the prior expired policy was
     *              carrier-non-renewed — sustained elevated churn risk for
     *              1–2 cycles. Null when there's no prior policy.
     */
    private static Boolean isPreviousTermCarrierNonRenewed(VRNA__Policy__c p) {
        SObject priorRaw;
        try {
            priorRaw = p.getSObject('VRNA__Prior_Expired_Policy__r');
        } catch (Exception ignored) {
            return null;
        }
        if (priorRaw == null || !(priorRaw instanceof VRNA__Policy__c)) {
            return null;
        }
        List<String> priorCarrierFlags = splitMultiselect(
            (String) safeGet((VRNA__Policy__c) priorRaw, 'Carrier_Related_Risk__c')
        );
        if (priorCarrierFlags == null) {
            return false;
        }
        return priorCarrierFlags.contains('Carrier_Non_Renewal');
    }

    /**
     * @description (BRD-W02 §8.2a) Computes raw renewal price increase % —
     *              looking BACKWARD at the prior term. Compares the current
     *              policy's originally-bound premium against the prior
     *              policy's originally-bound premium, traversed live through
     *              VRNA__Prior_Expired_Policy__r. Null when either side is
     *              missing or the prior premium is zero.
     *
     *              See `computeSupersededPriceIncreasePct` for the forward-
     *              looking sibling (current vs. the policy that supersedes
     *              this one).
     */
    private static Decimal computeRenewalPriceIncreasePct(VRNA__Policy__c p) {
        Decimal current = p.VRNA__Initial_Premium_Amount__c;
        Decimal prior = traverseInitialPremium(p, 'VRNA__Prior_Expired_Policy__r');
        return pctDelta(current, prior);
    }

    /**
     * @description Forward-looking counterpart to
     *              `computeRenewalPriceIncreasePct` — compares the current
     *              policy's originally-bound premium against the premium on
     *              the policy that supersedes it (VRNA__Superseded_By__r).
     *              Surfaces the upcoming-term increment so renewal scoring
     *              can flag at-risk accounts before the new term binds.
     *              Null when there is no superseded-by policy or the current
     *              premium is zero.
     */
    private static Decimal computeSupersededPriceIncreasePct(VRNA__Policy__c p) {
        Decimal current = p.VRNA__Initial_Premium_Amount__c;
        Decimal next = traverseInitialPremium(p, 'VRNA__Superseded_By__r');
        return pctDelta(next, current);
    }

    private static Decimal traverseInitialPremium(VRNA__Policy__c p, String relName) {
        try {
            SObject related = p.getSObject(relName);
            if (related instanceof VRNA__Policy__c) {
                return ((VRNA__Policy__c) related).VRNA__Initial_Premium_Amount__c;
            }
        } catch (Exception ignored) {
            // Relationship wasn't queried or related record missing.
        }
        return null;
    }

    private static Decimal pctDelta(Decimal newer, Decimal older) {
        if (newer == null || older == null || older == 0) {
            return null;
        }
        return ((newer - older) / older * 100).setScale(2);
    }

    // Heuristic threshold for the `Anchor` policyTag. Per v2 §8.4 this will
    // become agency-configurable; until then it lives as a constant so the
    // tag emits today and the scoring engine has a stable contract.
    private static final Decimal ANCHOR_PREMIUM_THRESHOLD = 5000;

    /**
     * @description (BRD-W02 §8.2a, context-only) Precedence-based derivation
     *              of the policy tag from existing columns:
     *                Cross_Sell__c → 'Cross_Sell'
     *                Has_Winback_Prospect__c → 'Win_Back'
     *                annualPremium ≥ threshold → 'Anchor'
     *              Returns null when none of the above apply.
     */
    private static String derivePolicyTag(VRNA__Policy__c p) {
        Boolean crossSell = (Boolean) safeGet(p, 'Cross_Sell__c');
        if (crossSell == true) {
            return 'Cross_Sell';
        }
        Boolean winback = (Boolean) safeGet(p, 'Has_Winback_Prospect__c');
        if (winback == true) {
            return 'Win_Back';
        }
        Decimal premium = (Decimal) safeGet(p, 'VRNA__Current_Annual_Premium__c');
        if (premium != null && premium >= ANCHOR_PREMIUM_THRESHOLD) {
            return 'Anchor';
        }
        return null;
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

    /**
     * @description Loads and applies the renewal-scoring extras that need
     *              separate SOQL: endorsement child rows for `serviceRelatedRisks`
     *              and account-level policy lineup for `crossSellOpportunities`.
     *              Two queries per call — safe for single-record GET paths;
     *              avoided on the bulk path.
     */
    private static void applyRenewalScoringExtras(RI_PolicyReadDTO dto, VRNA__Policy__c p) {
        try {
            dto.riskFlags.serviceRelatedRisks = deriveServiceRelatedRisks(p, dto.riskFlags.claimsRelatedRisks);
        } catch (Exception ignored) {
            // Leave null if the endorsement query fails for any reason —
            // scoring engine treats null as "not loaded".
        }
        try {
            dto.crossSellOpportunities = deriveCrossSellOpportunities(p);
        } catch (Exception ignored) {
            // Leave null on any lookup failure.
        }
    }

    /**
     * @description (BRD-W02 §8.2 Cat 6) Derives the service-risk multiselect
     *              from change request endorsements + claims flags.
     */
    private static List<String> deriveServiceRelatedRisks(VRNA__Policy__c p, List<String> claimsFlags) {
        Date effective = p.VRNA__Effective_Date__c;
        Date expiration = p.VRNA__Expiration_Date__c;
        if (effective == null || expiration == null) {
            return null;
        }
        Integer endorsementCount = [
            SELECT COUNT()
            FROM VRNA__Change_Request_Endorsement__c
            WHERE
                VRNA__Policy__c = :p.Id
                AND VRNA__Endorsement_Effective_Date__c >= :effective
                AND VRNA__Endorsement_Effective_Date__c < :expiration
            WITH SYSTEM_MODE
        ];
        Boolean hasClaims = claimsFlags != null && !claimsFlags.isEmpty();
        List<String> out = new List<String>();
        if (endorsementCount > 0) {
            out.add('Endorsements_This_Term');
        } else if (!hasClaims) {
            // Distinct signal per BRD: zero endorsements AND zero claims this
            // term — organic-rate-action heuristic.
            out.add('No_Endorsement_or_Claim_This_Term');
        }
        return out.isEmpty() ? null : out;
    }

    // Expected LOB lineup per account type. Personal accounts should have
    // auto + home + umbrella + life; commercial should have liability cover
    // (BOP packages GL+CP) + commercial auto + WC + umbrella. Engine pulls
    // the gap; agency can override the lineup later (BRD-W02 §8.4).
    private static final Map<String, Set<String>> CROSS_SELL_LINEUP_BY_ACCOUNT_TYPE = new Map<String, Set<String>>{
        'individual' => new Set<String>{ 'personal_auto', 'homeowners', 'umbrella', 'life' },
        'commercial' => new Set<String>{ 'bop', 'commercial_auto', 'workers_compensation', 'umbrella' }
    };

    /**
     * @description (BRD-W02 §8.2a, context-only) Counts the LOBs the account
     *              doesn't yet hold against the expected lineup for its type.
     *              Returns 0 (not null) when the account has every lineup
     *              entry; returns null only when the account or its type
     *              can't be resolved.
     */
    private static Integer deriveCrossSellOpportunities(VRNA__Policy__c p) {
        if (p.VRNA__Account__c == null) {
            return null;
        }
        // Resolve account type from the parent Account — cheap lookup (one
        // SOQL on a primary-key bind, no risk of governor blow-up). Reuse
        // RI_AccountReadDTO.deriveType so the wire-shape inference is shared.
        List<Account> accts = [
            SELECT Id, RecordType.DeveloperName, VRNA__D_B_A__c, VRNA__Federal_TaxID__c, VRNA__Organization_Type__c
            FROM Account
            WHERE Id = :p.VRNA__Account__c
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (accts.isEmpty()) {
            return null;
        }
        String accountType = RI_AccountReadDTO.deriveType(accts[0]);
        Set<String> lineup = CROSS_SELL_LINEUP_BY_ACCOUNT_TYPE.get(accountType);
        if (lineup == null) {
            return null;
        }
        // Held LOBs = distinct policy types on the account (active + recent).
        // Single SOQL grouped by Policy_Type__c.
        Set<String> heldLobCodes = new Set<String>();
        for (AggregateResult ar : [
            SELECT VRNA__Policy_Type__c lob
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :p.VRNA__Account__c
            GROUP BY VRNA__Policy_Type__c
        ]) {
            String picklist = (String) ar.get('lob');
            String code = RI_PolicyApiService.vrnaTypeToLob(picklist);
            if (code != null) {
                heldLobCodes.add(code);
            }
        }
        Integer count = 0;
        for (String lob : lineup) {
            if (!heldLobCodes.contains(lob)) {
                count++;
            }
        }
        return count;
    }

    private static Object safeGet(SObject rec, String fieldName) {
        try {
            return rec.get(fieldName);
        } catch (Exception ignored) {
            return null;
        }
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
            dto.licenseClass = (String) safeGet(d, 'License_Class__c');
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
            Object gvwr = safeGet(v, 'GVWR__c');
            dto.gvwr = gvwr == null ? null : Integer.valueOf((Decimal) gvwr);
            dto.vehicleClass = (String) safeGet(v, 'Vehicle_Class__c');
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

    /**
     * @description Read-only projection of `Proposed_Carrier__c` rows attached
     *              to the policy. CAP intake does NOT write these rows;
     *              downstream quoting workflows do. Surfaced on GET so
     *              consumers see what carriers have been proposed without a
     *              follow-up call.
     */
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

    private static List<RI_CapPolicyDTO.AdditionalInsured> projectAdditionalInsureds(
        List<RI_Additional_Insured__c> rows
    ) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.AdditionalInsured> out = new List<RI_CapPolicyDTO.AdditionalInsured>();
        for (RI_Additional_Insured__c r : rows) {
            RI_CapPolicyDTO.AdditionalInsured ai = new RI_CapPolicyDTO.AdditionalInsured();
            ai.name = r.Insured_Name__c;
            if (
                String.isNotBlank(r.Street__c) ||
                String.isNotBlank(r.City__c) ||
                String.isNotBlank(r.State__c) ||
                String.isNotBlank(r.Postal_Code__c)
            ) {
                RI_CapDTO.Address addr = new RI_CapDTO.Address();
                addr.street = r.Street__c;
                addr.city = r.City__c;
                addr.state = r.State__c;
                addr.postalCode = r.Postal_Code__c;
                ai.address = addr;
            }
            out.add(ai);
        }
        return out;
    }

    private static List<RI_CapPolicyDTO.ClassificationCode> projectClassificationCodes(
        List<RI_Classification_Code__c> rows
    ) {
        if (rows == null || rows.isEmpty()) {
            return null;
        }
        List<RI_CapPolicyDTO.ClassificationCode> out = new List<RI_CapPolicyDTO.ClassificationCode>();
        for (RI_Classification_Code__c r : rows) {
            RI_CapPolicyDTO.ClassificationCode cc = new RI_CapPolicyDTO.ClassificationCode();
            cc.code = r.Code__c;
            cc.description = r.Description__c;
            cc.payroll = r.Payroll__c;
            cc.rate = r.Rate__c;
            out.add(cc);
        }
        return out;
    }
}
