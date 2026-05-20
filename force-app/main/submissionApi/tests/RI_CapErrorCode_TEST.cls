@IsTest
private class RI_CapErrorCode_TEST {
    @IsTest
    static void allCodesAreNonBlankAndDistinct() {
        Set<String> codes = new Set<String>{
            RI_CapErrorCode.MISSING_REQUIRED_FIELD,
            RI_CapErrorCode.MISSING_CONDITIONAL_FIELD,
            RI_CapErrorCode.MISSING_LOB_BLOCK,
            RI_CapErrorCode.INVALID_ENUM_VALUE,
            RI_CapErrorCode.INCONSISTENT_FIELDS,
            RI_CapErrorCode.DUPLICATE_IN_REQUEST,
            RI_CapErrorCode.DUPLICATE_EXTERNAL_ID,
            RI_CapErrorCode.EXTERNAL_ID_NATURAL_KEY_CONFLICT,
            RI_CapErrorCode.SSN_NOT_ACCEPTED,
            RI_CapErrorCode.INVALID_FORMAT,
            RI_CapErrorCode.UNKNOWN_FIELD,
            RI_CapErrorCode.NOT_FOUND,
            RI_CapErrorCode.INTERNAL_ERROR
        };
        System.assertEquals(13, codes.size(), 'every error code constant must be a unique non-blank string');
        for (String c : codes) {
            System.assert(String.isNotBlank(c), 'code is blank');
            System.assertEquals(c.toUpperCase(), c, 'codes must be SCREAMING_SNAKE_CASE: ' + c);
        }
    }
}
