@IsTest
private class RI_SpotlightAnalyticsLogger_TEST {
    @IsTest
    static void nullEventNameIsIgnored() {
        Test.startTest();
        RI_SpotlightAnalyticsLogger.logEvent(null, 'someFilter', 'Prospect', 'High', null);
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Spotlight_Analytics_Event__c], 'Null event should not insert');
    }

    @IsTest
    static void unknownEventNameIsIgnored() {
        Test.startTest();
        RI_SpotlightAnalyticsLogger.logEvent('not_an_event', 'f', 'Prospect', 'High', null);
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Spotlight_Analytics_Event__c], 'Unknown event should not insert');
    }

    @IsTest
    static void filterSelectedCreatesRecord() {
        Test.startTest();
        RI_SpotlightAnalyticsLogger.logEvent('filter_selected', 'newNotices7Days', 'Cancellation', 'High', null);
        Test.stopTest();

        List<Spotlight_Analytics_Event__c> events = [
            SELECT Event_Name__c, Filter_Key__c, Pipeline__c, Urgency__c
            FROM Spotlight_Analytics_Event__c
        ];
        System.assertEquals(1, events.size(), 'One analytics event should be created');
        System.assertEquals('filter_selected', events[0].Event_Name__c);
        System.assertEquals('newNotices7Days', events[0].Filter_Key__c);
        System.assertEquals('Cancellation', events[0].Pipeline__c);
        System.assertEquals('High', events[0].Urgency__c);
    }

    @IsTest
    static void filterDeselectedCreatesRecord() {
        Test.startTest();
        RI_SpotlightAnalyticsLogger.logEvent('filter_deselected', 'winBack', 'Prospect', null, null);
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Spotlight_Analytics_Event__c]);
    }

    @IsTest
    static void recordOpenedCreatesRecordWithId() {
        Test.startTest();
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        RI_SpotlightAnalyticsLogger.logEvent('record_opened', null, 'Renewal', null, fakeId);
        Test.stopTest();

        List<Spotlight_Analytics_Event__c> events = [SELECT Record_Id__c FROM Spotlight_Analytics_Event__c];
        System.assertEquals(1, events.size());
        System.assertEquals(String.valueOf(fakeId), events[0].Record_Id__c);
    }

    @IsTest
    static void bannerDismissedCreatesRecord() {
        Test.startTest();
        RI_SpotlightAnalyticsLogger.logEvent('banner_dismissed', 'someKey', 'Prospect', 'Low', null);
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Spotlight_Analytics_Event__c]);
    }

    @IsTest
    static void learnMoreClickedCreatesRecord() {
        Test.startTest();
        RI_SpotlightAnalyticsLogger.logEvent('learn_more_clicked', 'someKey', 'Renewal', 'Moderate', null);
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Spotlight_Analytics_Event__c]);
    }
}
