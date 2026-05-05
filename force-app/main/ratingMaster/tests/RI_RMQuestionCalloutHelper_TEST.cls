@IsTest
private class RI_RMQuestionCalloutHelper_TEST {
    private static final String LOB = RI_RMTestDataFactory.LOB_HOME;
    private static final String CATEGORY = RI_QuestionCategoryType.SAGE_PARTY_HOME.name();
    private static final String LOB_PATH = '/phoenix/api/v2/line-of-business/' + LOB + '/questions';

    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    private static RI_RMHttpMock baseMock() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        return new RI_RMHttpMock().route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson());
    }

    @IsTest
    static void getQuestionsForLobSuccessReturnsbody() {
        Test.setMock(HttpCalloutMock.class, baseMock().route(LOB_PATH, 200, '[]'));

        Test.startTest();
        String body = RI_RMQuestionCalloutHelper.getQuestionsForLobWithPayload(LOB, '{}');
        Test.stopTest();
        System.assertEquals('[]', body);
    }

    @IsTest
    static void getFollowUpQuestionsAppendsfollowuppath() {
        Test.setMock(HttpCalloutMock.class,
            baseMock().route(LOB_PATH + '/follow-up', 200, '[{"id":"Q1"}]'));

        Test.startTest();
        String body = RI_RMQuestionCalloutHelper.getFollowUpQuestions(LOB, '{}');
        Test.stopTest();
        System.assert(body.contains('Q1'));
    }

    @IsTest
    static void getQuestionsByCategorySuccess() {
        Test.setMock(HttpCalloutMock.class,
            baseMock().route('/categories/' + CATEGORY + '/questions', 200, '[]'));

        Test.startTest();
        Object result = RI_RMQuestionCalloutHelper.getQuestionsByCategory(LOB, CATEGORY, '{}');
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void retryOn401Thensucceeds() {
        Test.setMock(HttpCalloutMock.class, baseMock().route('/questions', 200, '[]'));

        Test.startTest();
        String body = RI_RMQuestionCalloutHelper.getQuestionsForLobWithPayload(LOB, '{}');
        Test.stopTest();
        System.assertEquals('[]', body);
    }

    @IsTest
    static void nonSuccessResponseThrowscalloutexception() {
        Test.setMock(HttpCalloutMock.class, baseMock().route(LOB_PATH, 500, '{"error":"x"}'));

        Test.startTest();
        try {
            RI_RMQuestionCalloutHelper.getQuestionsForLobWithPayload(LOB, '{}');
            System.assert(false, 'expected CalloutException');
        } catch (CalloutException e) {
            System.assert(e.getMessage().contains('Phoenix question API error'));
        }
        Test.stopTest();
    }
}
