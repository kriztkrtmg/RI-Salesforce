@IsTest
private class RI_CancelPipelineSpotlightPred_TEST {
    private static String filterKey(String developerName) {
        return [SELECT Filter_Key__c FROM Spotlight_Filter__mdt WHERE DeveloperName = :developerName LIMIT 1]
        .Filter_Key__c;
    }
    @IsTest
    static void blankKeyReturnsNull() {
        System.assertEquals(null, RI_CancellationPipelineSpotlightPred.buildPredicate(null));
        System.assertEquals(null, RI_CancellationPipelineSpotlightPred.buildPredicate(''));
    }

    @IsTest
    static void unknownKeyReturnsNull() {
        System.assertEquals(null, RI_CancellationPipelineSpotlightPred.buildPredicate('notAValidKey'));
    }

    @IsTest
    static void newNotices7DaysReturnsFragment() {
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_New_Notices_7_Days'));
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(pred.contains('Pending Cancellation'), 'Fragment should reference Pending Cancellation status');
        System.assert(pred.contains('LAST_N_DAYS:7'), 'Fragment should reference 7-day window');
    }

    @IsTest
    static void nonPaymentSaveableReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('Non-Payment'), 'Fragment should reference Non-Payment reason');
    }

    @IsTest
    static void uwCancellationNoRemarketReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_UW_No_Remarket'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('Underwriting Reasons'), 'Fragment should reference UW reason');
    }

    @IsTest
    static void cancelledNoLostReason90DaysReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_No_Lost_Reason_90'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('LAST_N_DAYS:90'), 'Fragment should reference 90-day window');
        System.assert(pred.contains('Lost_Reason__c = null'), 'Fragment should require null Lost_Reason');
    }

    @IsTest
    static void lostForPrice30DaysReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_Lost_For_Price_30'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('LAST_N_DAYS:30'), 'Fragment should reference 30-day window');
        System.assert(pred.contains('Price'), 'Fragment should reference Price lost reason');
    }
}
