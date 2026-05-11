@IsTest
private class RI_SubmissionPolicyDTO_TEST {
    @IsTest
    static void toPolicyDetailJsonStashesOnlySubmittedBy() {
        // submittedBy is the only identity/metadata field still JSON-stashed.
        // All other lookup-backed fields (issuingCarrier, accountManager, etc.)
        // now write to real columns and must NOT appear in the stash.
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        p.submittedBy = 'alice';
        p.issuingCarrier = makeCarrier('Geico');
        p.accountManager = makeUser('Bob');
        p.priorExpiredPolicy = makePolicy('PEP-1');
        p.supersededBy = makePolicy('SUP-1');
        p.agencyCode = 'AC-1';
        p.house = 'true';
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assertEquals('alice', out.get('submittedBy'));
        System.assert(!out.containsKey('issuingCarrier'));
        System.assert(!out.containsKey('accountManager'));
        System.assert(!out.containsKey('priorExpiredPolicy'));
        System.assert(!out.containsKey('supersededBy'));
        System.assert(!out.containsKey('agencyCode'));
        System.assert(!out.containsKey('house'));
    }

    @IsTest
    static void toPolicyDetailJsonSkipsBlankSubmittedBy() {
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assert(!out.containsKey('submittedBy'));
    }

    @IsTest
    static void columnBackedFieldsCanBeSetIndependentlyOfJsonStash() {
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        p.cancellationDate = '2026-04-10';
        p.cancellationReason = 'Non-Payment';
        p.agency = 'TestAgency';
        p.branch = 'TestBranch';
        p.paymentType = 'ACH';
        p.policyIssuingState = 'CO';
        p.limitCategory = 'Standard';
        p.oldProducer = 'Jane Doe';
        p.primaryProducer = makeUser('producer@example.com');
        p.subProducer = makeAccount('sub-account-1');
        p.customerServiceRep = makeUser('csr@example.com');
        p.billingCompany = makeAccount('billing-account-1');
        p.issuingCarrier = makeCarrier('Geico');
        p.accountManager = makeUser('am@example.com');
        p.priorExpiredPolicy = makePolicy('PEP-1');
        p.supersededBy = makePolicy('SUP-1');
        p.agencyCode = 'AC-1';
        p.house = 'true';
        // None of the above should appear in the JSON-stash output
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assert(!out.containsKey('cancellationDate'));
        System.assert(!out.containsKey('cancellationReason'));
        System.assert(!out.containsKey('agency'));
        System.assert(!out.containsKey('branch'));
        System.assert(!out.containsKey('paymentType'));
        System.assert(!out.containsKey('primaryProducer'));
        System.assert(!out.containsKey('customerServiceRep'));
        System.assert(!out.containsKey('billingCompany'));
        System.assert(!out.containsKey('issuingCarrier'));
        System.assert(!out.containsKey('accountManager'));
        System.assert(!out.containsKey('agencyCode'));
        System.assert(!out.containsKey('house'));
        // Verify the wrapper fields are accessible (round-trip on the DTO itself)
        System.assertEquals('producer@example.com', p.primaryProducer.username);
        System.assertEquals('sub-account-1', p.subProducer.accountId);
        System.assertEquals('csr@example.com', p.customerServiceRep.username);
        System.assertEquals('billing-account-1', p.billingCompany.accountId);
        System.assertEquals('Geico', p.issuingCarrier.code);
        System.assertEquals('am@example.com', p.accountManager.username);
        System.assertEquals('PEP-1', p.priorExpiredPolicy.policyId);
        System.assertEquals('SUP-1', p.supersededBy.policyId);
    }

    @IsTest
    static void existingFieldsStillStashCorrectly() {
        // Sanity: the pre-existing JSON-stashed sub-trees still get included.
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        p.lifeInsured = new RI_SubmissionPolicyDTO.LifeInsured();
        p.lifeInsured.firstName = 'James';
        p.beneficiaries = new List<RI_SubmissionPolicyDTO.Beneficiary>();
        RI_SubmissionPolicyDTO.Beneficiary b = new RI_SubmissionPolicyDTO.Beneficiary();
        b.firstName = 'Sarah';
        p.beneficiaries.add(b);
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assert(out.containsKey('lifeInsured'));
        System.assert(out.containsKey('beneficiaries'));
    }

