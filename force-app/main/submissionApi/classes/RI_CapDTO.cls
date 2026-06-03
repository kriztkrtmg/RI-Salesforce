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
    public Map<String, Object> underwriting;

    public class Submission {
        // DEPRECATED: submissionId is removed from the public API contract in
        // schema v2 — server owns Submission__c.Id. Kept here only so legacy
        // callers/tests still deserialize cleanly. Will be removed in Phase 3
        // alongside the ingest service rewrite.
        public String submissionId;
        // Caller-supplied submission correlation id. Persisted onto every
        // child RI_Submission_Policy_Status__c row (External_Submission_Id__c)
        // and echoed in outbound status callbacks so the caller can reconcile
        // against its own ledger. NOT a Salesforce primary key.
        public String xSubmissionId;
        public String source;
        public String agentCode;
        public String channel;
        public String submittedAt;
        public String remarks;
        // schema v2: callback target moved into the submission block so the
        // whole webhook config travels with submission metadata.
        public String callbackUrl;
    }

    public class AccountDTO {
        public String accountId;
        public String type;
        public String firstName;
        public String middleName;
        public String lastName;
        public String email;
        public String phone;
        public String mobilePhone; // → Account.VRNA__Cell_Phone__c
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
        // GL-absorbed (formerly inside policies[].generalLiability)
        public Integer squareFootage;
        public String operationsDescription;
        public Integer priorLosses5yr;
        // Trucking-absorbed (formerly inside policies[].truckingOperations)
        public String dotNumber;
        public String mcNumber;
        public String operationType; // for_hire / private_carrier / both
        public String radiusOfOperation; // local / intermediate / long_haul
        public Integer annualMileage;
        public Boolean hazmtCertified; // CAP-canonical spelling per ADR-006 D4
        public Integer numPowerUnits;
        public Integer numTrailers;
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
        public String county; // optional — only the mailing address county is currently persisted (Account.Mailing_County__c)
        public Boolean sameAsMailing;
        public Boolean sameAsAccount;
        public Boolean sameAsRiskAddress;
    }
}
