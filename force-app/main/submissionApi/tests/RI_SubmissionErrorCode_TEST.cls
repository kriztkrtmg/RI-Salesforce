@IsTest
private class RI_SubmissionErrorCode_TEST {
    @IsTest
    static void allCodesAreNonBlankAndDistinct() {
        Set<String> codes = new Set<String>{
            RI_SubmissionErrorCode.MISSING_REQUIRED_FIELD,
            RI_SubmissionErrorCode.MISSING_CONDITIONAL_FIELD,
            RI_SubmissionErrorCode.MISSING_LOB_BLOCK,
            RI_SubmissionErrorCode.INVALID_ENUM_VALUE,
            RI_SubmissionErrorCode.INCONSISTENT_FIELDS,
            RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST,
            RI_SubmissionErrorCode.DUPLICATE_EXTERNAL_ID,
            RI_SubmissionErrorCode.EXTERNAL_ID_NATURAL_KEY_CONFLICT,
            RI_SubmissionErrorCode.SSN_NOT_ACCEPTED,
            RI_SubmissionErrorCode.INVALID_FORMAT,
            RI_SubmissionErrorCode.UNKNOWN_FIELD,
            RI_SubmissionErrorCode.NOT_FOUND,
            RI_SubmissionErrorCode.INTERNAL_ERROR
        };
        System.assertEquals(13, codes.size(), 'every error code constant must be a unique non-blank string');
        for (String c : codes) {
            System.assert(String.isNotBlank(c), 'code is blank');
            System.assertEquals(c.toUpperCase(), c, 'codes must be SCREAMING_SNAKE_CASE: ' + c);
        }
    }
}
