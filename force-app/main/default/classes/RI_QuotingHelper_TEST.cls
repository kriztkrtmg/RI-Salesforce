@IsTest
private class RI_QuotingHelper_TEST {

    @IsTest
    static void testCreateQuoteSuccess() {
        Account account = RI_TestUtility.createAccount('Account A');
        insert account;
        
        Contact cont = RI_TestUtility.createContact();
        insert cont;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Policy_Type__c = 'Accident';
        policy.VRNA__Account__c = account.Id;
        policy.Primary_Contact__c = cont.Id;
        policy.Primary_Contact__r = cont;
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Policy__r = policy;
        insert quoteRequest;

        RI_QuoteSubmissionCalloutService.CarrierData carrierData = new RI_QuoteSubmissionCalloutService.CarrierData();
        carrierData.carrierName = 'ABC Insurance Company';
        carrierData.carrierCode = 'ABC';
        carrierData.carrierId = 'ABC12333';

        RI_QuoteSubmissionCalloutService.QuoteResultResponse quoteResultResponse = new RI_QuoteSubmissionCalloutService.QuoteResultResponse();
        quoteResultResponse.carrierData = carrierData;
        quoteResultResponse.transactionId = 'CarrierResult12345';
        quoteResultResponse.amountPremium = 123200;
        quoteResultResponse.amountPremiumTotal = 123440;
        quoteResultResponse.bridgeURL = 'https://abcinsurance.com/bridge';
        quoteResultResponse.policyTerm = 'THREE MONTHS';
        quoteResultResponse.bindable = true;
        quoteResultResponse.quoteResultStatus = 'Quoting';
        quoteResultResponse.statusText = 'Quoting';
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse flattenedResponse =
                new RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse(quoteResultResponse);

        Quote__c createdQuote = null;
        Test.startTest();
        createdQuote = RI_QuotingHelper.createQuote(quoteRequest, flattenedResponse);
        Test.stopTest();

        System.assertNotEquals(null, createdQuote, 'Created Quote failed to be populated.');
        System.assertEquals(false, String.isBlank(createdQuote.Name), 'Quote name was not created.');
        System.assertEquals(quoteResultResponse.transactionId, createdQuote.Transaction_Id__c, 'Transaction Id does not match.');
        System.assertEquals(quoteResultResponse.bridgeURL, createdQuote.Bridge_URL__c, 'Bridge URL does not match.');
        System.assertEquals(quoteResultResponse.amountPremiumTotal, createdQuote.Expected_Premium__c, 'Premium does not match.');
        System.assertEquals(quoteResultResponse.policyTerm, createdQuote.Policy_Term__c, 'Policy Term does not match.');
        //System.assertEquals(RI_QuotingHelper.QUOTE_RECORD_TYPE_ID_PERSONAL, createdQuote.RecordTypeId, 'Record Type does not match.');
        //System.assertEquals(opty.Id, createdQuote.OpportunityId, 'OpportunityId does not match.');
        //contactId is removed from the Quote object as the dependency from the contact is removed now.
        //System.assertEquals(cont.Id, createdQuote.ContactId, 'ContactId does not match.');
        System.assertEquals(RI_QuotingHelper.CARRIER, createdQuote.Quoting_with__c, 'Quoting with does not match.');
        System.assertEquals(quoteRequest.Id, createdQuote.Quote_Request__c, 'Quote Request does not match.');
        System.assert(String.isNotBlank(createdQuote.Carrier_Response__c), 'Carrier Response field is blank.');
    }

