/**
 * @description Per-object duplicate detection for the Submission API ingest.
 *              Two passes: external id first, natural key second. Returns a
 *              DuplicateSummary describing what was created vs reused; the
 *              caller is responsible for writing it to
 *              Submission__c.Duplicate_Summary_JSON__c. See ADR-009.
 *
 *              This Phase-5 cut covers the synchronous portion of ingest
 *              (account, contacts) and the in-envelope duplicate scan
 *              (vehicles by VIN, drivers by licenseNumber+state, contacts
 *              by email). Policy-child dedupe (drivers, vehicles, coverages,
 *              locations against existing SF rows) leans on the existing
 *              external-id upsert in RI_SubmissionPolicyQueueable; tightening
 *              it to a natural-key fallback is a follow-up.
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public with sharing class RI_SubmissionDuplicateDetector {
    public static Boolean isEnabled() {
        RI_Submission_Settings__c s = RI_Submission_Settings__c.getOrgDefaults();
        if (s == null || s.Id == null) {
            return true; // default-on per ADR-009
        }
        return s.DedupeEnabled__c == null ? true : s.DedupeEnabled__c;
    }

    /**
     * @description Walks the envelope for in-request duplicates by natural key.
     *              Throws RI_SubmissionValidationException with code
     *              DUPLICATE_IN_REQUEST when two entries share a natural key.
     */
    public static void assertNoSameEnvelopeDuplicates(RI_SubmissionDTO dto) {
        if (dto == null) {
            return;
        }
        List<RI_SubmissionValidationException.ValidationError> errors = new List<RI_SubmissionValidationException.ValidationError>();
        scanContactDuplicates(dto, errors);
        scanPolicyDuplicates(dto, errors);
        if (!errors.isEmpty()) {
            throw new RI_SubmissionValidationException(errors);
        }
    }

    private static void scanContactDuplicates(
        RI_SubmissionDTO dto,
        List<RI_SubmissionValidationException.ValidationError> errors
    ) {
        if (dto.contacts == null) {
            return;
        }
        Map<String, Integer> firstSeenByEmail = new Map<String, Integer>();
        for (Integer i = 0; i < dto.contacts.size(); i++) {
            RI_SubmissionDTO.ContactDTO c = dto.contacts[i];
            if (c == null || String.isBlank(c.email)) {
                continue;
            }
            String key = c.email.toLowerCase();
            Integer prior = firstSeenByEmail.get(key);
            if (prior == null) {
                firstSeenByEmail.put(key, i);
            } else {
                errors.add(
                    new RI_SubmissionValidationException.ValidationError(
                        RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST,
                        'contacts[' + i + '].email matches contacts[' + prior + '].email (' + c.email + ')',
                        new List<String>{ 'contacts[' + prior + '].email', 'contacts[' + i + '].email' }
                    )
                );
            }
        }
    }

    private static void scanPolicyDuplicates(
        RI_SubmissionDTO dto,
        List<RI_SubmissionValidationException.ValidationError> errors
    ) {
        if (dto.policies == null) {
            return;
        }
        for (Integer pi = 0; pi < dto.policies.size(); pi++) {
            RI_SubmissionPolicyDTO.PolicyDTO p = dto.policies[pi];
            if (p == null) {
                continue;
            }
            scanVehicleVinDuplicates(p, pi, errors);
            scanDriverLicenseDuplicates(p, pi, errors);
        }
    }

    private static void scanVehicleVinDuplicates(
        RI_SubmissionPolicyDTO.PolicyDTO p,
        Integer pi,
        List<RI_SubmissionValidationException.ValidationError> errors
    ) {
        if (p.vehicles == null) {
            return;
        }
        Map<String, Integer> firstSeen = new Map<String, Integer>();
        for (Integer i = 0; i < p.vehicles.size(); i++) {
            RI_SubmissionPolicyDTO.Vehicle v = p.vehicles[i];
            if (v == null || String.isBlank(v.vin)) {
                continue;
            }
            String key = v.vin.toUpperCase();
            Integer prior = firstSeen.get(key);
            String fieldBase = 'policies[' + pi + '].vehicles';
            if (prior == null) {
                firstSeen.put(key, i);
            } else {
                errors.add(
                    new RI_SubmissionValidationException.ValidationError(
                        RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST,
                        fieldBase + '[' + i + '].vin matches ' + fieldBase + '[' + prior + '].vin (' + v.vin + ')',
                        new List<String>{ fieldBase + '[' + prior + '].vin', fieldBase + '[' + i + '].vin' }
                    )
                );
            }
        }
    }

    private static void scanDriverLicenseDuplicates(
        RI_SubmissionPolicyDTO.PolicyDTO p,
        Integer pi,
        List<RI_SubmissionValidationException.ValidationError> errors
    ) {
        if (p.drivers == null) {
            return;
        }
        Map<String, Integer> firstSeen = new Map<String, Integer>();
        for (Integer i = 0; i < p.drivers.size(); i++) {
            RI_SubmissionPolicyDTO.Driver d = p.drivers[i];
            if (d == null || String.isBlank(d.licenseNumber)) {
                continue;
            }
            String key = (d.licenseNumber + '|' + (d.licenseState == null ? '' : d.licenseState)).toUpperCase();
            Integer prior = firstSeen.get(key);
            String fieldBase = 'policies[' + pi + '].drivers';
            if (prior == null) {
                firstSeen.put(key, i);
            } else {
                errors.add(
                    new RI_SubmissionValidationException.ValidationError(
                        RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST,
                        fieldBase +
                            '[' +
                            i +
                            '] license matches ' +
                            fieldBase +
                            '[' +
                            prior +
                            '] (' +
                            d.licenseNumber +
                            '/' +
                            d.licenseState +
                            ')',
                        new List<String>{
                            fieldBase +
                            '[' +
                            prior +
                            '].licenseNumber',
                            fieldBase +
                            '[' +
                            i +
                            '].licenseNumber'
                        }
                    )
                );
            }
        }
    }

    // ----- Cross-DML matching: account by natural key (email + phone) ----

    /**
     * @description Looks up an existing Account by email + phone when the
     *              caller did not supply an `accountId`. Returns null when no
     *              match (caller will then create a new account).
     */
    public static Account matchAccountByNaturalKey(RI_SubmissionDTO.AccountDTO a) {
        if (a == null || String.isBlank(a.email) || String.isBlank(a.phone)) {
            return null;
        }
        String email = a.email;
        String phone = a.phone;
        List<Account> hits = [
            SELECT Id, Legacy_AccountId__c
            FROM Account
            WHERE VRNA__Email__c = :email AND Phone = :phone
            LIMIT 1
        ];
        return hits.isEmpty() ? null : hits[0];
    }

    // ----- Output --------------------------------------------------------

    public class ObjectMatchOutcome {
        public String externalId;
        public String outcome; // created | reused
        public String matchedBy;

        public ObjectMatchOutcome(String externalId, String outcome, String matchedBy) {
            this.externalId = externalId;
            this.outcome = outcome;
            this.matchedBy = matchedBy;
        }
    }

    public class DuplicateSummary {
        public ObjectMatchOutcome account;
        public List<ObjectMatchOutcome> contacts = new List<ObjectMatchOutcome>();
    }
}
