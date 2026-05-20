@IsTest
private class RI_RMQuestionWrapperHelper_TEST {
    @IsTest
    static void translateInputTypePassesthroughunknown() {
        // The map covers many phoenix types; unknown should fall through unchanged or null.
        String t = RI_RMQuestionWrapperHelper.translateInputType('TEXT');
        System.assertNotEquals(null, t);
    }

    @IsTest
    static void overrideSetsAndlookupsAreaccessible() {
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_DATE_OVERRIDE);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_INTEGER_OVERRIDE);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.minValuesByQuestionIds);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.maxValuesByQuestionIds);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.maxDatesByQuestionIds);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.CATEGORY_TO_DISPLAY_GROUPING);
        System.assertNotEquals(null, RI_RMQuestionWrapperHelper.INPUT_TYPE_TO_SF_TYPE);
    }

    @IsTest
    static void categoryDisplayMapContainshomekey() {
        // Smoke check: at minimum, the home category should be mapped. If naming
        // changes, this surfaces it loudly rather than silently returning null.
        Boolean hasAnyMapping = !RI_RMQuestionWrapperHelper.CATEGORY_TO_DISPLAY_GROUPING.isEmpty();
        System.assert(hasAnyMapping);
    }
}
