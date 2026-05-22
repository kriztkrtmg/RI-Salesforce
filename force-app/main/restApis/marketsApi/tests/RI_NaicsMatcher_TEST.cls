@IsTest
private class RI_NaicsMatcher_TEST {
    @IsTest
    static void matches_blankRequested_returnsTrue() {
        System.assertEquals(true, RI_NaicsMatcher.matches('484110,484121', null));
        System.assertEquals(true, RI_NaicsMatcher.matches('484110,484121', ''));
        System.assertEquals(true, RI_NaicsMatcher.matches('484110,484121', '   '));
    }

    @IsTest
    static void matches_emptyEligible_returnsFalse() {
        System.assertEquals(false, RI_NaicsMatcher.matches(null, '484121'));
        System.assertEquals(false, RI_NaicsMatcher.matches('', '484121'));
        System.assertEquals(false, RI_NaicsMatcher.matches('  ', '484121'));
    }

    @IsTest
    static void matches_exactCodePresent_returnsTrue() {
        System.assertEquals(true, RI_NaicsMatcher.matches('484110,484121,484220', '484121'));
        System.assertEquals(true, RI_NaicsMatcher.matches('484121', '484121'));
        System.assertEquals(true, RI_NaicsMatcher.matches(' 484110 , 484121 ,484220 ', '484121'));
    }

    @IsTest
    static void matches_codeAbsent_returnsFalse() {
        System.assertEquals(false, RI_NaicsMatcher.matches('484110,484220', '484121'));
        System.assertEquals(false, RI_NaicsMatcher.matches('484121', '48412'));
        System.assertEquals(false, RI_NaicsMatcher.matches('48412', '484121'));
    }

    @IsTest
    static void parseList_blank_returnsEmpty() {
        System.assertEquals(0, RI_NaicsMatcher.parseList(null).size());
        System.assertEquals(0, RI_NaicsMatcher.parseList('').size());
        System.assertEquals(0, RI_NaicsMatcher.parseList('   ').size());
    }

    @IsTest
    static void parseList_dedupesAndTrims() {
        List<String> result = RI_NaicsMatcher.parseList(' 484110 , 484121 , 484110 , ,484220');
        System.assertEquals(3, result.size());
        System.assertEquals('484110', result[0]);
        System.assertEquals('484121', result[1]);
        System.assertEquals('484220', result[2]);
    }
}
