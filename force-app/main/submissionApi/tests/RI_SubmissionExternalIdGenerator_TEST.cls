@IsTest
private class RI_SubmissionExternalIdGenerator_TEST {
    @IsTest
    static void generateProducesBare32HexId() {
        String id = RI_SubmissionExternalIdGenerator.generate();
        System.assertEquals(32, id.length(), 'id should be a 32-char hex token, got ' + id);
        System.assert(id.containsOnly('0123456789abcdef'), 'expected lowercase hex, got ' + id);
    }

    @IsTest
    static void generateProducesUniqueIds() {
        Set<String> seen = new Set<String>();
        for (Integer i = 0; i < 50; i++) {
            seen.add(RI_SubmissionExternalIdGenerator.generate());
        }
        System.assertEquals(50, seen.size(), 'collision across 50 generations is statistically impossible');
    }

    @IsTest
    static void legacyPrefixOverloadStillReturnsBareHex() {
        // The (String prefix) overload is kept for source compatibility; the
        // prefix arg is ignored and the output is the same bare 32-hex token.
        String id = RI_SubmissionExternalIdGenerator.generate(RI_SubmissionExternalIdGenerator.PREFIX_ACCOUNT);
        System.assertEquals(32, id.length(), 'prefix arg should be ignored, got ' + id);
        System.assert(id.containsOnly('0123456789abcdef'), 'expected hex output, got ' + id);
    }

    @IsTest
    static void resolvePreservesCallerSuppliedId() {
        String existing = 'caller-supplied-id-123';
        // Both overloads should pass through verbatim.
        System.assertEquals(existing, RI_SubmissionExternalIdGenerator.resolve(existing));
        System.assertEquals(
            existing,
            RI_SubmissionExternalIdGenerator.resolve(existing, RI_SubmissionExternalIdGenerator.PREFIX_DRIVER)
        );
    }

    @IsTest
    static void resolveGeneratesWhenBlank() {
        String resolved = RI_SubmissionExternalIdGenerator.resolve(null);
        System.assertEquals(32, resolved.length(), 'null should generate a fresh id');

        String resolvedEmpty = RI_SubmissionExternalIdGenerator.resolve('');
        System.assertEquals(32, resolvedEmpty.length(), 'empty should generate a fresh id');

        String resolvedWhitespace = RI_SubmissionExternalIdGenerator.resolve(
            '   ',
            RI_SubmissionExternalIdGenerator.PREFIX_LOCATION
        );
        System.assertEquals(32, resolvedWhitespace.length(), 'whitespace-only should generate a fresh id');
    }
}
