/**
 * @description Test class for RI_QuestionDisplayScreenSelector.
 *              Covers getAllQuestionScreens with quick-quote flag variations using mockedData.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_QuestionDisplayScreenSelector_TEST {
    @isTest
    static void testGetAllQuestionScreensNonQuickQuote() {
        Question_Display_Screen__mdt mockScreen = new Question_Display_Screen__mdt(
            MasterLabel = 'Test Screen',
            Lob__c = 'AUTO'
        );
        RI_QuestionDisplayScreenSelector.mockedData = new List<Question_Display_Screen__mdt>{ mockScreen };

        Quote_Request__c qr = new Quote_Request__c(Quick_Quote__c = false);

        Test.startTest();
        List<Question_Display_Screen__mdt> result = RI_QuestionDisplayScreenSelector.getAllQuestionScreens(qr);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 screen for non-quick-quote request');
        System.assertEquals('Test Screen', result[0].MasterLabel, 'Screen label mismatch');
    }

    @isTest
    static void testGetAllQuestionScreensQuickQuote() {
        Question_Display_Screen__mdt mockScreen = new Question_Display_Screen__mdt(
            MasterLabel = 'Quick Screen',
            Lob__c = 'AUTO',
            Quick_Quote__c = true
        );
        RI_QuestionDisplayScreenSelector.mockedData = new List<Question_Display_Screen__mdt>{ mockScreen };

        Quote_Request__c qr = new Quote_Request__c(Quick_Quote__c = true);

        Test.startTest();
        List<Question_Display_Screen__mdt> result = RI_QuestionDisplayScreenSelector.getAllQuestionScreens(qr);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 screen for quick-quote request');
        System.assertEquals('Quick Screen', result[0].MasterLabel, 'Quick screen label mismatch');
    }

    @isTest
    static void testGetAllQuestionScreensNoResults() {
        RI_QuestionDisplayScreenSelector.mockedData = new List<Question_Display_Screen__mdt>();

        Quote_Request__c qr = new Quote_Request__c(Quick_Quote__c = false);

        Test.startTest();
        List<Question_Display_Screen__mdt> result = RI_QuestionDisplayScreenSelector.getAllQuestionScreens(qr);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 screens when mock is empty');
    }

    @isTest
    static void testGetAllQuestionScreensBulk() {
        List<Question_Display_Screen__mdt> mockScreens = new List<Question_Display_Screen__mdt>();
        for (Integer i = 0; i < 200; i++) {
            mockScreens.add(new Question_Display_Screen__mdt(MasterLabel = 'Screen ' + i));
        }
        RI_QuestionDisplayScreenSelector.mockedData = mockScreens;

        Quote_Request__c qr = new Quote_Request__c(Quick_Quote__c = false);

        Test.startTest();
        List<Question_Display_Screen__mdt> result = RI_QuestionDisplayScreenSelector.getAllQuestionScreens(qr);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 mocked screens');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
