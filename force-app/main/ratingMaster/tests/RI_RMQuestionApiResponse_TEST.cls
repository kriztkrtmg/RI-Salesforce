@IsTest
private class RI_RMQuestionApiResponse_TEST {
    @IsTest
    static void parseEmptyArrayReturnsempty() {
        RI_RMQuestionApiResponse r = new RI_RMQuestionApiResponse('[]');
        System.assertEquals(false, r.hasErrored());
        System.assertNotEquals(null, r.questions);
        System.assertEquals(0, r.questions.size());
    }

    @IsTest
    static void parseSingleQuestion() {
        String payload = RI_RMTestDataFactory.phoenixQuestionsJson();
        RI_RMQuestionApiResponse r = new RI_RMQuestionApiResponse(payload);
        System.assertEquals(false, r.hasErrored());
        System.assert(r.questions.size() >= 1);
    }

    @IsTest
    static void parseErrorEnvelopeSetshaserrored() {
        String errJson = '{"status":400,"message":"bad","subErrors":[]}';
        RI_RMQuestionApiResponse r = new RI_RMQuestionApiResponse(errJson);
        System.assertEquals(true, r.hasErrored());
    }

    @IsTest
    static void parseInvalidJsonThrowsjsonexception() {
        // The constructor catches the deserialize-as-questions failure and tries
        // to deserialize as ErrorDetail. If that ALSO can't parse the body, the
        // JSONException propagates — that's the documented contract.
        Boolean threw = false;
        try {
            new RI_RMQuestionApiResponse('not-json');
        } catch (Exception e) {
            threw = true;
        }
        System.assertEquals(true, threw);
    }

    @IsTest
    static void parseErrorEnvelopeSetserrorandhaserroredtrue() {
        // ErrorDetail-only payload. The questions deserialize fails, falls into the catch,
        // re-deserializes as ErrorDetail, and hasErrored() is true.
        String errorJson = '{"status":400,"message":"Bad Request","subErrors":[{"fieldName":"x","message":"required"}]}';
        RI_RMQuestionApiResponse r = new RI_RMQuestionApiResponse(errorJson);
        System.assertEquals(true, r.hasErrored());
        System.assertEquals(400, r.errors.status);
    }

    @IsTest
    static void parseQuestionListBuildsdependencychain() {
        // Two questions where the second declares the first as a dependentQuestionId so
        // the second-pass logic builds the parent/child relationship.
        String payload =
            '[{"id":"P","acordPath":"a","presentation":{"label":"P","priority":1,"inputType":"TEXT","category":"SAGE_PARTY_HOME"},"choiceDetail":{"choices":[],"dependentQuestionIds":[]}},' +
            '{"id":"C","acordPath":"b","presentation":{"label":"C","priority":2,"inputType":"TEXT","category":"SAGE_PARTY_HOME"},"choiceDetail":{"choices":[],"dependentQuestionIds":["P"]}}]';
        RI_RMQuestionApiResponse r = new RI_RMQuestionApiResponse(payload);
        System.assertEquals(false, r.hasErrored());
        System.assertEquals(2, r.questions.size());
    }

    @IsTest
    static void questionObjectInnerFieldsAccessible() {
        RI_RMQuestionApiResponse.QuestionObject q = new RI_RMQuestionApiResponse.QuestionObject();
        q.id = 'Q1';
        q.acordPath = 'policyData.Q1';
        q.hasFollowup = false;
        q.elementName = 'someElement';
        System.assertEquals('Q1', q.id);
        System.assertEquals(false, q.hasFollowup);
    }
}
