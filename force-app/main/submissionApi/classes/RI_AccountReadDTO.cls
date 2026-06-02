/**
 * @description Outbound projection of an Account for the REST mirror.
 *              `accountId` carries the Salesforce Id so consumers can
 *              round-trip back into the platform. Legacy_AccountId__c
 *              remains available internally for inbound lookups by
 *              external key. User Ids are projected as UserRef objects
 *              keyed on Username.
 *
 *              Scope: only `individual` and `commercial` (Business) accounts
 *              are surfaced through the API. Carrier/Employee/Vendor/Partner
 *              record types are filtered out at the selector layer.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields, PMD.ExcessivePublicCount')
public class RI_AccountReadDTO {
    public String accountId;
    public String name;
    public String type; // 'individual' | 'commercial'
    public String prefix;
    public String firstName;
    public String middleName;
    public String lastName;
    public String email;
    public String phone;
    // Renamed from `cellPhone` to `mobilePhone` in schema v2 so request and
    // response use the same field name. Maps to Account.VRNA__Cell_Phone__c.
    public String mobilePhone;
    public String gender;
    public String dateOfBirth;
    public String customerTier;
    public String customerStatus;
    public Boolean automatedInsuredCommunication;
    public Boolean vipAccount;
    public Boolean houseAccount;
    public String popUpAlert;
    public String notes;
    public String languagePreference;
    public String dotNumber;
    public String mcNumber;
    public String referralSource;
    public String agency;
    public String branch;
    public String branchPhone;
    public RI_PolicyReadDTO.AgencyMetaRef agencyMeta;
    public String creationSource;
    public String recordType;
    // Aggregates surfaced via MCP — number of policies in various states.
    public Decimal totalInForcePLPolicies;
    public Decimal totalInForceCLPolicies;
    public Decimal totalPolicies;
    public Decimal totalCancelledNonRenewedPolicies;
    public String nextRenewalDate;
    public UserRef primaryProducer;
    public UserRef accountManager;
    public UserRef customerServiceRep;
    public UserRef owner;
    public UserRef createdBy;
    public AccountRef subProducer;
    public NaicsRef businessNaics;
    // Note: the `business` block lives at the envelope root, NOT nested
    // here under `account`, to mirror the POST request shape (where
    // `business` is also a top-level sibling of `account`). Use
    // `RI_AccountReadDTO.projectBusiness(Account)` to build it.
    public AddressProjection mailingAddress;
    public AddressProjection billingAddress;
    public List<Object> contacts;
    public Datetime createdAt;
    public Datetime updatedAt;

    public class BusinessProjection {
        public String dba;
        public String fein;
        public String entityType;
        public Decimal annualRevenue;
        public String industryCode;
        public String industryDescription;
        public String website;
        public String dotNumber;
        public String mcNumber;
        public Integer fullTimeEmployees;
        public Integer partTimeEmployees;
        public Integer yearsInBusiness;
    }

    public class AddressProjection {
        public String street;
        public String city;
        public String state;
        public String postalCode;
        public String country;
        public String county;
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

    public class NaicsRef {
        public String code;
        public String description;
        public String industryTitle;
    }

    /**
     * @description Single-record projection that also embeds the contacts
     *              linked to the account. Used by single-record reads
     *              (GET /accounts/{id}, GET /submissions/{id}.currentAccount).
     *              List endpoints use fromRecord/fromRecords to avoid N+1.
     */
    public static RI_AccountReadDTO fromRecordWithContacts(Account a) {
        RI_AccountReadDTO dto = fromRecord(a);
        dto.contacts = loadContacts(a.Id);
        return dto;
    }

    /**
     * @description Bulk-friendly variant — uses pre-loaded contacts and
     *              relies on a primed agency-meta cache (call
     *              primeAgencyMetaCache before invoking this for many
     *              accounts in a row). Used by /cap/list and /cap/search via
     *              RI_CapSearchService.
     */
    public static RI_AccountReadDTO fromRecordWithPreloadedContacts(Account a, List<Contact> preloadedContacts) {
        RI_AccountReadDTO dto = fromRecord(a);
        if (preloadedContacts != null) {
            List<Object> contactDtos = new List<Object>();
            for (RI_ContactReadDTO c : RI_ContactReadDTO.fromRecords(preloadedContacts)) {
                contactDtos.add(c);
            }
            dto.contacts = contactDtos;
        }
        return dto;
    }

    public static RI_AccountReadDTO fromRecord(Account a) {
        RI_AccountReadDTO dto = new RI_AccountReadDTO();
        dto.accountId = a.Id;
        dto.name = a.Name;
        dto.type = deriveType(a);
        dto.prefix = (String) safeGet(a, 'VRNA__Prefix__c');
        dto.firstName = a.VRNA__First_Name__c;
        dto.middleName = (String) safeGet(a, 'VRNA__Middle_Name__c');
        dto.lastName = a.VRNA__Last_Name__c;
        dto.email = a.VRNA__Email__c;
        dto.phone = a.Phone;
        dto.mobilePhone = (String) safeGet(a, 'VRNA__Cell_Phone__c');
        dto.gender = (String) safeGet(a, 'VRNA__Gender__c');
        dto.dateOfBirth = a.VRNA__Birthdate__c == null ? null : String.valueOf(a.VRNA__Birthdate__c);
        dto.customerTier = a.Customer_Tier__c;
        dto.customerStatus = (String) safeGet(a, 'Customer_Status__c');
        dto.automatedInsuredCommunication = a.Automated_Insured_Communication__c;
        dto.vipAccount = a.VIP_Account__c;
        dto.houseAccount = (Boolean) safeGet(a, 'VRNA__House_Account__c');
        dto.popUpAlert = (String) safeGet(a, 'VRNA__Pop_up_Alert__c');
        dto.notes = (String) safeGet(a, 'VRNA__Notes__c');
        dto.languagePreference = (String) safeGet(a, 'Language_Preference__c');
        dto.totalInForcePLPolicies = (Decimal) safeGet(a, 'VRNA__Total_In_Force_PL_Policies__c');
        dto.totalInForceCLPolicies = (Decimal) safeGet(a, 'VRNA__Total_In_Force_CL_Policies__c');
        dto.totalPolicies = (Decimal) safeGet(a, 'VRNA__Total_Policies__c');
        dto.totalCancelledNonRenewedPolicies = (Decimal) safeGet(a, 'VRNA__Total_Cancelled_Non_Renewed_Policies__c');
        Object nrd = safeGet(a, 'VRNA__Next_Renewal_Date__c');
        dto.nextRenewalDate = nrd == null ? null : String.valueOf(nrd);
        // Agency metadata resolved from the branch name. `branchPhone` is a
        // flat convenience copy of agencyMeta.phone for call-routing displays
        // that don't want to drill into the nested block.
        dto.agencyMeta = lookupAgencyMeta(a.Branch__c);
        dto.branchPhone = dto.agencyMeta == null ? null : dto.agencyMeta.phone;
        dto.dotNumber = a.DOT_Number__c;
        dto.mcNumber = a.MC_Number__c;
        dto.referralSource = a.VRNA__Referral_Source__c;
        dto.agency = a.Agency__c;
        dto.branch = a.Branch__c;
        dto.creationSource = a.Creation_Source__c;
        dto.recordType = a.RecordType == null ? null : a.RecordType.DeveloperName;
        dto.primaryProducer = projectUser((User) a.getSObject('VRNA__Primary_Producer__r'));
        dto.accountManager = projectUser((User) a.getSObject('CL_Account_Manager__r'));
        dto.customerServiceRep = projectUser((User) a.getSObject('Customer_Service_Rep__r'));
        dto.owner = projectUser((User) a.getSObject('Owner'));
        dto.createdBy = projectUser((User) a.getSObject('CreatedBy'));
        dto.subProducer = projectAccountRef((Account) a.getSObject('VRNA__Sub_Producer__r'));
        dto.businessNaics = projectNaics(a);
        dto.createdAt = a.CreatedDate;
        dto.updatedAt = a.LastModifiedDate;

        // Business projection lives at the envelope root (top-level `business`
        // block, mirroring the POST request). Callers build it via projectBusiness().

        dto.mailingAddress = projectAddress(
            a.ShippingStreet,
            a.ShippingCity,
            a.ShippingStateCode,
            a.ShippingPostalCode,
            a.ShippingCountryCode,
            (String) safeGet(a, 'Mailing_County__c')
        );
        dto.billingAddress = projectAddress(
            a.BillingStreet,
            a.BillingCity,
            a.BillingStateCode,
            a.BillingPostalCode,
            a.BillingCountryCode,
            null
        );
        return dto;
    }

    public static List<RI_AccountReadDTO> fromRecords(List<Account> accounts) {
        List<RI_AccountReadDTO> out = new List<RI_AccountReadDTO>();
        for (Account a : accounts) {
            out.add(fromRecord(a));
        }
        return out;
    }

    /**
     * @description Derives the API-facing `type` from the Account's RecordType
     *              developer name. Falls back to the business-block heuristic
     *              for records with no RecordType (test fixtures, etc.).
     *              Public so other DTOs (e.g. RI_PolicyReadDTO when computing
     *              cross-sell opportunities) share one inference path.
     */
    /**
     * @description Builds a BusinessProjection from the account record when
     *              any of the commercial-marker fields are populated.
     *              Returns null for non-commercial accounts. The result is
     *              meant to live at the envelope root (`data.business`),
     *              symmetric with the top-level `business` block in the POST
     *              request body. Not nested under `data.account` — see
     *              comment on the (removed) `business` field above.
     */
    public static BusinessProjection projectBusiness(Account a) {
        if (a == null) {
            return null;
        }
        if (
            String.isBlank(a.VRNA__D_B_A__c) &&
            String.isBlank(a.VRNA__Federal_TaxID__c) &&
            String.isBlank(a.VRNA__Organization_Type__c)
        ) {
            return null;
        }
        BusinessProjection biz = new BusinessProjection();
        biz.dba = a.VRNA__D_B_A__c;
        biz.fein = a.VRNA__Federal_TaxID__c;
        biz.entityType = a.VRNA__Organization_Type__c;
        biz.annualRevenue = a.AnnualRevenue;
        biz.industryDescription = a.Industry;
        biz.website = a.Website;
        SObject naicsRel = a.getSObject('Business_NAICS_Code__r');
        if (naicsRel != null) {
            biz.industryCode = (String) naicsRel.get('NAICS_Code__c');
        }
        biz.dotNumber = a.DOT_Number__c;
        biz.mcNumber = a.MC_Number__c;
        Object emp = safeGet(a, 'VRNA__Number_of_Employees__c');
        if (emp != null) {
            // Source field is a single total. Emit the value as fullTimeEmployees;
            // partTimeEmployees stays null. See applyBusinessFields write-side note.
            biz.fullTimeEmployees = Integer.valueOf((Decimal) emp);
        }
        Object started = safeGet(a, 'VRNA__Date_Business_Started__c');
        if (started != null) {
            Date d = (Date) started;
            Integer years = Date.today().year() - d.year();
            biz.yearsInBusiness = years < 0 ? 0 : years;
        }
        return biz;
    }

    public static String deriveType(Account a) {
        String dev = a.RecordType == null ? null : a.RecordType.DeveloperName;
        if (String.isNotBlank(dev)) {
            if (dev.startsWithIgnoreCase('VRNA__Business_Account') || dev.startsWithIgnoreCase('Business_Account')) {
                return 'commercial';
            }
            if (
                dev.startsWithIgnoreCase('VRNA__Individual_Account') || dev.startsWithIgnoreCase('Individual_Account')
            ) {
                return 'individual';
            }
        }
        return isCommercialAccount(a) ? 'commercial' : 'individual';
    }

    private static Boolean isCommercialAccount(Account a) {
        return String.isNotBlank(a.VRNA__D_B_A__c) ||
            String.isNotBlank(a.VRNA__Federal_TaxID__c) ||
            String.isNotBlank(a.VRNA__Organization_Type__c);
    }

    private static Object safeGet(SObject rec, String fieldName) {
        try {
            return rec.get(fieldName);
        } catch (Exception ignored) {
            return null;
        }
    }

    /**
     * @description Resolves agency metadata (phone, timing, assignment type,
     *              insured-communication flag, OB queue id) by matching the
     *              account's branch against the agency metadata table. Same
     *              shape as the Policy read's agencyMeta. Best-effort —
     *              returns null when the metadata isn't readable.
     */
    /**
     * @description When non-null, lookupAgencyMeta consults this map instead
     *              of issuing a SOQL — used by the CAP list/search bulk path
     *              so projecting many accounts doesn't fan out to N queries.
     *              Callers MUST clear it (set to null) when they're done.
     */
    @TestVisible
    private static Map<String, Agency_Meta__c> bulkAgencyMetaByBranch;

    /**
     * @description Sets the bulk agency-meta cache. The cache is consulted
     *              by lookupAgencyMeta on subsequent calls until cleared.
     */
    public static void primeAgencyMetaCache(Map<String, Agency_Meta__c> byBranch) {
        bulkAgencyMetaByBranch = byBranch;
    }

    /** @description Clears the bulk agency-meta cache. */
    public static void clearAgencyMetaCache() {
        bulkAgencyMetaByBranch = null;
    }

    private static RI_PolicyReadDTO.AgencyMetaRef lookupAgencyMeta(String branchName) {
        if (String.isBlank(branchName)) {
            return null;
        }
        Agency_Meta__c meta = null;
        if (bulkAgencyMetaByBranch != null) {
            meta = bulkAgencyMetaByBranch.get(branchName);
            if (meta == null) {
                return null;
            }
        } else {
            try {
                List<Agency_Meta__c> rows = [
                    SELECT
                        Agency_Name__c,
                        Phone__c,
                        Timing__c,
                        Assignment_Type__c,
                        Insured_Communication__c,
                        OB_Queue_Id__c
                    FROM Agency_Meta__c
                    WHERE Agency_Name__c = :branchName
                    LIMIT 1
                ];
                if (rows.isEmpty()) {
                    return null;
                }
                meta = rows[0];
            } catch (Exception ignored) {
                return null;
            }
        }
        RI_PolicyReadDTO.AgencyMetaRef ref = new RI_PolicyReadDTO.AgencyMetaRef();
        ref.agencyName = meta.Agency_Name__c;
        ref.phone = meta.Phone__c;
        ref.timing = meta.Timing__c;
        ref.assignmentType = meta.Assignment_Type__c;
        ref.insuredCommunication = meta.Insured_Communication__c;
        ref.obQueueId = meta.OB_Queue_Id__c;
        return ref;
    }

    /**
     * @description Loads contacts linked to an account and projects them
     *              through `RI_ContactReadDTO`. Best-effort — returns an empty
     *              list when the running profile can't read the related rows.
     */
    @TestVisible
    private static List<Object> loadContacts(Id accountId) {
        List<Object> out = new List<Object>();
        if (accountId == null) {
            return out;
        }
        try {
            for (Contact c : [
                SELECT
                    Id,
                    FirstName,
                    LastName,
                    Name,
                    Email,
                    Phone,
                    MobilePhone,
                    HomePhone,
                    Title,
                    Birthdate,
                    Legacy_ContactId__c,
                    AccountId,
                    MailingStreet,
                    MailingCity,
                    MailingState,
                    MailingPostalCode,
                    MailingCountry
                FROM Contact
                WHERE AccountId = :accountId
                LIMIT 50
            ]) {
                Map<String, Object> contactDto = new Map<String, Object>();
                contactDto.put('contactId', c.Legacy_ContactId__c);
                contactDto.put('firstName', c.FirstName);
                contactDto.put('lastName', c.LastName);
                contactDto.put('name', c.Name);
                contactDto.put('email', c.Email);
                contactDto.put('phone', c.Phone);
                contactDto.put('mobilePhone', c.MobilePhone);
                contactDto.put('homePhone', c.HomePhone);
                contactDto.put('title', c.Title);
                contactDto.put('dateOfBirth', c.Birthdate == null ? null : String.valueOf(c.Birthdate));
                Map<String, Object> addr = new Map<String, Object>();
                addr.put('street', c.MailingStreet);
                addr.put('city', c.MailingCity);
                addr.put('state', c.MailingState);
                addr.put('postalCode', c.MailingPostalCode);
                addr.put('country', c.MailingCountry);
                contactDto.put('mailingAddress', addr);
                out.add(contactDto);
            }
        } catch (Exception ignored) {
            // Best-effort — return whatever we collected before failure.
        }
        return out;
    }

    private static UserRef projectUser(User u) {
        if (u == null) {
            return null;
        }
        UserRef ref = new UserRef();
        ref.username = u.Username;
        ref.fullName = u.Name;
        ref.email = u.Email;
        ref.phone = (String) safeGet(u, 'Phone');
        ref.eightByEightAgentId = (String) safeGet(u, 'Eightx8_Agent_ID__c');
        ref.isActive = (Boolean) safeGet(u, 'IsActive');
        return ref;
    }

    private static AccountRef projectAccountRef(Account a) {
        if (a == null) {
            return null;
        }
        AccountRef ref = new AccountRef();
        ref.accountId = a.Id;
        ref.name = a.Name;
        return ref;
    }

    private static NaicsRef projectNaics(Account a) {
        SObject related = a.getSObject('Business_NAICS_Code__r');
        if (related == null) {
            return null;
        }
        NaicsRef n = new NaicsRef();
        n.code = (String) related.get('NAICS_Code__c');
        n.description = (String) related.get('NAICS_Description__c');
        n.industryTitle = (String) related.get('Industry_Title__c');
        return n;
    }

    private static AddressProjection projectAddress(
        String street,
        String city,
        String stateCode,
        String postalCode,
        String countryCode,
        String county
    ) {
        if (
            String.isBlank(street) &&
            String.isBlank(city) &&
            String.isBlank(stateCode) &&
            String.isBlank(postalCode) &&
            String.isBlank(county)
        ) {
            return null;
        }
        AddressProjection a = new AddressProjection();
        a.street = street;
        a.city = city;
        a.state = stateCode;
        a.postalCode = postalCode;
        a.country = countryCode;
        a.county = county;
        return a;
    }
}
