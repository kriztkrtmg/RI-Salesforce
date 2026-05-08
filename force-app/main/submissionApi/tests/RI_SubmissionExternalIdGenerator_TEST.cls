@IsTest
private class RI_SubmissionExternalIdGenerator_TEST {
    @IsTest
    static void generateProducesPrefixedHexId() {
        String id = RI_SubmissionExternalIdGenerator.generate(RI_SubmissionExternalIdGenerator.PREFIX_ACCOUNT);
        System.assert(id.startsWith('acct-'), 'expected acct- prefix, got ' + id);
        // 'acct-' + 32 hex chars = 37 chars
        System.assertEquals(37, id.length(), 'id length wrong: ' + id);
        // body after prefix should be all hex
        String body = id.substring(5);
        System.assert(body.containsOnly('0123456789abcdef'), 'expected lowercase hex body, got ' + body);
    }

    @IsTest
    static void generateProducesUniqueIds() {
        Set<String> seen = new Set<String>();
        for (Integer i = 0; i < 50; i++) {
            seen.add(RI_SubmissionExternalIdGenerator.generate(RI_SubmissionExternalIdGenerator.PREFIX_POLICY));
        }
        System.assertEquals(50, seen.size(), 'collision across 50 generations is statistically impossible');
    }

    @IsTest
    static void generateFallsBackToGenPrefixWhenBlank() {
        String id = RI_SubmissionExternalIdGenerator.generate(null);
        System.assert(id.startsWith('gen-'), 'null prefix should fall back to gen-, got ' + id);
        String idEmpty = RI_SubmissionExternalIdGenerator.generate('');
        System.assert(idEmpty.startsWith('gen-'), 'empty prefix should fall back to gen-, got ' + idEmpty);
    }

    @IsTest
    static void resolvePreservesCallerSuppliedId() {
        String existing = 'caller-supplied-id-123';
        String resolved = RI_SubmissionExternalIdGenerator.resolve(
            existing,
            RI_SubmissionExternalIdGenerator.PREFIX_DRIVER
        );
        System.assertEquals(existing, resolved, 'non-blank existing id must be preserved unchanged');
    }

    @IsTest
    static void resolveGeneratesWhenBlank() {
        String resolved = RI_SubmissionExternalIdGenerator.resolve(
            null,
            RI_SubmissionExternalIdGenerator.PREFIX_VEHICLE
        );
        System.assert(resolved.startsWith('veh-'), 'expected veh- prefix on generated id, got ' + resolved);

        String resolvedEmpty = RI_SubmissionExternalIdGenerator.resolve(
            '',
            RI_SubmissionExternalIdGenerator.PREFIX_COVERAGE
        );
        System.assert(resolvedEmpty.startsWith('cov-'), 'expected cov- prefix, got ' + resolvedEmpty);

        String resolvedWhitespace = RI_SubmissionExternalIdGenerator.resolve(
            '   ',
            RI_SubmissionExternalIdGenerator.PREFIX_LOCATION
        );
        System.assert(resolvedWhitespace.startsWith('loc-'), 'whitespace-only id should be treated as blank');
    }

    @IsTest
    static void allPrefixesAreDistinct() {
        Set<String> prefixes = new Set<String>{
            RI_SubmissionExternalIdGenerator.PREFIX_ACCOUNT,
            RI_SubmissionExternalIdGenerator.PREFIX_CONTACT,
            RI_SubmissionExternalIdGenerator.PREFIX_POLICY,
            RI_SubmissionExternalIdGenerator.PREFIX_DRIVER,
            RI_SubmissionExternalIdGenerator.PREFIX_VEHICLE,
            RI_SubmissionExternalIdGenerator.PREFIX_COVERAGE,
            RI_SubmissionExternalIdGenerator.PREFIX_LOCATION,
            RI_SubmissionExternalIdGenerator.PREFIX_BENEFICIARY,
            RI_SubmissionExternalIdGenerator.PREFIX_SUBMISSION
        };
        System.assertEquals(9, prefixes.size(), 'all 9 prefixes must be distinct constants');
    }
}
