/**
 * @description Top-level DTO mirror of the Renegade policy-submission JSON schema v1.
 *              Deserialised with `JSON.deserialize(body, RI_CapDTO.class)`.
 *              Policy sub-types live in RI_CapPolicyDTO.
 *
 *              Identity fields (`accountId`, `contactId`, etc.) are present here
 *              for backwards JSON parse compat only. The server owns identity:
 *              `RI_CapIngestService.prepareExternalIds` always overwrites these
 *              with server-generated values. Caller-supplied IDs are silently
 *              discarded. GET responses surface the Salesforce 18-char Id.
 */
@SuppressWarnings('PMD.TooManyFields, PMD.ExcessivePublicCount, PMD.FieldNamingConventions')
public class RI_CapDTO {
    public Submission submission;
    public AccountDTO account;
    public BusinessDTO business;
    public List<ContactDTO> contacts;
    public List<RI_CapPolicyDTO.PolicyDTO> policies;

    public class Submission {
        public String submissionId;
        public String source;
        public String agentCode;
        public String channel;
        public String submittedAt;
        public String remarks;
    }

    public class AccountDTO {
        public String accountId;
        public String type;
        public String firstName;
        public String middleName;
        public String lastName;
        public String email;
        public String phone;
        public String dateOfBirth;
        public String agency;
        public String branch;
        public String referralSource;
        public String status; // 'active' | 'inactive' (CAP request)
        public String paymentPreference; // e.g. 'ach_eft', 'credit_card' — request only
        public Address mailingAddress;
        public Address physicalAddress;
        public Address billingAddress;
    }

    public class BusinessDTO {
        public String legalName;
        public String dba;
        public String entityType;
        public String fein;
        public Integer yearsInBusiness;
        public Decimal annualRevenue;
        public Integer fullTimeEmployees;
        public Integer partTimeEmployees;
        public String industryCode;
        public String industryDescription;
        public String website;
        public Address primaryAddress;
    }

    public class ContactDTO {
        public String contactId;
        public String firstName;
        public String middleName;
        public String lastName;
        public String email;
        public Boolean isPrimary;
        public String role;
        public String phone;
        public String mobilePhone;
        public String dateOfBirth;
        public String gender;
        public String maritalStatus;
        public String occupation;
        public Consent consent;
        public Address mailingAddress;
    }

    public class Consent {
        public Boolean allowTexting;
        public Boolean allowEmail;
        public Boolean allowVoice;
    }

    public class Address {
        public String street;
        public String city;
        public String state;
        public String postalCode;
        public String country;
        public Boolean sameAsMailing;
        public Boolean sameAsAccount;
        public Boolean sameAsRiskAddress;
    }
}
