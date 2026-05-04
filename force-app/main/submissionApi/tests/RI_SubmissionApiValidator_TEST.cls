@IsTest
private class RI_SubmissionApiValidator_TEST {
    @IsTest
    static void happyPathPersonalAutoPasses() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        Test.startTest();
        RI_SubmissionApiValidator.validate(dto);
        Test.stopTest();
    }

    @IsTest
    static void missingAccountFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.account = null;
        Boolean threw = false;
        try {
            RI_SubmissionApiValidator.validate(dto);
        } catch (RI_MissingParamException e) {
            threw = true;
            System.assert(e.getMessage().contains('account is required'), e.getMessage());
        }
        System.assertEquals(true, threw, 'expected missing account to fail');
    }

    @IsTest
    static void twoPrimaryContactsFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.contacts.add(RI_SubmissionApi_TestData.buildContact('Sarah', 'R', true, 'spouse', 's@e.com', 'c-2'));
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('exactly one entry with isPrimary=true'), e.getMessage());
        }
    }

    @IsTest
    static void vehicleWithoutMatchingDriverFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.policies[0].vehicles[0].primaryDriverRef = 'CO-UNKNOWN';
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('does not match any driver.licenseNumber'), e.getMessage());
        }
    }

    @IsTest
    static void commercialWithoutBusinessFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.account.type = 'commercial';
        dto.business = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('business is required'), e.getMessage());
        }
    }

    @IsTest
    static void httpCallbackRequired() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.callback = new RI_SubmissionDTO.Callback();
        dto.callback.url = 'http://insecure.example.com';
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false, 'expected HTTPS enforcement');
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('HTTPS'), e.getMessage());
        }
    }

    @IsTest
    static void truckingRequiresDot() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-t', 'acct-t');
        dto.policies[0].lineOfBusiness = 'trucking';
        dto.policies[0].department = 'commercial';
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('truckingOperations'), e.getMessage());
        }
    }

    @IsTest
    static void homeownersRequiresProperty() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-h', 'acct-h');
        dto.policies[0].lineOfBusiness = 'homeowners';
        dto.policies[0].department = 'personal';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('property'), e.getMessage());
        }
    }

    @IsTest
    static void workersCompRequiresClassificationCodes() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-w', 'acct-w');
        dto.policies[0].lineOfBusiness = 'workers_compensation';
        dto.policies[0].department = 'commercial';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('classificationCodes'), e.getMessage());
        }
    }

    @IsTest
    static void umbrellaRequiresUnderlyingPolicies() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-u', 'acct-u');
        dto.policies[0].lineOfBusiness = 'umbrella';
        dto.policies[0].department = 'commercial';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('underlyingPolicies'), e.getMessage());
        }
    }

    @IsTest
    static void bopRequiresLocations() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-b', 'acct-b');
        dto.policies[0].lineOfBusiness = 'bop';
        dto.policies[0].department = 'commercial';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('locations'), e.getMessage());
        }
    }

    @IsTest
    static void lifeRequiresLifeInsured() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-l', 'acct-l');
        dto.policies[0].lineOfBusiness = 'life';
        dto.policies[0].department = 'personal';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('lifeInsured'), e.getMessage());
        }
    }

    @IsTest
    static void nullPayloadFails() {
        try {
            RI_SubmissionApiValidator.validate(null);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('cannot be null'), e.getMessage());
        }
    }

    @IsTest
    static void validCallbackPasses() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-cb', 'acct-cb');
        dto.callback = new RI_SubmissionDTO.Callback();
        dto.callback.url = 'https://example.com/hook';
        dto.callback.secret = 'abc';
        dto.callback.headers = new Map<String, String>{ 'X-Custom' => 'v' };
        RI_SubmissionApiValidator.validate(dto);
    }

    @IsTest
    static void commercialPassesWithBusiness() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-c2', 'acct-c2');
        dto.account.type = 'commercial';
        dto.business = new RI_SubmissionDTO.BusinessDTO();
        dto.business.legalName = 'Acme';
        dto.business.entityType = 'llc';
        dto.business.primaryAddress = RI_SubmissionApi_TestData.buildAddress();
        RI_SubmissionApiValidator.validate(dto);
    }

    @IsTest
    static void missingCoveragesFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-nc', 'acct-nc');
        dto.policies[0].coverages = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('coverages'));
        }
    }

    @IsTest
    static void missingEffectiveDateFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-ne', 'acct-ne');
        dto.policies[0].effectiveDate = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('effectiveDate'));
        }
    }

    @IsTest
    static void missingCarrierFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-mc', 'acct-mc');
        dto.policies[0].carrier = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('carrier'));
        }
    }

    @IsTest
    static void missingPremiumFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-mp', 'acct-mp');
        dto.policies[0].premium = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('premium'));
        }
    }

    @IsTest
    static void missingBillingFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-mb', 'acct-mb');
        dto.policies[0].billing = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('billing'));
        }
    }

    @IsTest
    static void emptyPoliciesFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-ep', 'acct-ep');
        dto.policies = new List<RI_SubmissionPolicyDTO.PolicyDTO>();
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('policies[]'));
        }
    }

    @IsTest
    static void missingContactsFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-ec', 'acct-ec');
        dto.contacts = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('contacts[]'));
        }
    }

    @IsTest
    static void missingSubmissionMetaFails() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-ms', 'acct-ms');
        dto.submission = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('submission'));
        }
    }

    @IsTest
    static void missingAddressFieldsFail() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-ma', 'acct-ma');
        dto.account.mailingAddress.street = null;
        dto.account.mailingAddress.city = null;
        dto.account.mailingAddress.state = null;
        dto.account.mailingAddress.postalCode = null;
        try {
            RI_SubmissionApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('.street'));
        }
    }

    @IsTest
    static void sameAsMailingAddressSkipsValidation() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-sam', 'acct-sam');
        dto.account.billingAddress = new RI_SubmissionDTO.Address();
        dto.account.billingAddress.sameAsMailing = true;
        // billingAddress has only sameAsMailing=true; should pass without required fields.
        RI_SubmissionApiValidator.validate(dto);
    }
}
