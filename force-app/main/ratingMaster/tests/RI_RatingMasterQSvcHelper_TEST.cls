@IsTest
private class RI_RatingMasterQSvcHelper_TEST {
    @IsTest
    static void attachValidationMessagesPopulatesFollowUpsAndFormEntries() {
        RI_RMQuestionWrapper follow = new RI_RMQuestionWrapper();
        follow.questionId = 'F1';

        RI_RMQuestionWrapper entry = new RI_RMQuestionWrapper();
        entry.questionId = 'E1';

        RI_RMQuestionWrapper root = new RI_RMQuestionWrapper();
        root.questionId = 'R1';
        root.followUps = new List<RI_RMQuestionWrapper>{ follow };
        root.formEntryMap = new Map<String, List<RI_RMQuestionWrapper>>{
            'Entry 1' => new List<RI_RMQuestionWrapper>{ entry }
        };

        Map<String, String> messageMap = new Map<String, String>{
            'R1' => 'rootFail',
            'F1' => 'followFail',
            'E1' => 'entryFail'
        };
        RI_RatingMasterQuestionServiceHelper.attachValidationMessages(
            new List<RI_RMQuestionWrapper>{ root }, messageMap
        );
        System.assertEquals('rootFail', root.validationFailedMessage);
        System.assertEquals('followFail', follow.validationFailedMessage);
        System.assertEquals('entryFail', entry.validationFailedMessage);
    }

    @IsTest
    static void attachValidationMessagesNullInputsSafeNoOp() {
        RI_RatingMasterQuestionServiceHelper.attachValidationMessages(null, new Map<String, String>{ 'A' => 'x' });
        RI_RatingMasterQuestionServiceHelper.attachValidationMessages(
            new List<RI_RMQuestionWrapper>{ null }, null
        );
        RI_RatingMasterQuestionServiceHelper.attachValidationMessages(
            new List<RI_RMQuestionWrapper>(), new Map<String, String>()
        );
        System.assert(true);
    }

    @IsTest
    static void hasValidationFailuresReturnsTrueForRootFollowupAndEntry() {
        RI_RMQuestionWrapper followFailing = new RI_RMQuestionWrapper();
        followFailing.questionId = 'F';
        followFailing.validationFailedMessage = 'failed';

        RI_RMQuestionWrapper rootWithFollow = new RI_RMQuestionWrapper();
        rootWithFollow.questionId = 'R';
        rootWithFollow.followUps = new List<RI_RMQuestionWrapper>{ followFailing };
        System.assert(RI_RatingMasterQuestionServiceHelper.hasValidationFailures(
            new List<RI_RMQuestionWrapper>{ rootWithFollow }
        ));

        RI_RMQuestionWrapper entryFailing = new RI_RMQuestionWrapper();
        entryFailing.questionId = 'E';
        entryFailing.validationFailedMessage = 'failed';

        RI_RMQuestionWrapper rootWithEntry = new RI_RMQuestionWrapper();
        rootWithEntry.questionId = 'R2';
        rootWithEntry.formEntryMap = new Map<String, List<RI_RMQuestionWrapper>>{
            'Entry 1' => new List<RI_RMQuestionWrapper>{ entryFailing }
        };
        System.assert(RI_RatingMasterQuestionServiceHelper.hasValidationFailures(
            new List<RI_RMQuestionWrapper>{ rootWithEntry }
        ));
    }

    @IsTest
    static void hasValidationFailuresReturnsFalseWhenNoneSet() {
        RI_RMQuestionWrapper clean = new RI_RMQuestionWrapper();
        clean.questionId = 'C';
        System.assertEquals(false, RI_RatingMasterQuestionServiceHelper.hasValidationFailures(
            new List<RI_RMQuestionWrapper>{ clean, null }
        ));
        System.assertEquals(false, RI_RatingMasterQuestionServiceHelper.hasValidationFailures(null));
    }

    @IsTest
    static void toMessageMapBuildsMapFromFailures() {
        RI_RMValidationFailedMessage a = new RI_RMValidationFailedMessage();
        a.questionId = 'A';
        a.errorMessage = 'msgA';
        RI_RMValidationFailedMessage b = new RI_RMValidationFailedMessage();
        b.questionId = 'B';
        // blank errorMessage → falls back to "Invalid value."
        b.errorMessage = null;
        RI_RMValidationFailedMessage c = new RI_RMValidationFailedMessage();
        c.questionId = null;  // skipped
        c.errorMessage = 'ignored';
        Map<String, String> map1 = RI_RatingMasterQuestionServiceHelper.toMessageMap(
            new List<RI_RMValidationFailedMessage>{ a, b, c, null }
        );
        System.assertEquals(2, map1.size());
        System.assertEquals('msgA', map1.get('A'));
        System.assertEquals('Invalid value.', map1.get('B'));
    }

    @IsTest
    static void toMessageMapNullReturnsEmpty() {
        Map<String, String> map1 = RI_RatingMasterQuestionServiceHelper.toMessageMap(null);
        System.assertEquals(0, map1.size());
    }
}
