@IsTest
private class RI_CapApiValidator_TEST {
    @IsTest
    static void happyPathPersonalAutoPasses() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        Test.startTest();
        RI_CapApiValidator.validate(dto);
        Test.stopTest();
    }

    @IsTest
    static void missingAccountFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.account = null;
        Boolean threw = false;
        try {
            RI_CapApiValidator.validate(dto);
        } catch (RI_CapValidationException e) {
            threw = true;
            System.assert(e.getMessage().contains('account is required'), e.getMessage());
        }
        System.assertEquals(true, threw, 'expected missing account to fail');
    }

    @IsTest
    static void twoPrimaryContactsFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.contacts.add(RI_CapApi_TestData.buildContact('Sarah', 'R', true, 'spouse', 's@e.com', 'c-2'));
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('exactly one entry with isPrimary=true'), e.getMessage());
        }
    }

    @IsTest
    static void vehicleWithoutMatchingDriverFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.policies[0].vehicles[0].primaryDriverRef = 'CO-UNKNOWN';
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('does not match any driver.licenseNumber'), e.getMessage());
        }
    }

    @IsTest
    static void commercialWithoutBusinessFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-1', 'acct-1');
        dto.account.type = 'commercial';
        dto.business = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('business is required'), e.getMessage());
        }
    }

    @IsTest
    static void truckerRequiresDriversAndVehicles() {
        // schema v2: LOB code is now 'trucker', department is 'trucking'.
        // Trucking operational fields (dotNumber, mcNumber, etc.) moved to
        // `business`; LOB-level requirement is drivers + vehicles (same as auto).
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-t', 'acct-t');
        dto.policies[0].lineOfBusiness = 'trucker';
        dto.policies[0].department = 'trucking';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('drivers') || e.getMessage().contains('vehicles'), e.getMessage());
        }
    }

    @IsTest
    static void homeownersRequiresProperty() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-h', 'acct-h');
        dto.policies[0].lineOfBusiness = 'homeowners';
        dto.policies[0].department = 'personal';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('property'), e.getMessage());
        }
    }

    @IsTest
    static void workersCompHasNoLobSpecificRequirement() {
        // schema v2: WC class codes moved to policies[].classificationCodes[]
        // at the policy level (accepted on wire, no SObject today). The
        // validator no longer requires the block — caller can submit a
        // workers_compensation policy with no classificationCodes[] and the
        // validator passes. coverages[] is also optional on POST.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-w', 'acct-w');
        dto.policies[0].lineOfBusiness = 'workers_compensation';
        dto.policies[0].department = 'commercial';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        // Shouldn't throw — no LOB-specific requirement for WC.
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void umbrellaHasNoLobSpecificRequirement() {
        // schema v2: umbrella.underlyingPolicies[] retired. The underlying-
        // policy schedule is for the rater, not for CAP intake. Validator no
        // longer requires any LOB-specific block for umbrella.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-u', 'acct-u');
        dto.policies[0].lineOfBusiness = 'umbrella';
        dto.policies[0].department = 'commercial';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        // Shouldn't throw.
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void bopRequiresLocations() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-b', 'acct-b');
        dto.policies[0].lineOfBusiness = 'bop';
        dto.policies[0].department = 'commercial';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('locations'), e.getMessage());
        }
    }

    @IsTest
    static void lifeRequiresBeneficiaries() {
        // schema v2: lifeInsured block retired. The primary insured is carried
        // under contacts[] with role: "primary_insured"; the only LOB-specific
        // requirement that survived is beneficiaries[] (with percentage = 100).
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-l', 'acct-l');
        dto.policies[0].lineOfBusiness = 'life';
        dto.policies[0].department = 'benefits';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('beneficiaries'), e.getMessage());
        }
    }

    @IsTest
    static void homeownersUnderCommercialIsRejected() {
        // Cross-field rule: homeowners is a personal-department LOB.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-mismatch-1', 'acct-mismatch-1');
        dto.policies[0].lineOfBusiness = 'homeowners';
        dto.policies[0].department = 'commercial';
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected INCONSISTENT_FIELDS on homeowners + commercial');
        } catch (RI_CapValidationException ve) {
            Boolean foundCrossField = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.message.contains('lineOfBusiness=homeowners') && e.message.contains('department=commercial')) {
                    foundCrossField = true;
                }
            }
            System.assert(foundCrossField, 'expected cross-field error: ' + ve.getMessage());
        }
    }

    @IsTest
    static void truckerUnderPersonalIsRejected() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-mismatch-2', 'acct-mismatch-2');
        // schema v2: 'trucker' (LOB) is only valid under the 'trucking' department.
        dto.policies[0].lineOfBusiness = 'trucker';
        dto.policies[0].department = 'personal';
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected INCONSISTENT_FIELDS on trucker + personal');
        } catch (RI_CapValidationException ve) {
            Boolean foundCrossField = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.message.contains('lineOfBusiness=trucker') && e.message.contains('department=personal')) {
                    foundCrossField = true;
                }
            }
            System.assert(foundCrossField, 'expected cross-field error: ' + ve.getMessage());
        }
    }

    @IsTest
    static void unknownDepartmentIsRejected() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-mismatch-3', 'acct-mismatch-3');
        dto.policies[0].lineOfBusiness = 'personal_auto';
        dto.policies[0].department = 'enterprise';
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected unknown-department error');
        } catch (RI_CapValidationException ve) {
            Boolean foundUnknownDept = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.message.contains('department=enterprise') && e.message.contains('not a recognised department')) {
                    foundUnknownDept = true;
                }
            }
            System.assert(foundUnknownDept, 'expected unknown-department error: ' + ve.getMessage());
        }
    }

    @IsTest
    static void nullPayloadFails() {
        try {
            RI_CapApiValidator.validate(null);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('cannot be null'), e.getMessage());
        }
    }

    @IsTest
    static void commercialPassesWithBusiness() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-c2', 'acct-c2');
        dto.account.type = 'commercial';
        dto.business = new RI_CapDTO.BusinessDTO();
        dto.business.legalName = 'Acme';
        dto.business.entityType = 'llc';
        dto.business.primaryAddress = RI_CapApi_TestData.buildAddress();
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void commercialAccountAllowsMissingFirstAndLastName() {
        // For commercial accounts, business.legalName is the canonical Account
        // name; account.firstName / account.lastName are optional on the wire.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-c3', 'acct-c3');
        dto.account.type = 'commercial';
        dto.account.firstName = null;
        dto.account.lastName = null;
        dto.business = new RI_CapDTO.BusinessDTO();
        dto.business.legalName = 'Acme';
        dto.business.entityType = 'llc';
        dto.business.primaryAddress = RI_CapApi_TestData.buildAddress();
        // Should NOT throw — firstName/lastName are conditional on individual type.
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void individualAccountStillRequiresFirstAndLastName() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-i1', 'acct-i1');
        dto.account.firstName = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('account.firstName is required'), e.getMessage());
        }
    }

    @IsTest
    static void riskAddressIsOptional() {
        // riskAddress is no longer required at policy level — when omitted,
        // downstream rating falls back to account.physicalAddress.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-nra', 'acct-nra');
        dto.policies[0].riskAddress = null;
        // Should NOT throw.
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void missingPhysicalAddressFails() {
        // physicalAddress is now the required account-level address.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-npa', 'acct-npa');
        dto.account.physicalAddress = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected exception');
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('account.physicalAddress'), e.getMessage());
        }
    }

    // coverages is optional on POST — intake may not yet know the desired
    // coverage shopping list (selected/rated during downstream quoting).
    @IsTest
    static void missingCoveragesPasses() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-nc', 'acct-nc');
        dto.policies[0].coverages = null;
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void missingEffectiveDateFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ne', 'acct-ne');
        dto.policies[0].effectiveDate = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('effectiveDate'));
        }
    }

    // carrier/premium/billing are optional on POST — they are populated downstream
    // by quoting/binding workflows, not at intake. These tests pin the new contract:
    // omitting any of the three blocks must NOT raise a validation error.
    @IsTest
    static void missingCarrierPasses() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-mc', 'acct-mc');
        dto.policies[0].carrier = null;
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void missingPremiumPasses() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-mp', 'acct-mp');
        dto.policies[0].premium = null;
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void missingBillingPasses() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-mb', 'acct-mb');
        dto.policies[0].billing = null;
        RI_CapApiValidator.validate(dto);
    }

    // When a partial carrier block IS supplied, sub-field validation still fires.
    @IsTest
    static void partialCarrierStillValidatesSubFields() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-pc', 'acct-pc');
        dto.policies[0].carrier.name = null;
        dto.policies[0].carrier.code = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected sub-field validation to fire');
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('carrier.name'));
            System.assert(e.getMessage().contains('carrier.code'));
        }
    }

    @IsTest
    static void emptyPoliciesFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ep', 'acct-ep');
        dto.policies = new List<RI_CapPolicyDTO.PolicyDTO>();
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('policies[]'));
        }
    }

    @IsTest
    static void missingContactsFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ec', 'acct-ec');
        dto.contacts = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('contacts[]'));
        }
    }

    @IsTest
    static void missingSubmissionMetaFails() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ms', 'acct-ms');
        dto.submission = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('submission'));
        }
    }

    @IsTest
    static void missingAddressFieldsFail() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ma', 'acct-ma');
        // physicalAddress is the canonical required address at account level
        // (mailingAddress is now an optional back-compat fallback).
        dto.account.physicalAddress.street = null;
        dto.account.physicalAddress.city = null;
        dto.account.physicalAddress.state = null;
        dto.account.physicalAddress.postalCode = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException e) {
            System.assert(e.getMessage().contains('.street'));
        }
    }

    @IsTest
    static void sameAsMailingAddressSkipsValidation() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-sam', 'acct-sam');
        dto.account.billingAddress = new RI_CapDTO.Address();
        dto.account.billingAddress.sameAsMailing = true;
        // billingAddress has only sameAsMailing=true; should pass without required fields
        // (server resolves it against the canonical account address).
        RI_CapApiValidator.validate(dto);
    }

    // ==== Phase 3 + 4: structured errors and optional ids ====

    @IsTest
    static void omittingAccountIdNoLongerFails() {
        // Phase 4 (ADR-008): accountId is optional on input.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-noaid', 'placeholder');
        dto.account.accountId = null;
        // Should not throw — server generates accountId during ingest.
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void omittingPolicyIdNoLongerFails() {
        // Phase 4: policyId is optional too.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-nopid', 'acct-nopid');
        dto.policies[0].policyId = null;
        RI_CapApiValidator.validate(dto);
    }

    @IsTest
    static void missingCurrencyIsRequired() {
        // Phase 2: premium.currency is required.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-cur', 'acct-cur');
        dto.policies[0].premium.currencyIso = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected validation failure for missing currency');
        } catch (RI_CapValidationException ve) {
            Boolean foundCurrencyError = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.message.contains('currency')) {
                    foundCurrencyError = true;
                    System.assertEquals(RI_CapErrorCode.MISSING_REQUIRED_FIELD, e.code);
                }
            }
            System.assert(foundCurrencyError, 'should have a currency-specific error');
        }
    }

    @IsTest
    static void ssnOnBeneficiaryIsRejected() {
        // ADR-006 D3: ssn is rejected at the boundary, never persisted.
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ssn', 'acct-ssn');
        dto.policies[0].lineOfBusiness = 'life';
        dto.policies[0].department = 'benefits';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;

        RI_CapPolicyDTO.Beneficiary b = new RI_CapPolicyDTO.Beneficiary();
        b.firstName = 'Sarah';
        b.lastName = 'Richardson';
        b.relationship = 'spouse';
        b.percentage = 100;
        b.type = 'primary';
        b.ssn = '123-45-6789'; // forbidden
        dto.policies[0].beneficiaries = new List<RI_CapPolicyDTO.Beneficiary>{ b };

        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected SSN_NOT_ACCEPTED');
        } catch (RI_CapValidationException ve) {
            Boolean foundSsnError = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.code == RI_CapErrorCode.SSN_NOT_ACCEPTED) {
                    foundSsnError = true;
                    System.assert(e.message.contains('ssn'), e.message);
                }
            }
            System.assert(foundSsnError, 'should emit SSN_NOT_ACCEPTED');
        }
    }

    @IsTest
    static void multipleErrorsAreCollectedInOnePass() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-multi', 'acct-multi');
        // Trigger several violations at once
        dto.account.firstName = null;
        dto.account.lastName = null;
        dto.account.email = null;
        dto.policies[0].carrier = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false, 'expected multi-error response');
        } catch (RI_CapValidationException ve) {
            // The validator collects everything in one pass, not just the first.
            System.assert(
                ve.getValidationErrors().size() >= 3,
                'expected at least 3 collected errors, got ' + ve.getValidationErrors().size()
            );
        }
    }

    @IsTest
    static void everyErrorHasNonBlankCodeAndFieldPath() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-shape', 'acct-shape');
        dto.account.firstName = null;
        dto.policies[0].lineOfBusiness = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException ve) {
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                System.assert(String.isNotBlank(e.code), 'code blank: ' + e.message);
                System.assert(String.isNotBlank(e.message), 'message blank');
                System.assertNotEquals(null, e.fields, 'fields[] should never be null');
                if (e.message.contains('.firstName')) {
                    System.assert(
                        e.fields.size() > 0 && e.fields[0].contains('firstName'),
                        'expected fields[] to extract path: ' + JSON.serialize(e.fields)
                    );
                }
            }
        }
    }

    @IsTest
    static void lobMissingPropertyForHomeownersUsesLobBlockCode() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-ho', 'acct-ho');
        dto.policies[0].lineOfBusiness = 'homeowners';
        dto.policies[0].department = 'personal';
        dto.policies[0].drivers = null;
        dto.policies[0].vehicles = null;
        // intentionally no property
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException ve) {
            Boolean foundLobError = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.code == RI_CapErrorCode.MISSING_LOB_BLOCK && e.message.contains('property')) {
                    foundLobError = true;
                }
            }
            System.assert(foundLobError, 'expected MISSING_LOB_BLOCK for missing property on homeowners');
        }
    }

    @IsTest
    static void contactsArrayMissingUsesLobBlockCode() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-noc', 'acct-noc');
        dto.contacts = null;
        try {
            RI_CapApiValidator.validate(dto);
            System.assert(false);
        } catch (RI_CapValidationException ve) {
            Boolean foundIt = false;
            for (RI_CapValidationException.ValidationError e : ve.getValidationErrors()) {
                if (e.message.contains('contacts[]')) {
                    foundIt = true;
                    System.assertEquals(RI_CapErrorCode.MISSING_LOB_BLOCK, e.code);
                }
            }
            System.assert(foundIt);
        }
    }

    @IsTest
    static void nullDtoEmitsStructuredError() {
        try {
            RI_CapApiValidator.validate(null);
            System.assert(false);
        } catch (RI_CapValidationException ve) {
            System.assertEquals(1, ve.getValidationErrors().size());
            System.assertEquals(RI_CapErrorCode.MISSING_REQUIRED_FIELD, ve.getValidationErrors()[0].code);
        }
    }
}
