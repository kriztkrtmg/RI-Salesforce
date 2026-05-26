/**
 * @description Computes the SHA-256 hex natural-key hash for Submission__c dedupe.
 *              The hash makes POST `/api/v2/cap` idempotent: the same logical
 *              submission (same source + agent + account + contacts + policies)
 *              always maps to the same hash, so we can find the existing record
 *              instead of creating a duplicate.
 *
 *              Key components (in order, separated by '|'):
 *                source            — lowercased, blank-normalized
 *                agentCode         — lowercased, blank-normalized
 *                account.email     — lowercased, blank-normalized
 *                contact emails    — lowercased, sorted, joined with ','
 *                policy fingerprints — sorted, joined with ','
 *
 *              A policy fingerprint is `carrierCode|lineOfBusiness|effectiveDate`,
 *              all lowercased. This captures "what the policy is" without depending
 *              on caller-supplied ids that may differ between attempts.
 */
public with sharing class RI_CapNaturalKeyHasher {
    private static final String FIELD_SEP = '|';
    private static final String LIST_SEP = ',';

    /**
     * @description Returns the SHA-256 hex digest of the natural key for the
     *              given submission DTO. Empty/null inputs degrade gracefully —
     *              the resulting hash still uniquely identifies the (mostly-empty)
     *              input, so a same-shape replay still dedupes.
     */
    public static String hash(RI_CapDTO dto) {
        String composite = buildCompositeKey(dto);
        Blob digest = Crypto.generateDigest('SHA-256', Blob.valueOf(composite));
        return EncodingUtil.convertToHex(digest);
    }

    @TestVisible
    private static String buildCompositeKey(RI_CapDTO dto) {
        List<String> parts = new List<String>();
        parts.add(safeLower(dto != null && dto.submission != null ? dto.submission.source : null));
        parts.add(safeLower(dto != null && dto.submission != null ? dto.submission.agentCode : null));
        parts.add(safeLower(dto != null && dto.account != null ? dto.account.email : null));
        parts.add(joinContactEmails(dto));
        parts.add(joinPolicyFingerprints(dto));
        return String.join(parts, FIELD_SEP);
    }

    private static String joinContactEmails(RI_CapDTO dto) {
        if (dto == null || dto.contacts == null || dto.contacts.isEmpty()) {
            return '';
        }
        List<String> emails = new List<String>();
        for (RI_CapDTO.ContactDTO c : dto.contacts) {
            if (c != null && String.isNotBlank(c.email)) {
                emails.add(c.email.toLowerCase());
            }
        }
        emails.sort();
        return String.join(emails, LIST_SEP);
    }

    private static String joinPolicyFingerprints(RI_CapDTO dto) {
        if (dto == null || dto.policies == null || dto.policies.isEmpty()) {
            return '';
        }
        List<String> fingerprints = new List<String>();
        for (RI_CapPolicyDTO.PolicyDTO p : dto.policies) {
            if (p == null) {
                continue;
            }
            String carrierCode = (p.carrier != null) ? safeLower(p.carrier.code) : '';
            String lob = safeLower(p.lineOfBusiness);
            String eff = safeLower(p.effectiveDate);
            fingerprints.add(carrierCode + FIELD_SEP + lob + FIELD_SEP + eff);
        }
        fingerprints.sort();
        return String.join(fingerprints, LIST_SEP);
    }

    private static String safeLower(String s) {
        return String.isBlank(s) ? '' : s.toLowerCase();
    }
}
