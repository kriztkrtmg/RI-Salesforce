@IsTest
private class RI_CapExternalIdGenerator_TEST {
    @IsTest
    static void generateProducesBare32HexId() {
        String id = RI_CapExternalIdGenerator.generate();
        System.assertEquals(32, id.length(), 'id should be a 32-char hex token, got ' + id);
        System.assert(id.containsOnly('0123456789abcdef'), 'expected lowercase hex, got ' + id);
    }

    @IsTest
    static void generateProducesUniqueIds() {
        Set<String> seen = new Set<String>();
        for (Integer i = 0; i < 50; i++) {
            seen.add(RI_CapExternalIdGenerator.generate());
        }
        System.assertEquals(50, seen.size(), 'collision across 50 generations is statistically impossible');
    }

    @IsTest
    static void legacyPrefixOverloadStillReturnsBareHex() {
        // The (String prefix) overload is kept for source compatibility; the
        // prefix arg is ignored and the output is the same bare 32-hex token.
        String id = RI_CapExternalIdGenerator.generate(RI_CapExternalIdGenerator.PREFIX_ACCOUNT);
        System.assertEquals(32, id.length(), 'prefix arg should be ignored, got ' + id);
        System.assert(id.containsOnly('0123456789abcdef'), 'expected hex output, got ' + id);
    }

    @IsTest
    static void resolvePreservesCallerSuppliedId() {
        String existing = 'caller-supplied-id-123';
        // Both overloads should pass through verbatim.
        System.assertEquals(existing, RI_CapExternalIdGenerator.resolve(existing));
        System.assertEquals(
            existing,
            RI_CapExternalIdGenerator.resolve(existing, RI_CapExternalIdGenerator.PREFIX_DRIVER)
        );
    }

    @IsTest
    static void resolveGeneratesWhenBlank() {
        String resolved = RI_CapExternalIdGenerator.resolve(null);
        System.assertEquals(32, resolved.length(), 'null should generate a fresh id');

        String resolvedEmpty = RI_CapExternalIdGenerator.resolve('');
        System.assertEquals(32, resolvedEmpty.length(), 'empty should generate a fresh id');

        String resolvedWhitespace = RI_CapExternalIdGenerator.resolve('   ', RI_CapExternalIdGenerator.PREFIX_LOCATION);
        System.assertEquals(32, resolvedWhitespace.length(), 'whitespace-only should generate a fresh id');
    }
}
