@IsTest
private class RI_RMPayloadGenerator_TEST {
    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    private static Quote_Request__c hydrate(Quote_Request__c q) {
        return [
            SELECT
                Id,
                JSON_Payload__c,
                Line_of_Business_Type__c,
                Quoting_State__c,
                Carrier_Codes__c,
                Quick_Quote__c,
                Property__c,
                Policy__c,
                Policy__r.VRNA__Account__c,
                Policy__r.VRNA__Effective_Date__c,
                Policy__r.Risk_Address__Street__s,
                Policy__r.Risk_Address__City__s,
                Policy__r.Risk_Address__StateCode__s,
                Policy__r.Risk_Address__PostalCode__s,
                Policy__r.Risk_Address_County__c
            FROM Quote_Request__c
            WHERE Id = :q.Id
        ];
    }

    @IsTest
    static void buildNopayloadBuildsbaseline() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c q = hydrate(RI_RMTestDataFactory.newHomeQuoteRequest(p.Id));

        Test.startTest();
        String payload = new RI_RMPayloadGenerator()
            .setQuestions(new List<RI_RMQuestionWrapper>())
            .setQuoteRequest(q)
            .build();
        Test.stopTest();

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(payload);
        System.assert(body.containsKey('policyData'));
        System.assert(body.containsKey('carriers'));
        System.assert(body.containsKey('address'));
    }

    @IsTest
    static void buildExistingpayloadMergesquestionanswers() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c q = RI_RMTestDataFactory.newQuoteRequestWithPayload(
            p.Id,
            RI_RMTestDataFactory.LOB_HOME,
            RI_RMTestDataFactory.DEFAULT_STATE,
            '{"policyData":{"existing":"value"}}'
        );
        Quote_Request__c hyd = hydrate(q);

        Test.startTest();
        String payload = new RI_RMPayloadGenerator()
            .setQuestions(new List<RI_RMQuestionWrapper>())
            .setQuoteRequest(hyd)
            .build();
        Test.stopTest();

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(payload);
        Map<String, Object> pd = (Map<String, Object>) body.get('policyData');
        System.assertEquals('value', pd.get('existing'));
    }

    @IsTest
    static void buildFinalsubmissionEmitsprismnextshape() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c q = RI_RMTestDataFactory.newQuoteRequestWithPayload(
            p.Id,
            RI_RMTestDataFactory.LOB_HOME,
            RI_RMTestDataFactory.DEFAULT_STATE,
            '{"policyData":{"x":1}}'
        );
        Quote_Request__c hyd = hydrate(q);

        Test.startTest();
        String payload = new RI_RMPayloadGenerator()
            .setQuestions(new List<RI_RMQuestionWrapper>())
            .setQuoteRequest(hyd)
            .setUseExistingPolicyData(true)
            .setBuildForQuoteSubmission(true)
            .build();
        Test.stopTest();

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(payload);
        // prism-next shape: policyData nested under LOB section, statusOfTransaction at root.
        System.assert(body.containsKey(RI_RMTestDataFactory.LOB_HOME.toLowerCase()));
        System.assert(body.containsKey('statusOfTransaction'));
    }

    @IsTest
    static void setQuestionsAcceptsnull() {
        RI_RMPayloadGenerator g = new RI_RMPayloadGenerator().setQuestions(null);
        System.assertNotEquals(null, g);
    }
}
