/**
 * @description Validates an RI_SubmissionDTO payload against the Submission API schema.
 *              Throws RI_MissingParamException with a joined list of every offending field
 *              in one pass, following the convention used by RI_WholesaleValidator.
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.StdCyclomaticComplexity, PMD.NcssMethodCount, PMD.CognitiveComplexity')
public class RI_SubmissionApiValidator {
    private static final Set<String> COMMERCIAL_LOBS = new Set<String>{
        'commercial_auto',
        'bop',
        'general_liability',
        'commercial_property',
        'workers_compensation',
        'umbrella',
        'trucking'
    };

    /**
     * @description Validates the entire submission envelope.
     */
    public static void validate(RI_SubmissionDTO dto) {
        if (dto == null) {
            throw new RI_MissingParamException('Submission payload cannot be null');
        }
        List<String> errors = new List<String>();
        validateSubmissionBlock(dto.submission, errors);
        validateAccount(dto.account, errors);
        validateContacts(dto.contacts, errors);
        if (dto.account != null && dto.account.type == 'commercial') {
            validateBusiness(dto.business, errors);
        }
        validatePolicies(dto.policies, errors);
        validateCallback(dto.callback, errors);

        if (!errors.isEmpty()) {
            throw new RI_MissingParamException('Submission validation failed: ' + String.join(errors, '; '));
        }
    }

    private static void validateSubmissionBlock(RI_SubmissionDTO.Submission sub, List<String> errors) {
        if (sub == null) {
            errors.add('submission is required');
            return;
        }
        if (String.isBlank(sub.source)) {
            errors.add('submission.source is required');
        }
        if (String.isBlank(sub.agentCode)) {
            errors.add('submission.agentCode is required');
        }
    }

    private static void validateAccount(RI_SubmissionDTO.AccountDTO acc, List<String> errors) {
        if (acc == null) {
            errors.add('account is required');
            return;
        }
        if (String.isBlank(acc.legacyAccountId)) {
            errors.add('account.legacyAccountId is required');
        }
        if (String.isBlank(acc.type)) {
            errors.add('account.type is required');
        }
        if (String.isBlank(acc.firstName)) {
            errors.add('account.firstName is required');
        }
        if (String.isBlank(acc.lastName)) {
            errors.add('account.lastName is required');
        }
        if (String.isBlank(acc.email)) {
            errors.add('account.email is required');
        }
        if (String.isBlank(acc.phone)) {
            errors.add('account.phone is required');
        }
        validateAddress(acc.mailingAddress, 'account.mailingAddress', errors, true);
    }

    private static void validateContacts(List<RI_SubmissionDTO.ContactDTO> contacts, List<String> errors) {
        if (contacts == null || contacts.isEmpty()) {
            errors.add('contacts[] is required with at least one entry');
            return;
        }
        Integer primaryCount = 0;
        for (Integer i = 0; i < contacts.size(); i++) {
            RI_SubmissionDTO.ContactDTO c = contacts[i];
            String prefix = 'contacts[' + i + ']';
            if (c == null) {
                errors.add(prefix + ' is null');
                continue;
            }
            if (String.isBlank(c.firstName)) {
                errors.add(prefix + '.firstName is required');
            }
            if (String.isBlank(c.lastName)) {
                errors.add(prefix + '.lastName is required');
            }
            if (c.isPrimary == null) {
                errors.add(prefix + '.isPrimary is required');
            } else if (c.isPrimary) {
                primaryCount++;
                if (String.isBlank(c.email)) {
                    errors.add(prefix + '.email is required for the primary contact');
                }
            }
            if (String.isBlank(c.role)) {
                errors.add(prefix + '.role is required');
            }
        }
        if (primaryCount != 1) {
            errors.add('contacts[] must contain exactly one entry with isPrimary=true (found ' + primaryCount + ')');
        }
    }

    private static void validateBusiness(RI_SubmissionDTO.BusinessDTO biz, List<String> errors) {
        if (biz == null) {
            errors.add('business is required when account.type=commercial');
            return;
        }
        if (String.isBlank(biz.legalName)) {
            errors.add('business.legalName is required');
        }
        if (String.isBlank(biz.entityType)) {
            errors.add('business.entityType is required');
        }
        validateAddress(biz.primaryAddress, 'business.primaryAddress', errors, true);
    }

    private static void validatePolicies(List<RI_SubmissionPolicyDTO.PolicyDTO> policies, List<String> errors) {
        if (policies == null || policies.isEmpty()) {
            errors.add('policies[] is required with at least one entry');
            return;
        }
        for (Integer i = 0; i < policies.size(); i++) {
            validatePolicy(policies[i], 'policies[' + i + ']', errors);
        }
    }

    private static void validatePolicy(RI_SubmissionPolicyDTO.PolicyDTO p, String prefix, List<String> errors) {
        if (p == null) {
            errors.add(prefix + ' is null');
            return;
        }
        if (String.isBlank(p.legacyPolicyId)) {
            errors.add(prefix + '.legacyPolicyId is required');
        }
        if (String.isBlank(p.lineOfBusiness)) {
            errors.add(prefix + '.lineOfBusiness is required');
        }
        if (String.isBlank(p.department)) {
            errors.add(prefix + '.department is required');
        }
        if (String.isBlank(p.effectiveDate)) {
            errors.add(prefix + '.effectiveDate is required');
        }
        validateAddress(p.riskAddress, prefix + '.riskAddress', errors, true);
        validateCarrier(p.carrier, prefix + '.carrier', errors);
        validatePremium(p.premium, prefix + '.premium', errors);
        validateBilling(p.billing, prefix + '.billing', errors);
        if (p.coverages == null || p.coverages.isEmpty()) {
            errors.add(prefix + '.coverages[] must have at least one entry');
        }

        validateLobSpecific(p, prefix, errors);
    }

    private static void validateLobSpecific(RI_SubmissionPolicyDTO.PolicyDTO p, String prefix, List<String> errors) {
        String lob = p.lineOfBusiness == null ? '' : p.lineOfBusiness.toLowerCase();
        switch on lob {
            when 'personal_auto', 'commercial_auto' {
                requireDriversAndVehicles(p, prefix, errors);
            }
            when 'trucking' {
                requireDriversAndVehicles(p, prefix, errors);
                if (p.truckingOperations == null) {
                    errors.add(prefix + '.truckingOperations is required for trucking');
                } else if (String.isBlank(p.truckingOperations.dotNumber)) {
                    errors.add(prefix + '.truckingOperations.dotNumber is required');
                }
            }
            when 'homeowners' {
                if (p.property == null) {
                    errors.add(prefix + '.property is required for homeowners');
                }
            }
            when 'life' {
                if (p.lifeInsured == null) {
                    errors.add(prefix + '.lifeInsured is required for life');
                }
                validateBeneficiaries(p.beneficiaries, prefix + '.beneficiaries', errors);
            }
            when 'workers_compensation' {
                if (
                    p.workersComp == null ||
                    p.workersComp.classificationCodes == null ||
                    p.workersComp.classificationCodes.isEmpty()
                ) {
                    errors.add(prefix + '.workersComp.classificationCodes[] must have at least one entry');
                }
            }
            when 'umbrella' {
                if (
                    p.umbrella == null ||
                    p.umbrella.underlyingPolicies == null ||
                    p.umbrella.underlyingPolicies.isEmpty()
                ) {
                    errors.add(prefix + '.umbrella.underlyingPolicies[] must have at least one entry');
                }
            }
            when 'bop', 'commercial_property' {
                if (p.locations == null || p.locations.isEmpty()) {
                    errors.add(prefix + '.locations[] must have at least one entry');
                }
            }
            when else {
                // general_liability needs no extra check beyond coverages
            }
        }
    }

    private static void requireDriversAndVehicles(
        RI_SubmissionPolicyDTO.PolicyDTO p,
        String prefix,
        List<String> errors
    ) {
        if (p.drivers == null || p.drivers.isEmpty()) {
            errors.add(prefix + '.drivers[] must have at least one entry');
        }
        if (p.vehicles == null || p.vehicles.isEmpty()) {
            errors.add(prefix + '.vehicles[] must have at least one entry');
        }
        if (p.drivers != null && p.vehicles != null && !p.drivers.isEmpty() && !p.vehicles.isEmpty()) {
            Set<String> licenseSet = new Set<String>();
            for (RI_SubmissionPolicyDTO.Driver d : p.drivers) {
                if (d != null && String.isNotBlank(d.licenseNumber)) {
                    licenseSet.add(d.licenseNumber);
                }
            }
            for (Integer i = 0; i < p.vehicles.size(); i++) {
                RI_SubmissionPolicyDTO.Vehicle v = p.vehicles[i];
                if (v == null || String.isBlank(v.primaryDriverRef)) {
                    continue;
                }
                if (!licenseSet.contains(v.primaryDriverRef)) {
                    errors.add(
                        prefix +
                            '.vehicles[' +
                            i +
                            '].primaryDriverRef "' +
                            v.primaryDriverRef +
                            '" does not match any driver.licenseNumber'
                    );
                }
            }
        }
    }

    private static void validateBeneficiaries(
        List<RI_SubmissionPolicyDTO.Beneficiary> benes,
        String prefix,
        List<String> errors
    ) {
        if (benes == null || benes.isEmpty()) {
            errors.add(prefix + '[] must have at least one entry');
            return;
        }
        Decimal primarySum = 0;
        for (RI_SubmissionPolicyDTO.Beneficiary b : benes) {
            if (b == null) {
                continue;
            }
            if (b.type == 'primary' && b.percentage != null) {
                primarySum += b.percentage;
            }
        }
        if (primarySum != 100) {
            errors.add(prefix + ' primary percentages must total 100 (got ' + primarySum + ')');
        }
    }

    private static void validateAddress(
        RI_SubmissionDTO.Address addr,
        String prefix,
        List<String> errors,
        Boolean required
    ) {
        if (addr == null) {
            if (required) {
                errors.add(prefix + ' is required');
            }
            return;
        }
        if (addr.sameAsMailing == true || addr.sameAsAccount == true || addr.sameAsRiskAddress == true) {
            return;
        }
        if (String.isBlank(addr.street)) {
            errors.add(prefix + '.street is required');
        }
        if (String.isBlank(addr.city)) {
            errors.add(prefix + '.city is required');
        }
        if (String.isBlank(addr.state)) {
            errors.add(prefix + '.state is required');
        }
        if (String.isBlank(addr.postalCode)) {
            errors.add(prefix + '.postalCode is required');
        }
    }

    private static void validateCarrier(RI_SubmissionPolicyDTO.Carrier c, String prefix, List<String> errors) {
        if (c == null) {
            errors.add(prefix + ' is required');
            return;
        }
        if (String.isBlank(c.name)) {
            errors.add(prefix + '.name is required');
        }
        if (String.isBlank(c.code)) {
            errors.add(prefix + '.code is required');
        }
    }

    private static void validatePremium(RI_SubmissionPolicyDTO.Premium p, String prefix, List<String> errors) {
        if (p == null) {
            errors.add(prefix + ' is required');
            return;
        }
        if (p.annual == null) {
            errors.add(prefix + '.annual is required');
        }
    }

    private static void validateBilling(RI_SubmissionPolicyDTO.Billing b, String prefix, List<String> errors) {
        if (b == null) {
            errors.add(prefix + ' is required');
            return;
        }
        if (String.isBlank(b.frequency)) {
            errors.add(prefix + '.frequency is required');
        }
        if (String.isBlank(b.type)) {
            errors.add(prefix + '.type is required');
        }
    }

    private static void validateCallback(RI_SubmissionDTO.Callback cb, List<String> errors) {
        if (cb == null) {
            return;
        }
        if (String.isBlank(cb.url)) {
            errors.add('callback.url is required when callback block is present');
        } else if (!cb.url.startsWithIgnoreCase('https://')) {
            errors.add('callback.url must use HTTPS');
        }
    }
}
