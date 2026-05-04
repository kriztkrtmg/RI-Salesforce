/**
 * @description Builds the minimal DTO structures used by Submission API tests.
 */
@IsTest
public class RI_SubmissionApi_TestData {
    /**
     * @description Returns a System Admin user with RNG_Bypass_Validations so tests
     *              can skip the many validation rules on VRNA__Policy__c and similar.
     */
    public static User adminUser() {
        List<User> existing = [
            SELECT Id
            FROM User
            WHERE Username = 'submissionApiAdmin@renegadeinsurance.com.test'
            LIMIT 1
        ];
        if (!existing.isEmpty()) {
            return existing[0];
        }
        Profile sysAdmin = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User u = new User(
            Username = 'submissionApiAdmin@renegadeinsurance.com.test',
            Email = 'submissionApiAdmin@renegadeinsurance.com',
            LastName = 'SubAPI',
            Alias = 'subapi',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = sysAdmin.Id
        );
        insert u;
        List<PermissionSet> sets = [
            SELECT Id
            FROM PermissionSet
            WHERE Name IN ('RNG_Bypass_Validations', 'RNG_System_Admin_Additional_Permissions')
        ];
        List<PermissionSetAssignment> psa = new List<PermissionSetAssignment>();
        for (PermissionSet ps : sets) {
            psa.add(new PermissionSetAssignment(PermissionSetId = ps.Id, AssigneeId = u.Id));
        }
        if (!psa.isEmpty()) {
            Database.insert(psa, false);
        }
        return u;
    }

    public static RI_SubmissionDTO buildPersonalAutoSubmission(String submissionId, String legacyAccountId) {
        RI_SubmissionDTO dto = new RI_SubmissionDTO();

        dto.submission = new RI_SubmissionDTO.Submission();
        dto.submission.submissionId = submissionId;
        dto.submission.source = 'agency_height';
        dto.submission.agentCode = 'AGT-001';

        dto.account = new RI_SubmissionDTO.AccountDTO();
        dto.account.legacyAccountId = legacyAccountId;
        dto.account.type = 'individual';
        dto.account.firstName = 'James';
        dto.account.lastName = 'Richardson';
        dto.account.email = 'james@example.com';
        dto.account.phone = '5551234567';
        dto.account.mailingAddress = buildAddress();

        dto.contacts = new List<RI_SubmissionDTO.ContactDTO>{
            buildContact('James', 'Richardson', true, 'primary_insured', 'james@example.com', 'c-1')
        };

        dto.policies = new List<RI_SubmissionPolicyDTO.PolicyDTO>{ buildPersonalAutoPolicy(legacyAccountId) };
        return dto;
    }

    public static RI_SubmissionDTO.ContactDTO buildContact(
        String first,
        String last,
        Boolean isPrimary,
        String role,
        String email,
        String legacyId
    ) {
        RI_SubmissionDTO.ContactDTO c = new RI_SubmissionDTO.ContactDTO();
        c.legacyContactId = legacyId;
        c.firstName = first;
        c.lastName = last;
        c.email = email;
        c.isPrimary = isPrimary;
        c.role = role;
        c.consent = new RI_SubmissionDTO.Consent();
        c.consent.allowTexting = true;
        c.consent.allowEmail = true;
        c.consent.allowVoice = false;
        return c;
    }

    public static RI_SubmissionDTO.Address buildAddress() {
        RI_SubmissionDTO.Address a = new RI_SubmissionDTO.Address();
        a.street = '742 Evergreen Terrace';
        a.city = 'Denver';
        // country omitted to avoid DCL restricted picklist issues in tests
        a.state = 'CO';
        a.postalCode = '80202';
        return a;
    }

    public static RI_SubmissionPolicyDTO.PolicyDTO buildPersonalAutoPolicy(String legacyAccountId) {
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        p.legacyPolicyId = 'pol-' + legacyAccountId + '-pa';
        p.lineOfBusiness = 'personal_auto';
        p.department = 'personal';
        p.effectiveDate = '2026-04-15';
        p.expirationDate = '2027-04-15';
        p.riskAddress = buildAddress();

        p.carrier = new RI_SubmissionPolicyDTO.Carrier();
        p.carrier.name = 'Progressive';
        p.carrier.code = 'PROG';

        p.premium = new RI_SubmissionPolicyDTO.Premium();
        p.premium.annual = 2450.00;
        p.premium.currencyIso = 'USD';

        p.billing = new RI_SubmissionPolicyDTO.Billing();
        p.billing.frequency = 'monthly';
        p.billing.type = 'direct_bill';

        RI_SubmissionPolicyDTO.Driver d = new RI_SubmissionPolicyDTO.Driver();
        d.legacyDriverId = 'drv-1';
        d.firstName = 'James';
        d.lastName = 'Richardson';
        d.dateOfBirth = '1985-06-15';
        d.licenseNumber = 'CO-1234567890';
        d.licenseState = 'CO';
        d.isPrimary = true;
        d.relationship = 'insured';
        p.drivers = new List<RI_SubmissionPolicyDTO.Driver>{ d };

        RI_SubmissionPolicyDTO.Vehicle v = new RI_SubmissionPolicyDTO.Vehicle();
        v.legacyVehicleId = 'veh-1';
        v.vin = '1HGCV1F34LA000001';
        v.year = 2024;
        v.make = 'Honda';
        v.model = 'Accord';
        v.usage = 'pleasure';
        v.ownershipType = 'owned';
        v.primaryDriverRef = 'CO-1234567890';
        p.vehicles = new List<RI_SubmissionPolicyDTO.Vehicle>{ v };

        RI_SubmissionPolicyDTO.Coverage cov = new RI_SubmissionPolicyDTO.Coverage();
        cov.type = 'bodily_injury_liability';
        cov.perPersonLimit = 100000;
        cov.perOccurrenceLimit = 300000;
        p.coverages = new List<RI_SubmissionPolicyDTO.Coverage>{ cov };

        return p;
    }
}