    @IsTest
    static void normalizeLookupRefsConvertsBareStringsToObjects() {
        // Verifies the wire-shape back-compat: a caller may send any of the
        // lookup-backed identity fields as a bare string, and the normalizer
        // wraps it under the appropriate key so deserialize succeeds.
        String body =
            '{"policy":{' +
            '"issuingCarrier":"ACME",' +
            '"primaryProducer":"a@b.com",' +
            '"customerServiceRep":"csr@b.com",' +
            '"accountManager":"am@b.com",' +
            '"subProducer":"acc-1",' +
            '"billingCompany":"acc-2",' +
            '"priorExpiredPolicy":"pol-1",' +
            '"supersededBy":"pol-2"' +
            '}}';
        String normalized = RI_SubmissionPolicyDTO.normalizeLookupRefs(body);
        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(normalized);
        Map<String, Object> policyNode = (Map<String, Object>) root.get('policy');
        System.assertEquals('ACME', ((Map<String, Object>) policyNode.get('issuingCarrier')).get('code'));
        System.assertEquals('a@b.com', ((Map<String, Object>) policyNode.get('primaryProducer')).get('username'));
        System.assertEquals('csr@b.com', ((Map<String, Object>) policyNode.get('customerServiceRep')).get('username'));
        System.assertEquals('am@b.com', ((Map<String, Object>) policyNode.get('accountManager')).get('username'));
        System.assertEquals('acc-1', ((Map<String, Object>) policyNode.get('subProducer')).get('accountId'));
        System.assertEquals('acc-2', ((Map<String, Object>) policyNode.get('billingCompany')).get('accountId'));
        System.assertEquals('pol-1', ((Map<String, Object>) policyNode.get('priorExpiredPolicy')).get('policyId'));
        System.assertEquals('pol-2', ((Map<String, Object>) policyNode.get('supersededBy')).get('policyId'));
    }

    @IsTest
    static void normalizeLookupRefsLeavesObjectsUntouched() {
        // If the caller already sent the structured form, the normalizer is a no-op.
        String body =
            '{"policy":{' +
            '"issuingCarrier":{"code":"ACME","name":"Acme Carrier"},' +
            '"primaryProducer":{"username":"a@b.com","fullName":"A B"}' +
            '}}';
        String normalized = RI_SubmissionPolicyDTO.normalizeLookupRefs(body);
        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(normalized);
        Map<String, Object> policyNode = (Map<String, Object>) root.get('policy');
        Map<String, Object> carrier = (Map<String, Object>) policyNode.get('issuingCarrier');
        System.assertEquals('ACME', carrier.get('code'));
        System.assertEquals('Acme Carrier', carrier.get('name'));
        Map<String, Object> producer = (Map<String, Object>) policyNode.get('primaryProducer');
        System.assertEquals('a@b.com', producer.get('username'));
        System.assertEquals('A B', producer.get('fullName'));
    }

    @IsTest
    static void normalizeLookupRefsHandlesBundledEnvelope() {
        // POST /submissions sends `policies[]` — verify the normalizer recurses.
        String body =
            '{"policies":[' +
            '{"issuingCarrier":"ACME","primaryProducer":"a@b.com"},' +
            '{"subProducer":"acc-1"}' +
            ']}';
        String normalized = RI_SubmissionPolicyDTO.normalizeLookupRefs(body);
        Map<String, Object> root = (Map<String, Object>) JSON.deserializeUntyped(normalized);
        List<Object> policies = (List<Object>) root.get('policies');
        Map<String, Object> first = (Map<String, Object>) policies[0];
        System.assertEquals('ACME', ((Map<String, Object>) first.get('issuingCarrier')).get('code'));
        Map<String, Object> second = (Map<String, Object>) policies[1];
        System.assertEquals('acc-1', ((Map<String, Object>) second.get('subProducer')).get('accountId'));
    }

    @IsTest
    static void normalizeLookupRefsTolerantOfBlankAndMalformed() {
        System.assertEquals(null, RI_SubmissionPolicyDTO.normalizeLookupRefs(null));
        System.assertEquals('', RI_SubmissionPolicyDTO.normalizeLookupRefs(''));
        // Malformed JSON returns the original body so the downstream parser surfaces the error.
        String bad = '{ this is not valid';
        System.assertEquals(bad, RI_SubmissionPolicyDTO.normalizeLookupRefs(bad));
    }

    // ---------- helpers -------------------------------------------------------
    private static RI_PolicyReadDTO.CarrierRef makeCarrier(String code) {
        RI_PolicyReadDTO.CarrierRef c = new RI_PolicyReadDTO.CarrierRef();
        c.code = code;
        return c;
    }

    private static RI_PolicyReadDTO.UserRef makeUser(String username) {
        RI_PolicyReadDTO.UserRef u = new RI_PolicyReadDTO.UserRef();
        u.username = username;
        return u;
    }

    private static RI_PolicyReadDTO.AccountRef makeAccount(String accountId) {
        RI_PolicyReadDTO.AccountRef a = new RI_PolicyReadDTO.AccountRef();
        a.accountId = accountId;
        return a;
    }

    private static RI_PolicyReadDTO.PolicyRef makePolicy(String policyId) {
        RI_PolicyReadDTO.PolicyRef p = new RI_PolicyReadDTO.PolicyRef();
        p.policyId = policyId;
        return p;
    }
}
