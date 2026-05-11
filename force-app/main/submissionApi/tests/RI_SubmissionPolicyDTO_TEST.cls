@IsTest
private class RI_SubmissionPolicyDTO_TEST {
    @IsTest
    static void toPolicyDetailJsonStashesAllJsonOnlyFields() {
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        p.submittedBy = 'alice';
        p.issuingCarrier = 'Geico';
        p.accountManager = 'Bob';
        p.priorExpiredPolicy = 'PEP-1';
        p.supersededBy = 'SUP-1';
        p.agencyCode = 'AC-1';
        p.house = 'true';
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assertEquals('alice', out.get('submittedBy'));
        System.assertEquals('Geico', out.get('issuingCarrier'));
        System.assertEquals('Bob', out.get('accountManager'));
        System.assertEquals('PEP-1', out.get('priorExpiredPolicy'));
        System.assertEquals('SUP-1', out.get('supersededBy'));
        System.assertEquals('AC-1', out.get('agencyCode'));
        System.assertEquals('true', out.get('house'));
    }

    @IsTest
    static void toPolicyDetailJsonSkipsBlankJsonOnlyFields() {
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        // All blank — nothing should be stashed.
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assert(!out.containsKey('submittedBy'));
        System.assert(!out.containsKey('issuingCarrier'));
        System.assert(!out.containsKey('accountManager'));
        System.assert(!out.containsKey('priorExpiredPolicy'));
        System.assert(!out.containsKey('supersededBy'));
        System.assert(!out.containsKey('agencyCode'));
        System.assert(!out.containsKey('house'));
    }

    @IsTest
    static void columnBackedFieldsCanBeSetIndependentlyOfJsonStash() {
        RI_SubmissionPolicyDTO.PolicyDTO p = new RI_SubmissionPolicyDTO.PolicyDTO();
        p.cancellationDate = '2026-04-10';
        p.agency = 'TestAgency';
        p.branch = 'TestBranch';
        p.paymentType = 'ACH';
        p.policyIssuingState = 'CO';
        p.limitCategory = 'Standard';
        p.oldProducer = 'Jane Doe';
        p.primaryProducer = 'producer@example.com';
        p.subProducer = 'sub-account-1';
        p.customerServiceRep = 'csr@example.com';
        p.billingCompany = 'billing-account-1';
        // None of the above should appear in the JSON-stash output
        Map<String, Object> out = p.toPolicyDetailJson();
        System.assert(!out.containsKey('cancellationDate'));
        System.assert(!out.containsKey('agency'));
        System.assert(!out.containsKey('branch'));
        System.assert(!out.containsKey('paymentType'));
        System.assert(!out.containsKey('primaryProducer'));
        System.assert(!out.containsKey('customerServiceRep'));
        System.assert(!out.containsKey('billingCompany'));
        // Verify the fields are accessible (round-trip)
        System.assertEquals('2026-04-10', p.cancellationDate);
        System.assertEquals('TestAgency', p.agency);
        System.assertEquals('TestBranch', p.branch);
        System.assertEquals('ACH', p.paymentType);
        System.assertEquals('CO', p.policyIssuingState);
        System.assertEquals('Standard', p.limitCategory);
        System.assertEquals('Jane Doe', p.oldProducer);
        System.assertEquals('producer@example.com', p.primaryProducer);
        System.assertEquals('sub-account-1', p.subProducer);
        System.assertEquals('csr@example.com', p.customerServiceRep);
        System.assertEquals('billing-account-1', p.billingCompany);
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
}
