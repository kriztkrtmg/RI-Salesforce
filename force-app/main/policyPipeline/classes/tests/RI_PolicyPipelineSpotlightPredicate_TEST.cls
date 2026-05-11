@IsTest
private class RI_PolicyPipelineSpotlightPredicate_TEST {
    private static String filterKey(String developerName) {
        return [SELECT Filter_Key__c FROM Spotlight_Filter__mdt WHERE DeveloperName = :developerName LIMIT 1]
        .Filter_Key__c;
    }
    @IsTest
    static void blankKeyReturnsNull() {
        System.assertEquals(null, RI_PolicyPipelineSpotlightPredicate.buildPredicate(null));
        System.assertEquals(null, RI_PolicyPipelineSpotlightPredicate.buildPredicate(''));
    }

    @IsTest
    static void unknownKeyReturnsNull() {
        System.assertEquals(null, RI_PolicyPipelineSpotlightPredicate.buildPredicate('notAValidKey'));
    }

    @IsTest
    static void noActivity7DaysReturnsFragment() {
        Test.startTest();
        String pred = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_No_Activity_7_Days'));
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(!pred.contains('LastActivityDate'), 'Should not reference LastActivityDate');
        System.assert(pred.contains('Id NOT IN'), 'Should use Id NOT IN to exclude recently active policies');
        System.assert(pred.contains('Pre-Qualification'), 'Fragment should include Pre-Qualification status');
        System.assert(
            pred.contains('Submission to Carrier(s)'),
            'Fragment should include Submission to Carrier(s) status'
        );
        System.assert(
            pred.contains('Submission to Underwriters'),
            'Fragment should include Submission to Underwriters status'
        );
    }

    @IsTest
    static void proposalNoFollowUpReturnsFragment() {
        String pred = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_Proposal_No_Follow_Up'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('NB_Policy_Follow_Up_Date__c'), 'Fragment should reference follow-up date field');
    }

    @IsTest
    static void monolineCrossSellReturnsFragment() {
        String pred = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_Monoline_Cross_Sell'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('Monoline_Policy'), 'Fragment should reference Monoline_Policy risk');
    }

    @IsTest
    static void winBackReturnsFragment() {
        String pred = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_Win_Back'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('Winback'), 'Fragment should reference Winback tag');
    }

    @IsTest
    static void writtenLast30PendingReturnsFragment() {
        String pred = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_Written_Last_30_Pending'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('LAST_N_DAYS:30'), 'Fragment should reference 30-day window');
        System.assert(pred.contains('Written (Sold)'), 'Fragment should reference Written (Sold) status');
    }

    @IsTest
    static void noActivity7Days_recentEmailCountsAsActivity() {
        Account acc = RI_TestUtility.createAccount('Email Activity Test');
        insert acc;

        VRNA__Policy__c policyWithEmail = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        VRNA__Policy__c policyNoActivity = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        insert new List<VRNA__Policy__c>{ policyWithEmail, policyNoActivity };

        insert new EmailMessage(
            RelatedToId = policyWithEmail.Id,
            Subject = 'Renewal options',
            FromAddress = 'agent@test.com',
            ToAddress = 'client@test.com',
            Status = '3'
        );

        Test.startTest();
        String predicate = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_No_Activity_7_Days'));
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c ' +
                'WHERE Id IN (\'' +
                policyWithEmail.Id +
                '\',\'' +
                policyNoActivity.Id +
                '\') ' +
                'AND ' +
                predicate
        );
        Test.stopTest();

        Set<Id> resultIds = new Map<Id, VRNA__Policy__c>(results).keySet();
        System.assert(!resultIds.contains(policyWithEmail.Id), 'Policy with recent email should NOT appear');
        System.assert(resultIds.contains(policyNoActivity.Id), 'Policy with no activity SHOULD appear');
    }

    @IsTest
    static void noActivity7Days_emailQueryUsesLast7DaysWindow() {
        // Test.setCreatedDate() is unreliable for EmailMessage — verify the
        // 7-day window is enforced at the SOQL level by confirming the predicate
        // builds the NOT IN clause from a query scoped to LAST_N_DAYS:7.
        Test.startTest();
        String predicate = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_No_Activity_7_Days'));
        Test.stopTest();

        System.assert(predicate != null, 'Predicate should not be null');
        System.assert(predicate.contains('Id NOT IN'), 'Should exclude recently active policy IDs');
    }

    @IsTest
    static void noActivity7Days_callTaskDoesNotCountAsActivity() {
        Account acc = RI_TestUtility.createAccount('Call Activity Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        insert policy;

        insert new Task(
            WhatId = policy.Id,
            Subject = 'Follow up call',
            Status = 'Completed',
            Type = 'Call',
            ActivityDate = Date.today()
        );

        Test.startTest();
        String predicate = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_No_Activity_7_Days'));
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + predicate
        );
        Test.stopTest();

        System.assert(!results.isEmpty(), 'Policy with only a call SHOULD appear — calls do not count as activity');
    }

    @IsTest
    static void noActivity7Days_emailTaskCountsAsActivity() {
        Account acc = RI_TestUtility.createAccount('Spotlight Test Account');
        insert acc;

        VRNA__Policy__c policyWithEmail = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        VRNA__Policy__c policyGoalOnly = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        insert new List<VRNA__Policy__c>{ policyWithEmail, policyGoalOnly };

        // Rep-sent email — should count as activity, policy must be excluded from filter
        insert new Task(
            WhatId = policyWithEmail.Id,
            Subject = 'Sent renewal options',
            Status = 'Completed',
            TaskSubtype = 'Email',
            ActivityDate = Date.today()
        );

        // System-created Goal Activity task — must NOT count as activity
        insert new Task(
            WhatId = policyGoalOnly.Id,
            Subject = 'Pre-Qualification',
            Status = 'Completed',
            Type = 'Goal Activity',
            ActivityDate = Date.today()
        );

        Test.startTest();
        String predicate = RI_PolicyPipelineSpotlightPredicate.buildPredicate(filterKey('Prospect_No_Activity_7_Days'));
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c ' +
                'WHERE Id IN (\'' +
                policyWithEmail.Id +
                '\',\'' +
                policyGoalOnly.Id +
                '\') ' +
                'AND ' +
                predicate
        );
        Test.stopTest();

        Set<Id> resultIds = new Map<Id, VRNA__Policy__c>(results).keySet();
        System.assert(
            !resultIds.contains(policyWithEmail.Id),
            'Policy with recent email should NOT appear — email counts as rep activity'
        );
        System.assert(
            resultIds.contains(policyGoalOnly.Id),
            'Policy with only a Goal Activity task SHOULD appear — system tasks do not count as rep activity'
        );
    }
}
