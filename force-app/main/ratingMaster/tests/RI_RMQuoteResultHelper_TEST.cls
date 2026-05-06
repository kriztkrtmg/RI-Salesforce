@IsTest
private class RI_RMQuoteResultHelper_TEST {
    @TestSetup
    static void setup() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c qr = RI_RMTestDataFactory.newHomeQuoteRequest(p.Id);

        Account carrier = RI_RMTestDataFactory.newCarrierAccount();
        RI_RMTestDataFactory.newCarrierAttribute(
            carrier.Id,
            RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME
        );
    }

    @IsTest
    static void updateQuoteRequestAfterSubmitSetstransactionandstatus() {
        Quote_Request__c qr = [SELECT Id FROM Quote_Request__c LIMIT 1];
        Test.startTest();
        RI_RMQuoteResultHelper.updateQuoteRequestAfterSubmit(qr.Id, '{"a":1}', 'tx-123');
        Test.stopTest();
        Quote_Request__c reloaded = [SELECT Status__c, Transaction_Id__c, JSON_Payload__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assertEquals('Quote Submitted', reloaded.Status__c);
        System.assertEquals('tx-123', reloaded.Transaction_Id__c);
    }

    @IsTest
    static void updateFloodQuoteRequestAfterSubmitStampscarriercodesandquickquote() {
        Quote_Request__c qr = [SELECT Id FROM Quote_Request__c LIMIT 1];
        Test.startTest();
        RI_RMQuoteResultHelper.updateFloodQuoteRequestAfterSubmit(
            qr.Id, '{"x":1}', 'tx-2', RI_RMTestDataFactory.CARRIER_CODE_NEPTUNE, true
        );
        Test.stopTest();
        Quote_Request__c reloaded = [SELECT Carrier_Codes__c, Quick_Quote__c, Status__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assertEquals(RI_RMTestDataFactory.CARRIER_CODE_NEPTUNE, reloaded.Carrier_Codes__c);
        System.assertEquals(true, reloaded.Quick_Quote__c);
        System.assertEquals('Quote Submitted', reloaded.Status__c);
    }

    @IsTest
    static void updateQuoteRequestWithResultsSetsratingresponse() {
        Quote_Request__c qr = [SELECT Id FROM Quote_Request__c LIMIT 1];
        Test.startTest();
        RI_RMQuoteResultHelper.updateQuoteRequestWithResults(qr.Id, '[{"r":1}]');
        Test.stopTest();
        Quote_Request__c reloaded = [SELECT Status__c, Rating_Response__c, Quote_Finished_Date__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assertEquals('Quote Results Received', reloaded.Status__c);
        System.assertEquals('[{"r":1}]', reloaded.Rating_Response__c);
    }

    @IsTest
    static void createProposedCarriersNoratingresponseNoop() {
        Quote_Request__c qr = [SELECT Id FROM Quote_Request__c LIMIT 1];
        // Rating_Response__c is blank — method should early-return
        Test.startTest();
        RI_RMQuoteResultHelper.createProposedCarriers(qr.Id, new List<String>{ RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS });
        Test.stopTest();
        System.assertEquals(0, [SELECT count() FROM Proposed_Carrier__c WHERE Quote_Request__c = :qr.Id]);
    }

    @IsTest
    static void createProposedCarriersInsertsformatchingcodes() {
        Quote_Request__c qr = [SELECT Id, Quoting_State__c, Line_of_Business_Type__c FROM Quote_Request__c LIMIT 1];
        // Inject a rating-response shape compatible with deserialization
        String response = '[{"carrierCode":"' + RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS +
            '","carrierName":"Travelers","quoteResultStatus":"Quoted","amountPremiumTotal":1000,"policyTerm":"12 Months"}]';
        qr.Rating_Response__c = response;
        update qr;

        Test.startTest();
        RI_RMQuoteResultHelper.createProposedCarriers(qr.Id, new List<String>{ RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS });
        Test.stopTest();

        List<Proposed_Carrier__c> rows = [SELECT Id, Policy_Term__c, Premium__c, Source__c, Status__c, Quoting_Carrier_Code__c FROM Proposed_Carrier__c WHERE Quote_Request__c = :qr.Id];
        System.assertEquals(1, rows.size());
        System.assertEquals(RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS, rows[0].Quoting_Carrier_Code__c);
        // Term gets normalized to digits-only
        System.assertEquals('12', rows[0].Policy_Term__c);
        System.assertEquals('Quoting Tool', rows[0].Source__c);
        System.assertEquals('Received from Carrier', rows[0].Status__c);
    }

    @IsTest
    static void createProposedCarriersNomatchingcodesSkips() {
        Quote_Request__c qr = [SELECT Id FROM Quote_Request__c LIMIT 1];
        qr.Rating_Response__c = '[{"carrierCode":"OTHER","quoteResultStatus":"Quoted","amountPremiumTotal":1,"policyTerm":"6"}]';
        update qr;

        Test.startTest();
        RI_RMQuoteResultHelper.createProposedCarriers(qr.Id, new List<String>{ RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS });
        Test.stopTest();

        System.assertEquals(0, [SELECT count() FROM Proposed_Carrier__c WHERE Quote_Request__c = :qr.Id]);
    }
}