    @IsTest
    static void testCreateQuoteLongBridgeURLSuccess() {
        Account account = RI_TestUtility.createAccount('Account A');
        insert account;
        
        Contact cont = RI_TestUtility.createContact();
        cont.Id = null;
        insert cont;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        policy.Primary_Contact__c = cont.Id;
        policy.Primary_Contact__r = cont;
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Policy__r = policy;
        insert quoteRequest;

        RI_QuoteSubmissionCalloutService.CarrierData carrierData = new RI_QuoteSubmissionCalloutService.CarrierData();
        carrierData.carrierName = 'ABC Insurance Company';
        carrierData.carrierCode = 'ABC';
        carrierData.carrierId = 'ABC12333';

        RI_QuoteSubmissionCalloutService.QuoteResultResponse quoteResultResponse = new RI_QuoteSubmissionCalloutService.QuoteResultResponse();
        quoteResultResponse.carrierData = carrierData;
        quoteResultResponse.transactionId = 'CarrierResult12345';
        quoteResultResponse.amountPremium = 123200;
        quoteResultResponse.amountPremiumTotal = 123440;
        quoteResultResponse.bridgeURL = 'https://abcinsurance.com/bridge?insertsuperlongURLthatissomanycharacterslongweneedtosetafullbridgeURLinsteadoftheurlfield.itissooooooooooooolongTest123456789extralongURLthatismorethan255charactersbecausethatisaSalesforcelimitationandtheydonotlikehavingURLsofmorethan255chars';
        quoteResultResponse.policyTerm = 'THREE MONTHS';
        quoteResultResponse.bindable = true;
        quoteResultResponse.quoteResultStatus = 'Quoting';
        quoteResultResponse.statusText = 'Quoting';
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse flattenedResponse =
                new RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse(quoteResultResponse);

        Quote__c createdQuote = null;
        Test.startTest();
        createdQuote = RI_QuotingHelper.createQuote(quoteRequest, flattenedResponse);
        Test.stopTest();

        System.assertNotEquals(null, createdQuote, 'Created Quote failed to be populated.');
        System.assertEquals(false, String.isBlank(createdQuote.Name), 'Quote name was not created.');
        System.assertEquals(quoteResultResponse.transactionId, createdQuote.Transaction_Id__c, 'Transaction Id does not match.');
        System.assertEquals(quoteResultResponse.bridgeURL, createdQuote.Full_Bridge_URL__c, 'Full Bridge URL does not match.');
        System.assertEquals(quoteResultResponse.amountPremiumTotal, createdQuote.Expected_Premium__c, 'Premium does not match.');
        System.assertEquals(quoteResultResponse.policyTerm, createdQuote.Policy_Term__c, 'Policy Term does not match.');
        //System.assertEquals(RI_QuotingHelper.QUOTE_RECORD_TYPE_ID_PERSONAL, createdQuote.RecordTypeId, 'Record Type does not match.');
        //System.assertEquals(opty.Id, createdQuote.OpportunityId, 'OpportunityId does not match.');
        //contactId is removed from the Quote object as the dependency from the contact is removed now.
        //System.assertEquals(cont.Id, createdQuote.ContactId, 'ContactId does not match.');
        System.assertEquals(RI_QuotingHelper.CARRIER, createdQuote.Quoting_with__c, 'Quoting with does not match.');
        System.assertEquals(quoteRequest.Id, createdQuote.Quote_Request__c, 'Quote Request does not match.');
        System.assert(String.isNotBlank(createdQuote.Carrier_Response__c), 'Carrier Response field is blank.');
    }

    @IsTest
    static void testSaveDriversForOppNewDrivers() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects('Driver__c');
        Contact cont = RI_TestUtility.createContact();
        cont.Id = null;
        cont.AccountId = account.Id;
        insert cont;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        policy.Primary_Contact__c = cont.Id;
        policy.VRNA__Account__c = account.Id;
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Policy__r = policy;
        insert quoteRequest;

        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = getQuestionWrappers('Driver__c');
        entries.put('testName', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveDriversForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id, Date_of_Birth__c, First_Name__c, Good_Driver__c FROM Driver__c];

