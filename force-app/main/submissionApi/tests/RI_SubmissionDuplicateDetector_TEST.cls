@IsTest
private class RI_SubmissionDuplicateDetector_TEST {
    @TestSetup
    static void setup() {
        RI_SubmissionApi_TestData.adminUser();
    }

    // -------- isEnabled() ---------------------------------------------------

    @IsTest
    static void isEnabledDefaultsToTrueWhenNoSetting() {
        // No org-default record exists in test setup.
        System.assertEquals(true, RI_SubmissionDuplicateDetector.isEnabled());
    }

    @IsTest
    static void isEnabledRespectsOrgDefaultFalse() {
        RI_Submission_Settings__c s = new RI_Submission_Settings__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            DedupeEnabled__c = false
        );
        insert s;
        System.assertEquals(false, RI_SubmissionDuplicateDetector.isEnabled());
    }

    @IsTest
    static void isEnabledRespectsOrgDefaultTrue() {
        RI_Submission_Settings__c s = new RI_Submission_Settings__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            DedupeEnabled__c = true
        );
        insert s;
        System.assertEquals(true, RI_SubmissionDuplicateDetector.isEnabled());
    }

    // -------- assertNoSameEnvelopeDuplicates: contacts ----------------------

    @IsTest
    static void detectsDuplicateContactEmails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d1', 'acc-d1');
        dto.contacts.add(
            RI_SubmissionApi_TestData.buildContact('James', 'Richardson', false, 'spouse', 'james@example.com', 'c-2')
        );
        try {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
            System.assert(false, 'expected DUPLICATE_IN_REQUEST');
        } catch (RI_SubmissionValidationException ve) {
            List<RI_SubmissionValidationException.ValidationError> errors = ve.getValidationErrors();
            System.assertEquals(1, errors.size());
            System.assertEquals(RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST, errors[0].code);
            System.assert(errors[0].message.contains('email'), errors[0].message);
            System.assertEquals(2, errors[0].fields.size(), 'should reference both conflicting paths');
        }
    }

    @IsTest
    static void contactEmailMatchIsCaseInsensitive() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d2', 'acc-d2');
        dto.contacts.add(
            RI_SubmissionApi_TestData.buildContact('Jim', 'Richardson', false, 'spouse', 'JAMES@EXAMPLE.COM', 'c-2')
        );
        try {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
            System.assert(false, 'case-different email should still match');
        } catch (RI_SubmissionValidationException ve) {
            System.assertEquals(RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST, ve.getValidationErrors()[0].code);
        }
    }

    @IsTest
    static void blankEmailContactsDoNotTriggerDuplicate() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d3', 'acc-d3');
        RI_SubmissionDTO.ContactDTO c2 = RI_SubmissionApi_TestData.buildContact(
            'Sarah',
            'Richardson',
            false,
            'spouse',
            null,
            'c-2'
        );
        dto.contacts.add(c2);
        // Should not throw — blank email never matches anything.
        RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
    }

    // -------- assertNoSameEnvelopeDuplicates: vehicles ----------------------

    @IsTest
    static void detectsDuplicateVehicleVins() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d4', 'acc-d4');
        RI_SubmissionPolicyDTO.Vehicle v2 = new RI_SubmissionPolicyDTO.Vehicle();
        v2.vehicleId = 'veh-2';
        v2.vin = '1HGCV1F34LA000001'; // same VIN as veh-1
        v2.year = 2024;
        v2.make = 'Honda';
        v2.model = 'Accord';
        v2.usage = 'pleasure';
        v2.ownershipType = 'owned';
        v2.primaryDriverRef = 'CO-1234567890';
        dto.policies[0].vehicles.add(v2);
        try {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
            System.assert(false, 'expected DUPLICATE_IN_REQUEST for same VIN');
        } catch (RI_SubmissionValidationException ve) {
            List<RI_SubmissionValidationException.ValidationError> errors = ve.getValidationErrors();
            System.assertEquals(1, errors.size());
            System.assertEquals(RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST, errors[0].code);
            System.assert(errors[0].message.contains('vin'), errors[0].message);
        }
    }

    @IsTest
    static void vinMatchIsCaseInsensitive() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d5', 'acc-d5');
        RI_SubmissionPolicyDTO.Vehicle v2 = new RI_SubmissionPolicyDTO.Vehicle();
        v2.vehicleId = 'veh-2';
        v2.vin = '1hgcv1f34la000001'; // lowercase variant of original
        v2.year = 2024;
        v2.make = 'Honda';
        v2.model = 'Accord';
        v2.usage = 'pleasure';
        v2.ownershipType = 'owned';
        v2.primaryDriverRef = 'CO-1234567890';
        dto.policies[0].vehicles.add(v2);
        try {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
            System.assert(false, 'case-different VIN should still match');
        } catch (RI_SubmissionValidationException ve) {
            System.assertEquals(RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST, ve.getValidationErrors()[0].code);
        }
    }

    // -------- assertNoSameEnvelopeDuplicates: drivers -----------------------

    @IsTest
    static void detectsDuplicateDriverLicenses() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d6', 'acc-d6');
        RI_SubmissionPolicyDTO.Driver d2 = new RI_SubmissionPolicyDTO.Driver();
        d2.driverId = 'drv-2';
        d2.firstName = 'Jim';
        d2.lastName = 'Richardson';
        d2.dateOfBirth = '1985-06-15';
        d2.licenseNumber = 'CO-1234567890'; // same license + state as drv-1
        d2.licenseState = 'CO';
        d2.isPrimary = false;
        d2.relationship = 'spouse';
        dto.policies[0].drivers.add(d2);
        try {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
            System.assert(false, 'expected DUPLICATE_IN_REQUEST for same license+state');
        } catch (RI_SubmissionValidationException ve) {
            System.assertEquals(RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST, ve.getValidationErrors()[0].code);
        }
    }

    @IsTest
    static void sameLicenseDifferentStateIsNotDuplicate() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d7', 'acc-d7');
        RI_SubmissionPolicyDTO.Driver d2 = new RI_SubmissionPolicyDTO.Driver();
        d2.driverId = 'drv-2';
        d2.firstName = 'Jim';
        d2.lastName = 'Richardson';
        d2.dateOfBirth = '1985-06-15';
        d2.licenseNumber = 'CO-1234567890';
        d2.licenseState = 'TX'; // different state
        d2.isPrimary = false;
        d2.relationship = 'spouse';
        dto.policies[0].drivers.add(d2);
        // Should not throw — license + state composite differs.
        RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
    }

    @IsTest
    static void multipleDuplicatesAcrossEntitiesAreAllReported() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-d8', 'acc-d8');
        // duplicate contact
        dto.contacts.add(
            RI_SubmissionApi_TestData.buildContact('Other', 'Person', false, 'spouse', 'james@example.com', 'c-2')
        );
        // duplicate vehicle
        RI_SubmissionPolicyDTO.Vehicle v2 = new RI_SubmissionPolicyDTO.Vehicle();
        v2.vehicleId = 'veh-2';
        v2.vin = '1HGCV1F34LA000001';
        v2.year = 2024;
        v2.make = 'Honda';
        v2.model = 'Accord';
        v2.usage = 'pleasure';
        v2.ownershipType = 'owned';
        v2.primaryDriverRef = 'CO-1234567890';
        dto.policies[0].vehicles.add(v2);
        try {
            RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
            System.assert(false, 'expected multi-error response');
        } catch (RI_SubmissionValidationException ve) {
            System.assertEquals(2, ve.getValidationErrors().size(), 'should collect both errors in one pass');
        }
    }

    @IsTest
    static void cleanEnvelopeReturnsWithoutThrowing() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-clean', 'acc-clean');
        Test.startTest();
        RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(dto);
        Test.stopTest();
    }

    @IsTest
    static void nullDtoIsSafe() {
        RI_SubmissionDuplicateDetector.assertNoSameEnvelopeDuplicates(null);
    }

    // -------- matchAccountByNaturalKey --------------------------------------

    @IsTest
    static void matchesAccountByEmailAndPhone() {
        Account existing = new Account(
            Name = 'James Richardson',
            Legacy_AccountId__c = 'acc-existing-1',
            VRNA__Email__c = 'natural@example.com',
            Phone = '5559998888',
            Creation_Source__c = 'Wholesale'
        );
        insert existing;

        RI_SubmissionDTO.AccountDTO a = new RI_SubmissionDTO.AccountDTO();
        a.email = 'natural@example.com';
        a.phone = '5559998888';

        Account match = RI_SubmissionDuplicateDetector.matchAccountByNaturalKey(a);
        System.assertNotEquals(null, match, 'should find match by email+phone');
        System.assertEquals('acc-existing-1', match.Legacy_AccountId__c);
    }

    @IsTest
    static void noMatchWhenEmailDiffers() {
        Account existing = new Account(
            Name = 'Test',
            Legacy_AccountId__c = 'acc-existing-2',
            VRNA__Email__c = 'real@example.com',
            Phone = '5551112222',
            Creation_Source__c = 'Wholesale'
        );
        insert existing;
        RI_SubmissionDTO.AccountDTO a = new RI_SubmissionDTO.AccountDTO();
        a.email = 'different@example.com';
        a.phone = '5551112222';
        Account match = RI_SubmissionDuplicateDetector.matchAccountByNaturalKey(a);
        System.assertEquals(null, match);
    }

    @IsTest
    static void noMatchWhenEitherFieldBlank() {
        RI_SubmissionDTO.AccountDTO noEmail = new RI_SubmissionDTO.AccountDTO();
        noEmail.phone = '5550001111';
        System.assertEquals(null, RI_SubmissionDuplicateDetector.matchAccountByNaturalKey(noEmail));

        RI_SubmissionDTO.AccountDTO noPhone = new RI_SubmissionDTO.AccountDTO();
        noPhone.email = 'foo@example.com';
        System.assertEquals(null, RI_SubmissionDuplicateDetector.matchAccountByNaturalKey(noPhone));

        System.assertEquals(null, RI_SubmissionDuplicateDetector.matchAccountByNaturalKey(null));
    }

    // -------- DuplicateSummary value type -----------------------------------

    @IsTest
    static void duplicateSummarySerializesToJson() {
        RI_SubmissionDuplicateDetector.DuplicateSummary s = new RI_SubmissionDuplicateDetector.DuplicateSummary();
        s.account = new RI_SubmissionDuplicateDetector.ObjectMatchOutcome('acct-1', 'created', 'generated');
        s.contacts.add(new RI_SubmissionDuplicateDetector.ObjectMatchOutcome('ctc-1', 'reused', 'contactId'));
        String json = JSON.serialize(s);
        System.assert(json.contains('"outcome":"created"'), json);
        System.assert(json.contains('"matchedBy":"contactId"'), json);
        System.assert(json.contains('"externalId":"acct-1"'), json);
    }
}
