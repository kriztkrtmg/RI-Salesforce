/**
 * @description Outbound projection of an Account for the REST mirror.
 *              Salesforce Ids are intentionally NOT exposed — externals
 *              only see Legacy_AccountId__c. User Ids are projected as
 *              UserRef objects keyed on Username.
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
    public String firstName;
    public String lastName;
    public String email;
    public String phone;
    public String dateOfBirth;
    public String customerTier;
    public Boolean automatedInsuredCommunication;
    public Boolean vipAccount;
    public String dotNumber;
    public String mcNumber;
    public String referralSource;
    public String agency;
    public String branch;
    public String creationSource;
    public String recordType;
    public UserRef primaryProducer;
    public UserRef accountManager;
    public UserRef customerServiceRep;
    public UserRef owner;
    public UserRef createdBy;
    public AccountRef subProducer;
    public NaicsRef businessNaics;
    public BusinessProjection business;
    public AddressProjection mailingAddress;
    public AddressProjection billingAddress;
    public Datetime createdAt;
    public Datetime updatedAt;

    public class BusinessProjection {
        public String dba;
        public String fein;
        public String entityType;
    }

    public class AddressProjection {
        public String street;
        public String city;
        public String state;
        public String postalCode;
        public String country;
    }

    public class UserRef {
        public String username;
        public String fullName;
        public String email;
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

    public static RI_AccountReadDTO fromRecord(Account a) {
        RI_AccountReadDTO dto = new RI_AccountReadDTO();
        dto.accountId = a.Legacy_AccountId__c;
        dto.name = a.Name;
        dto.type = deriveType(a);
        dto.firstName = a.VRNA__First_Name__c;
        dto.lastName = a.VRNA__Last_Name__c;
        dto.email = a.VRNA__Email__c;
        dto.phone = a.Phone;
        dto.dateOfBirth = a.VRNA__Birthdate__c == null ? null : String.valueOf(a.VRNA__Birthdate__c);
        dto.customerTier = a.Customer_Tier__c;
        dto.automatedInsuredCommunication = a.Automated_Insured_Communication__c;
        dto.vipAccount = a.VIP_Account__c;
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

        if (
            String.isNotBlank(a.VRNA__D_B_A__c) ||
            String.isNotBlank(a.VRNA__Federal_TaxID__c) ||
            String.isNotBlank(a.VRNA__Organization_Type__c)
        ) {
            BusinessProjection biz = new BusinessProjection();
            biz.dba = a.VRNA__D_B_A__c;
            biz.fein = a.VRNA__Federal_TaxID__c;
            biz.entityType = a.VRNA__Organization_Type__c;
            dto.business = biz;
        }

        dto.mailingAddress = projectAddress(
            a.ShippingStreet,
            a.ShippingCity,
            a.ShippingStateCode,
            a.ShippingPostalCode,
            a.ShippingCountryCode
        );
        dto.billingAddress = projectAddress(
            a.BillingStreet,
            a.BillingCity,
            a.BillingStateCode,
            a.BillingPostalCode,
            a.BillingCountryCode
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
     */
    private static String deriveType(Account a) {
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

    private static UserRef projectUser(User u) {
        if (u == null) {
            return null;
        }
        UserRef ref = new UserRef();
        ref.username = u.Username;
        ref.fullName = u.Name;
        ref.email = u.Email;
        return ref;
    }

    private static AccountRef projectAccountRef(Account a) {
        if (a == null) {
            return null;
        }
        AccountRef ref = new AccountRef();
        ref.accountId = a.Legacy_AccountId__c;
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
        String countryCode
    ) {
        if (String.isBlank(street) && String.isBlank(city) && String.isBlank(stateCode) && String.isBlank(postalCode)) {
            return null;
        }
        AddressProjection a = new AddressProjection();
        a.street = street;
        a.city = city;
        a.state = stateCode;
        a.postalCode = postalCode;
        a.country = countryCode;
        return a;
    }
}