        System.assertEquals(1, drivers.size(), 'New Driver was not inserted.');
        System.assertEquals(true, String.isNotBlank(drivers[0].First_Name__c), 'First Name not populated.');
        System.assertEquals(true, drivers[0].Good_Driver__c, 'Good Driver not populated.');
    }

    @IsTest
    static void testSaveDriversForOppExistingDriver() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects('Driver__c');
        Contact cont = RI_TestUtility.createContact();
        cont.Id = null;
        cont.AccountId = account.Id;
        insert cont;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Policy_Type__c = 'Accident';
        policy.Primary_Contact__c = cont.Id;
        policy.VRNA__Account__c = account.Id;
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Policy__r = policy;
        insert quoteRequest;

        Driver__c driver = new Driver__c();
        driver.First_Name__c = 'TestFirst';
        driver.Last_Name__c = 'TestLast';
        driver.Date_of_Birth__c = Date.today().addDays(-15);
        driver.Account__c = account.Id;
        driver.Name = '123';
        insert driver;

        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = getQuestionWrappers('Driver__c');
        entries.put('123', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveDriversForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id, Date_of_Birth__c, First_Name__c, Good_Driver__c FROM Driver__c];

        System.assertEquals(1, drivers.size(), 'New Driver should not be inserted.');
        System.assertEquals(driver.First_Name__c, drivers[0].First_Name__c, 'First Name does not match.');
        System.assertEquals(true, drivers[0].Good_Driver__c, 'Good Driver not updated.');
    }

    @IsTest
    static void testSaveVehiclesForOppNewVehicles() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects('Vehicle__c');
        Contact cont = RI_TestUtility.createContact();
        cont.Id = null;
        cont.AccountId = account.Id;
        insert cont;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Policy_Type__c = 'Accident';
        policy.Primary_Contact__c = cont.Id;
        policy.VRNA__Account__c = account.Id;
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Policy__r = policy;
        insert quoteRequest;

        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = getQuestionWrappers('Vehicle__c');
        entries.put('mazda', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveVehiclesForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id, Annual_Mileage__c, Anti_Lock_Brakes__c, Unique_Key__c FROM Vehicle__c];

        System.assertEquals(1, vehicles.size(), 'New vehicle was not inserted.');
        System.assertEquals(123, vehicles[0].Annual_Mileage__c, 'Annual Mileage not populated.');
        System.assertEquals(false, vehicles[0].Anti_Lock_Brakes__c, 'Anti Lock Brakes not populated.');
    }

    @IsTest
    static void testSaveVehiclesForOppExistingVehicle() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects('Vehicle__c');
        Contact cont = RI_TestUtility.createContact();
        cont.AccountId = account.Id;
        cont.Id = null;
        insert cont;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.Primary_Contact__c = cont.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        policy.VRNA__Account__c = account.Id;
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Policy__r = policy;
        insert quoteRequest;

        Vehicle__c vehicle = new Vehicle__c();
        vehicle.Unique_Key__c = 'mazda';
        vehicle.VIN__c = 'ABCDEF1234';
        vehicle.Account__c = account.Id;
        insert vehicle;

        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = getQuestionWrappers('Vehicle__c');
        entries.put('mazda', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveVehiclesForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id, Annual_Mileage__c, Anti_Lock_Brakes__c, Unique_Key__c FROM Vehicle__c];

        System.assertEquals(1, vehicles.size(), 'New vehicle should not be inserted.');
        System.assertEquals(123, vehicles[0].Annual_Mileage__c, 'Annual Mileage was not updated.');
        System.assertEquals(false, vehicles[0].Anti_Lock_Brakes__c, 'Anti Lock Brakes was not updated.');

    }

    @IsTest
    static void testConvertSalesforceFieldByTypeDate() {
        Date today = Date.today();
        String dateString = String.valueOf(Date.today());
        Object returnedObject;

        Test.startTest();
        returnedObject = RI_QuotingHelper.convertSalesforceFieldByType('date', dateString);
        Test.stopTest();

        System.assert(returnedObject instanceof Date);
        System.assertEquals(today, returnedObject, 'Object is formatted as a date.');
    }

    @IsTest
    static void testConvertSalesforceFieldByTypeCurrency() {
        Integer answer = 123;
        Object returnedObject;

        Test.startTest();
        returnedObject = RI_QuotingHelper.convertSalesforceFieldByType('currency', answer);
        Test.stopTest();

        System.assert(returnedObject instanceof Decimal);
        System.assertEquals(Decimal.valueOf(123), returnedObject, 'Object is formatted as a date.');
    }

    @IsTest
    static void testConvertSalesforceFieldByTypeOther() {
        String answer = 'NO';
        Object returnedObject;

        Test.startTest();
        returnedObject = RI_QuotingHelper.convertSalesforceFieldByType('boolean', answer);
        Test.stopTest();

        System.assert(returnedObject instanceof Boolean);
        System.assertEquals(false, returnedObject, 'Object is formatted as a date.');
    }

    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(String objectType){
        if (objectType.contains('Driver__c')) {
            Quote_Field_Definition__mdt qfd3 = new Quote_Field_Definition__mdt();
            qfd3.Question_Id__c = 'SAGEPL0108';
            qfd3.SF_Field__c = 'Date_of_Birth__c';
            qfd3.sObject_Source__c = 'Driver__c';
            qfd3.Quote_Type__c = 'AUTO';
            qfd3.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd4 = new Quote_Field_Definition__mdt();
            qfd4.Question_Id__c = 'SAGE_PLAUTO_00010';
            qfd4.SF_Field__c = 'First_Name__c';
            qfd4.sObject_Source__c = 'Driver__c';
            qfd4.Quote_Type__c = 'AUTO';
            qfd4.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd5 = new Quote_Field_Definition__mdt();
            qfd5.Question_Id__c = 'SAGEPL0044';
            qfd5.SF_Field__c = 'Good_Driver__c';
            qfd5.sObject_Source__c = 'Driver__c';
            qfd5.Quote_Type__c = 'AUTO';
            qfd5.Category__c = 'Driver';
            Quote_Field_Definition__mdt qfd6 = new Quote_Field_Definition__mdt();
            qfd6.Question_Id__c = 'SAGE_PLAUTO_00012';
            qfd6.SF_Field__c = 'Last_Name__c';
            qfd6.sObject_Source__c = 'Driver__c';
            qfd6.Quote_Type__c = 'AUTO';
            qfd6.Category__c = 'Driver';
            return new List<Quote_Field_Definition__mdt>{qfd3, qfd4, qfd5, qfd6};
        } else if (objectType.contains('Vehicle__c')) {
            Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
            qfd.Question_Id__c = 'SAGEPL0040';
            qfd.SF_Field__c = 'Annual_Mileage__c';
            qfd.sObject_Source__c = 'Vehicle__c';
            qfd.Quote_Type__c = 'AUTO';
            qfd.Category__c = 'Vehicle';
            Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
            qfd2.Question_Id__c = 'SAGEPL0041';
            qfd2.SF_Field__c = 'Anti_Lock_Brakes__c';
            qfd2.sObject_Source__c = 'Vehicle__c';
            qfd2.Quote_Type__c = 'AUTO';
            qfd2.Category__c = 'Vehicle';
            return new List<Quote_Field_Definition__mdt>{qfd, qfd2};
        }
        return new List<Quote_Field_Definition__mdt>();
    }

    static List<RI_QuestionWrapper> getQuestionWrappers(String objectType) {
        List<RI_QuestionWrapper> questionWrappers = new List<RI_QuestionWrapper>();
        if (objectType.contains('Driver__c')) {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'date';
            questionWrapper.sfObjectFieldSource = 'Date_of_Birth__c';
            questionWrapper.sourceObjectType = 'Driver__c';
            questionWrapper.questionId = 'SAGEPL0108';
            questionWrapper.answer = String.valueOf(Date.today().addDays(-15));
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'text';
            questionWrapper2.sfObjectFieldSource = 'First_Name__c';
            questionWrapper2.sourceObjectType = 'Driver__c';
            questionWrapper2.questionId = 'SAGE_PLAUTO_00010';
            questionWrapper2.answer = 'TestFirst';
            questionWrappers.add(questionWrapper2);
            RI_QuestionWrapper questionWrapper3 = new RI_QuestionWrapper();
            questionWrapper3.inputType = 'boolean';
            questionWrapper3.sfObjectFieldSource = 'Good_Driver__c';
            questionWrapper3.sourceObjectType = 'Driver__c';
            questionWrapper3.questionId = 'SAGEPL0044';
            questionWrapper3.answer = 'YES';
            questionWrappers.add(questionWrapper3);
            RI_QuestionWrapper questionWrapper4 = new RI_QuestionWrapper();
            questionWrapper4.inputType = 'text';
            questionWrapper4.sfObjectFieldSource = 'Last_Name__c';
            questionWrapper4.sourceObjectType = 'Driver__c';
            questionWrapper4.questionId = 'SAGE_PLAUTO_00012';
            questionWrapper4.answer = 'TestLast';
            questionWrappers.add(questionWrapper4);
        } else if (objectType.contains('Vehicle__c')) {
            RI_QuestionWrapper questionWrapper = new RI_QuestionWrapper();
            questionWrapper.inputType = 'integer';
            questionWrapper.sfObjectFieldSource = 'Annual_Mileage__c';
            questionWrapper.sourceObjectType = 'Vehicle__c';
            questionWrapper.questionId = 'SAGEPL0040';
            questionWrapper.answer = 123;
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'boolean';
            questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
            questionWrapper2.sourceObjectType = 'Vehicle__c';
            questionWrapper2.questionId = 'SAGEPL0041';
            questionWrapper2.answer = 'NO';
            questionWrappers.add(questionWrapper2);
        }

        return questionWrappers;
    }
}