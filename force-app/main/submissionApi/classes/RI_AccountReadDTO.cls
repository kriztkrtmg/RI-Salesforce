/**
 * @description Outbound projection of an Account for the REST mirror.
 *              Salesforce Ids are intentionally NOT exposed — externals
 *              only see Legacy_AccountId__c.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields')
public class RI_AccountReadDTO {
    public String accountId;
    public String name;
    public String type;
    public String firstName;
    public String lastName;
    public String email;
    public String phone;
    public String dateOfBirth;
    public String status;
    public String referralSource;
    public String paymentPreference;
    public String agency;
    public String branch;
    public String creationSource;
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

    public static RI_AccountReadDTO fromRecord(Account a) {
        RI_AccountReadDTO dto = new RI_AccountReadDTO();
        dto.accountId = a.Legacy_AccountId__c;
        dto.name = a.Name;
        // Derive 'individual' | 'commercial' from the business-block fields. Same heuristic
        // RI_SubmissionIngestService uses on the write side; keeps read/write symmetric.
        dto.type = isCommercialAccount(a) ? 'commercial' : 'individual';
        dto.firstName = a.VRNA__First_Name__c;
        dto.lastName = a.VRNA__Last_Name__c;
        dto.email = a.VRNA__Email__c;
        dto.phone = a.Phone;
        dto.dateOfBirth = a.VRNA__Birthdate__c == null ? null : String.valueOf(a.VRNA__Birthdate__c);
        dto.status = a.Customer_Status__c;
        dto.referralSource = a.VRNA__Referral_Source__c;
        dto.paymentPreference = a.VRAS__Payment_Preference__c;
        dto.agency = a.Agency__c;
        dto.branch = a.Branch__c;
        dto.creationSource = a.Creation_Source__c;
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

    private static Boolean isCommercialAccount(Account a) {
        return String.isNotBlank(a.VRNA__D_B_A__c) ||
            String.isNotBlank(a.VRNA__Federal_TaxID__c) ||
            String.isNotBlank(a.VRNA__Organization_Type__c);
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
