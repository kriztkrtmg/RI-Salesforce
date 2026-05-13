/**
 * @description Outbound projection of VRNA__Policy__c for the REST mirror.
 *              Salesforce Ids are never exposed; only Legacy_PolicyId__c
 *              and Legacy_AccountId__c round-trip. Lookup-backed identity
 *              fields project as structured Ref objects (UserRef keyed on
 *              Username, AccountRef keyed on Legacy_AccountId__c, CarrierRef
 *              keyed on Carrier_Short_Name__c, PolicyRef keyed on
 *              Legacy_PolicyId__c).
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
    // JSON-stashed (no SF column)
    public String submittedBy;
    // Envelope linkage
    public String submissionId;
    public String creationSource;
    public Datetime createdAt;
    public Datetime updatedAt;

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
        dto.policyId = p.Legacy_PolicyId__c;
        dto.accountId = p.Legacy_AccountId__c;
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
        List<RI_PolicyReadDTO> out = new List<RI_PolicyReadDTO>();
        Map<String, Agency_Meta__c> effective = agencyMetaByBranch == null
            ? new Map<String, Agency_Meta__c>()
            : agencyMetaByBranch;
        for (VRNA__Policy__c p : policies) {
            out.add(fromRecord(p, effective));
        }
        return out;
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
            ref.accountId = a.Legacy_AccountId__c;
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
            ref.policyId = rel.Legacy_PolicyId__c;
            ref.policyNumber = rel.VRNA__Policy_Number__c;
            return ref;
        } catch (Exception ignored) {
            return null;
        }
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
        } catch (Exception ignored) {
            // ignore parse errors — JSON content is best-effort metadata
        }
    }

    private static String stringFrom(Map<String, Object> detailMap, String key) {
        Object val = detailMap.get(key);
        return val == null ? null : String.valueOf(val);
    }
}
