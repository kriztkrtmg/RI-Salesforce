/**
 * @description Unit tests for RI_SubmissionStatusMapSelector. CMT rows can't
 *              be inserted in tests, so tests seed the @TestVisible static
 *              cache directly instead of relying on deployed rows.
 */
@IsTest
private class RI_SubmissionStatusMapSelector_TEST {
    @IsTest
    static void eventTypeForReturnsMappedValue() {
        RI_SubmissionStatusMapSelector.clearCache();
        Map<String, RI_Submission_Status_Map__mdt> seed = new Map<String, RI_Submission_Status_Map__mdt>();
        seed.put(
            'Claimed',
            new RI_Submission_Status_Map__mdt(
                RI_Submission_Status__c = 'Claimed',
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CLAIMED,
                Active__c = true
            )
        );
        RI_SubmissionStatusMapSelector.cache = seed;

        System.assertEquals(
            RI_CallbackEvents.SUBMISSION_CLAIMED,
            RI_SubmissionStatusMapSelector.eventTypeFor('Claimed'),
            'should return mapped event type'
        );
    }

    @IsTest
    static void eventTypeForReturnsNullWhenBlank() {
        RI_SubmissionStatusMapSelector.clearCache();
        Map<String, RI_Submission_Status_Map__mdt> seed = new Map<String, RI_Submission_Status_Map__mdt>();
        seed.put(
            'Unclaimed',
            new RI_Submission_Status_Map__mdt(
                RI_Submission_Status__c = 'Unclaimed',
                Event_Type__c = null,
                Active__c = true
            )
        );
        RI_SubmissionStatusMapSelector.cache = seed;

        System.assertEquals(null, RI_SubmissionStatusMapSelector.eventTypeFor('Unclaimed'));
    }

    @IsTest
    static void eventTypeForReturnsNullWhenUnknown() {
        RI_SubmissionStatusMapSelector.clearCache();
        RI_SubmissionStatusMapSelector.cache = new Map<String, RI_Submission_Status_Map__mdt>();

        System.assertEquals(null, RI_SubmissionStatusMapSelector.eventTypeFor('NotARealStatus'));
        System.assertEquals(null, RI_SubmissionStatusMapSelector.eventTypeFor(null));
        System.assertEquals(null, RI_SubmissionStatusMapSelector.eventTypeFor(''));
    }

    @IsTest
    static void getAllReadsCmtRowsWhenCacheEmpty() {
        // Exercises the SOQL path. Returns whatever is deployed (0 or N rows);
        // assertion only verifies the result is non-null and that subsequent
        // calls reuse the cache (no extra SOQL).
        RI_SubmissionStatusMapSelector.clearCache();
        Integer queriesBefore = Limits.getQueries();
        Map<String, RI_Submission_Status_Map__mdt> first = RI_SubmissionStatusMapSelector.getAll();
        Integer queriesAfterFirst = Limits.getQueries();
        Map<String, RI_Submission_Status_Map__mdt> second = RI_SubmissionStatusMapSelector.getAll();
        Integer queriesAfterSecond = Limits.getQueries();

        System.assertNotEquals(null, first);
        System.assertEquals(first, second, 'second call must return cached instance');
        System.assertEquals(queriesAfterFirst, queriesAfterSecond, 'second call must not query');
    }
}
