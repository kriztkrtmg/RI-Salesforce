@IsTest
private class RI_PageRequest_TEST {
    @IsTest
    static void constructor_nulls_useDefaults() {
        RI_PageRequest page = new RI_PageRequest(null, null);
        System.assertEquals(0, page.offset);
        System.assertEquals(RI_PageRequest.DEFAULT_SIZE, page.size);
    }

    @IsTest
    static void constructor_negativeOffset_clampsToZero() {
        RI_PageRequest page = new RI_PageRequest(-5, 10);
        System.assertEquals(0, page.offset);
        System.assertEquals(10, page.size);
    }

    @IsTest
    static void constructor_sizeAboveMax_clampsDown() {
        RI_PageRequest page = new RI_PageRequest(0, 9999);
        System.assertEquals(RI_PageRequest.MAX_SIZE, page.size);
    }

    @IsTest
    static void constructor_sizeBelowMin_clampsUp() {
        RI_PageRequest page = new RI_PageRequest(0, 0);
        System.assertEquals(RI_PageRequest.MIN_SIZE, page.size);
    }

    @IsTest
    static void parse_blankParams_useDefaults() {
        RI_PageRequest page = RI_PageRequest.parse(null, null);
        System.assertEquals(0, page.offset);
        System.assertEquals(RI_PageRequest.DEFAULT_SIZE, page.size);
    }

    @IsTest
    static void parse_validParams_returnsExpected() {
        RI_PageRequest page = RI_PageRequest.parse('50', '15');
        System.assertEquals(50, page.offset);
        System.assertEquals(15, page.size);
    }

    @IsTest
    static void parse_invalidIntegers_fallbackToDefaults() {
        RI_PageRequest page = RI_PageRequest.parse('abc', 'xyz');
        System.assertEquals(0, page.offset);
        System.assertEquals(RI_PageRequest.DEFAULT_SIZE, page.size);
    }
}
