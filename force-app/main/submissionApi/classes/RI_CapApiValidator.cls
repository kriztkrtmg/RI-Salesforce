/**
 * @description Validates an RI_CapDTO payload against the Submission API schema.
 *              Collects all violations in one pass, then throws a single
 *              RI_CapValidationException carrying a list of structured
 *              {code, message, fields} errors (per ADR-007). The REST endpoint
 *              translates those into the response envelope's `errors[]` array.
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.StdCyclomaticComplexity, PMD.NcssMethodCount, PMD.CognitiveComplexity')
public class RI_CapApiValidator {
    private static final Set<String> COMMERCIAL_LOBS = new Set<String>{
        'commercial_auto',
        'bop',
        'general_liability',
        'commercial_property',
        'workers_compensation',
        'umbrella',
        // schema v2: trucking moved to its own department; LOB code is now 'trucker'.
        'trucker'
    };

    /**
     * @description Validates the entire submission envelope.
     */
    public static void validate(RI_CapDTO dto) {
        if (dto == null) {
            throw new RI_CapValidationException(
                new List<RI_CapValidationException.ValidationError>{
                    new RI_CapValidationException.ValidationError(
                        RI_CapErrorCode.MISSING_REQUIRED_FIELD,
                        'Submission payload cannot be null',
                        ''
                    )
                }
            );
        }
        List<String> errors = new List<String>();
        validateSubmissionBlock(dto.submission, errors);
        validateAccount(dto.account, errors);
        validateContacts(dto.contacts, errors);
        if (dto.account != null && dto.account.type == 'commercial') {
            validateBusiness(dto.business, errors);
        }
        validatePolicies(dto.policies, errors);

        if (!errors.isEmpty()) {
            throw new RI_CapValidationException(toStructured(errors));
        }
    }

    /**
     * @description Translates the working-list of message strings into the
     *              structured {code, message, fields} shape the REST API returns.
     *              Codes are derived heuristically from the message content;
     *              individual validate methods are free to refactor toward
     *              pushing structured errors directly in a follow-up.
     */
    @TestVisible
    private static List<RI_CapValidationException.ValidationError> toStructured(List<String> messages) {
        List<RI_CapValidationException.ValidationError> out = new List<RI_CapValidationException.ValidationError>();
        for (String msg : messages) {
            String fieldPath = extractFieldPath(msg);
            String code = deriveCode(msg);
            out.add(new RI_CapValidationException.ValidationError(code, msg, fieldPath));
        }
        return out;
    }

    private static String extractFieldPath(String msg) {
        if (String.isBlank(msg)) {
            return '';
        }
        // A field path is the leading whitespace-delimited token if it looks dotted/bracketed
        Integer space = msg.indexOf(' ');
        String head = space < 0 ? msg : msg.substring(0, space);
        if (head.contains('.') || head.contains('[')) {
            return head;
        }
        return '';
    }

    private static String deriveCode(String msg) {
        String m = msg == null ? '' : msg.toLowerCase();
        if (m.contains('not accepted') && m.contains('ssn')) {
            return RI_CapErrorCode.SSN_NOT_ACCEPTED;
        }
        if (m.contains('does not match') || m.contains('must total') || m.contains('must contain exactly')) {
            return RI_CapErrorCode.INCONSISTENT_FIELDS;
        }
        if (m.contains('must have at least one entry') || m.contains('with at least one entry')) {
            return RI_CapErrorCode.MISSING_LOB_BLOCK;
        }
        if (m.contains('is required for ')) {
            return RI_CapErrorCode.MISSING_LOB_BLOCK;
        }
        if (m.contains('is required') || m.contains('is null')) {
            return RI_CapErrorCode.MISSING_REQUIRED_FIELD;
        }
        return RI_CapErrorCode.INVALID_FORMAT;
    }

    private static void validateSubmissionBlock(RI_CapDTO.Submission sub, List<String> errors) {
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

    private static void validateAccount(RI_CapDTO.AccountDTO acc, List<String> errors) {
        if (acc == null) {
            errors.add('account is required');
            return;
        }
        // Phase 4 (ADR-008): accountId is optional on input. Server generates
        // when omitted and returns the value in the response.
        if (String.isBlank(acc.type)) {
            errors.add('account.type is required');
        }
        // Individual accounts require a person name; commercial accounts use
        // business.legalName as the canonical name (validated in validateBusiness),
        // so firstName/lastName stay optional on the wire to avoid forcing
        // synthetic placeholders for non-natural-person submissions.
        Boolean isCommercial = 'commercial'.equalsIgnoreCase(acc.type);
        if (!isCommercial) {
            if (String.isBlank(acc.firstName)) {
                errors.add('account.firstName is required when account.type=individual');
            }
            if (String.isBlank(acc.lastName)) {
                errors.add('account.lastName is required when account.type=individual');
            }
        }
        if (String.isBlank(acc.email)) {
            errors.add('account.email is required');
        }
        if (String.isBlank(acc.phone)) {
            errors.add('account.phone is required');
        }
        // physicalAddress is the canonical insured location at account level
        // (used for rating, risk address fallback). mailingAddress is optional
        // and only persisted as the back-compat write target when supplied.
        validateAddress(acc.physicalAddress, 'account.physicalAddress', errors, true);
        validateAddress(acc.mailingAddress, 'account.mailingAddress', errors, false);
    }

    private static void validateContacts(List<RI_CapDTO.ContactDTO> contacts, List<String> errors) {
        if (contacts == null || contacts.isEmpty()) {
            errors.add('contacts[] is required with at least one entry');
            return;
        }
        Integer primaryCount = 0;
        for (Integer i = 0; i < contacts.size(); i++) {
            RI_CapDTO.ContactDTO c = contacts[i];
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

    private static void validateBusiness(RI_CapDTO.BusinessDTO biz, List<String> errors) {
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

    private static void validatePolicies(List<RI_CapPolicyDTO.PolicyDTO> policies, List<String> errors) {
        if (policies == null || policies.isEmpty()) {
            errors.add('policies[] is required with at least one entry');
            return;
        }
        for (Integer i = 0; i < policies.size(); i++) {
            validatePolicy(policies[i], 'policies[' + i + ']', errors);
        }
    }

    private static void validatePolicy(RI_CapPolicyDTO.PolicyDTO p, String prefix, List<String> errors) {
        if (p == null) {
            errors.add(prefix + ' is null');
            return;
        }
        // Phase 4 (ADR-008): policyId is optional on input. Server generates
        // when omitted; the response carries the resulting policyId.
        if (String.isBlank(p.lineOfBusiness)) {
            errors.add(prefix + '.lineOfBusiness is required');
        }
        if (String.isBlank(p.department)) {
            errors.add(prefix + '.department is required');
        }
        // Cross-field rule: lineOfBusiness must be in the allowed set for the
        // given department (e.g. `homeowners` is not valid under `commercial`).
        // INCONSISTENT_FIELDS surfaces with a concrete enumeration of the
        // allowed values so callers can self-correct without consulting docs.
        if (String.isNotBlank(p.lineOfBusiness) && String.isNotBlank(p.department)) {
            Set<String> allowedLobs = RI_PolicyApiService.lobsForDepartment(p.department);
            if (allowedLobs == null) {
                errors.add(
                    prefix +
                        '.department=' +
                        p.department +
                        ' is not a recognised department (expected one of: personal, commercial, benefits)'
                );
            } else if (!allowedLobs.contains(p.lineOfBusiness.toLowerCase())) {
                List<String> sortedAllowed = new List<String>(allowedLobs);
                sortedAllowed.sort();
                errors.add(
                    prefix +
                        '.lineOfBusiness=' +
                        p.lineOfBusiness +
                        ' is not allowed under department=' +
                        p.department +
                        ' (allowed: ' +
                        String.join(sortedAllowed, ', ') +
                        ')'
                );
            }
        }
        if (String.isBlank(p.effectiveDate)) {
            errors.add(prefix + '.effectiveDate is required');
        }
        // riskAddress is optional on policy; when omitted, downstream rating
        // falls back to account.physicalAddress for the insured location.
        validateAddress(p.riskAddress, prefix + '.riskAddress', errors, false);
        validateCarrier(p.carrier, prefix + '.carrier', errors);
        validatePremium(p.premium, prefix + '.premium', errors);
        validateBilling(p.billing, prefix + '.billing', errors);
        // coverages is optional on POST — intake may not yet know the desired
        // coverage shopping list; coverages are typically selected during
        // downstream quoting. When supplied, per-entry sub-field rules still
        // fire inside validateLobSpecific via the LOB-specific helpers.

        validateLobSpecific(p, prefix, errors);
    }

    private static void validateLobSpecific(RI_CapPolicyDTO.PolicyDTO p, String prefix, List<String> errors) {
        // LOB-block sub-trees (generalLiability/workersComp/umbrella/truckingOperations/lifeInsured)
        // were merged into business (operational fields), policies[].additionalInsureds (GL),
        // policies[].classificationCodes (WC), and contacts[] (life insureds). The only LOB
        // requirements that survive are the ones with dedicated SObjects already wired up:
        // drivers + vehicles (auto/trucker), property (homeowners), locations (BOP/CP),
        // beneficiaries (life).
        String lob = p.lineOfBusiness == null ? '' : p.lineOfBusiness.toLowerCase();
        switch on lob {
            when 'personal_auto', 'commercial_auto', 'trucker' {
                requireDriversAndVehicles(p, prefix, errors);
            }
            when 'homeowners' {
                if (p.property == null) {
                    errors.add(prefix + '.property is required for homeowners');
                }
            }
            when 'life' {
                validateBeneficiaries(p.beneficiaries, prefix + '.beneficiaries', errors);
            }
            when 'bop', 'commercial_property' {
                if (p.locations == null || p.locations.isEmpty()) {
                    errors.add(prefix + '.locations[] must have at least one entry');
                }
            }
            when else {
                // general_liability, workers_compensation, umbrella: no LOB-specific
                // requirement beyond shared fields (effectiveDate, premium, coverages[]).
            }
        }
    }

    private static void requireDriversAndVehicles(RI_CapPolicyDTO.PolicyDTO p, String prefix, List<String> errors) {
        if (p.drivers == null || p.drivers.isEmpty()) {
            errors.add(prefix + '.drivers[] must have at least one entry');
        }
        if (p.vehicles == null || p.vehicles.isEmpty()) {
            errors.add(prefix + '.vehicles[] must have at least one entry');
        }
        if (p.drivers != null && p.vehicles != null && !p.drivers.isEmpty() && !p.vehicles.isEmpty()) {
            Set<String> licenseSet = new Set<String>();
            for (RI_CapPolicyDTO.Driver d : p.drivers) {
                if (d != null && String.isNotBlank(d.licenseNumber)) {
                    licenseSet.add(d.licenseNumber);
                }
            }
            for (Integer i = 0; i < p.vehicles.size(); i++) {
                RI_CapPolicyDTO.Vehicle v = p.vehicles[i];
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
        List<RI_CapPolicyDTO.Beneficiary> benes,
        String prefix,
        List<String> errors
    ) {
        if (benes == null || benes.isEmpty()) {
            errors.add(prefix + '[] must have at least one entry');
            return;
        }
        Decimal primarySum = 0;
        for (Integer i = 0; i < benes.size(); i++) {
            RI_CapPolicyDTO.Beneficiary b = benes[i];
            if (b == null) {
                continue;
            }
            if (b.type == 'primary' && b.percentage != null) {
                primarySum += b.percentage;
            }
            // Per ADR-006 D3: ssn must never be persisted. Reject at the boundary so
            // callers learn quickly that the field is unsupported.
            if (String.isNotBlank(b.ssn)) {
                errors.add(prefix + '[' + i + '].ssn is not accepted by this API; collect SSN offline');
            }
        }
        if (primarySum != 100) {
            errors.add(prefix + ' primary percentages must total 100 (got ' + primarySum + ')');
        }
    }

    private static void validateAddress(RI_CapDTO.Address addr, String prefix, List<String> errors, Boolean required) {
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

    // Optional on POST — carrier is typically unknown at intake and is populated
    // downstream by quoting/binding workflows. When the block IS supplied, its
    // sub-fields (name, code) are required.
    private static void validateCarrier(RI_CapPolicyDTO.Carrier c, String prefix, List<String> errors) {
        if (c == null) {
            return;
        }
        if (String.isBlank(c.name)) {
            errors.add(prefix + '.name is required');
        }
        if (String.isBlank(c.code)) {
            errors.add(prefix + '.code is required');
        }
    }

    // Optional on POST — premium is quoted/bound downstream, not at intake.
    // When the block IS supplied, its sub-fields (annual, currency) are required.
    private static void validatePremium(RI_CapPolicyDTO.Premium p, String prefix, List<String> errors) {
        if (p == null) {
            return;
        }
        if (p.annual == null) {
            errors.add(prefix + '.annual is required');
        }
        if (String.isBlank(p.currencyIso)) {
            errors.add(prefix + '.currency is required');
        }
    }

    // Optional on POST — billing terms are configured during binding, not at intake.
    // When the block IS supplied, its sub-fields (frequency, type) are required.
    private static void validateBilling(RI_CapPolicyDTO.Billing b, String prefix, List<String> errors) {
        if (b == null) {
            return;
        }
        if (String.isBlank(b.frequency)) {
            errors.add(prefix + '.frequency is required');
        }
        if (String.isBlank(b.type)) {
            errors.add(prefix + '.type is required');
        }
    }
}
