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

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');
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
        List<RI_QuestionWrapper> questionWrappers = RI_TestUtility.getQuestionWrappers('Driver__c');
        entries.put('testName', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveDriversForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id, Name FROM Driver__c];

        System.assertEquals(1, drivers.size(), 'New Driver was not inserted.');
        System.assertEquals(true, String.isNotBlank(drivers[0].Name), 'First Name not populated.');
    }

    @IsTest
    static void testSaveDriversForOppExistingDriver() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');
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
        insert driver;

        String driverName = [SELECT Name FROM Driver__c WHERE Id =: driver.Id].Name;
        
        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = RI_TestUtility.getQuestionWrappers('Driver__c');
        entries.put(driverName, questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveDriversForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id, First_Name__c, Last_Name__c, Date_of_Birth__c FROM Driver__c];

        System.assertEquals(1, drivers.size(), 'New Driver should not be inserted.');
        System.assertEquals(driver.First_Name__c, drivers[0].First_Name__c, 'First Name does not match.');
    }

    @IsTest
    static void testSaveVehiclesForOppNewVehicles() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Vehicle__c');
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
        List<RI_QuestionWrapper> questionWrappers = RI_TestUtility.getQuestionWrappers('Vehicle__c');
        entries.put('mazda', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveVehiclesForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c];

        System.assertEquals(1, vehicles.size(), 'New vehicle was not inserted.');
    }

    @IsTest
    static void testSaveVehiclesForOppExistingVehicle() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Vehicle__c');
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
        vehicle.VIN__c  = '5J8TB1H58BA002459';
        vehicle.Account__c = account.Id;
        insert vehicle;

        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = RI_TestUtility.getQuestionWrappers('Vehicle__c');
        entries.put('mazda', questionWrappers);

        Test.startTest();
        RI_QuotingHelper.saveVehiclesForOpportunity(quoteRequest, entries);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id, Unique_Key__c FROM Vehicle__c];

        System.assertEquals(1, vehicles.size(), 'New vehicle should not be inserted.');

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

    @IsTest
    static void testSetCoveragePrefilledToTrue() {
        // Setup
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Is_coverage_prefilled__c = false;
        insert quoteRequest;

        // Test
        Test.startTest();
        RI_QuotingHelper.setCoveragePrefilledToTrue(quoteRequest);
        Test.stopTest();

        // Verify
        Quote_Request__c updatedQuoteRequest = [SELECT Id, Is_coverage_prefilled__c FROM Quote_Request__c WHERE Id = :quoteRequest.Id];
        System.assertEquals(true, updatedQuoteRequest.Is_coverage_prefilled__c, 'Coverage prefilled flag should be set to true');
    }

    @IsTest
    static void testSetCoveragePrefilledToTrueNoUpdatePermission() {
        // Setup
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Is_coverage_prefilled__c = false;
        insert quoteRequest;

        // Create a user without update permissions
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User u = new User(
            Username = 'testuser@testorg.com',
            Email = 'testuser@testorg.com',
            LastName = 'Testing',
            Alias = 'tuser',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id
        );
        insert u;

        // Test
        Test.startTest();
        System.runAs(u) {
            RI_QuotingHelper.setCoveragePrefilledToTrue(quoteRequest);
        }
        Test.stopTest();

        // Verify
        Quote_Request__c updatedQuoteRequest = [SELECT Id, Is_coverage_prefilled__c FROM Quote_Request__c WHERE Id = :quoteRequest.Id];
        System.assertEquals(false, updatedQuoteRequest.Is_coverage_prefilled__c, 'Coverage prefilled flag should remain false due to insufficient permissions');
    }

    @IsTest
    static void testPreFillCoverageValues() {
        // Setup
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Is_coverage_prefilled__c = false;
        insert quoteRequest;

        // Create test questions
        List<RI_QuestionWrapper> questions = new List<RI_QuestionWrapper>();
        RI_QuestionWrapper question1 = new RI_QuestionWrapper();
        question1.questionId = 'TEST_QUESTION_1';
        question1.inputType = 'CURRENCY';
        questions.add(question1);

        RI_QuestionWrapper question2 = new RI_QuestionWrapper();
        question2.questionId = 'TEST_QUESTION_2';
        question2.inputType = 'BOOLEAN';
        questions.add(question2);

        // Mock coverage values
        Map<String, String> mockCoverageValues = new Map<String, String>{
            'TEST_FIELD_1' => '1000',
            'TEST_FIELD_2' => 'YES'
        };

        // Mock coverage mapping rule
        Map<String, String> mockCoverageMappingRule = new Map<String, String>{
            'TEST_FIELD_1' => 'TEST_QUESTION_1',
            'TEST_FIELD_2' => 'TEST_QUESTION_2'
        };

        // Set up mocks
        Test.setMock(RI_Coverage_Extractor.class, new RI_Coverage_ExtractorMock(mockCoverageValues));
        Test.setMock(RI_SobjectToQuotingToolCoverageRule.class, new RI_SobjectToQuotingToolCoverageRuleMock(mockCoverageMappingRule));
        Test.setMock(RI_CoverageMapperUtility.class, new RI_CoverageMapperUtilityMock());

        // Test
        Test.startTest();
        RI_QuotingHelper.preFillCoverageValues(quoteRequest, questions);
        Test.stopTest();

        // Verify
        Quote_Request__c updatedQuoteRequest = [SELECT Id, Is_coverage_prefilled__c FROM Quote_Request__c WHERE Id = :quoteRequest.Id];
        System.assertEquals(true, updatedQuoteRequest.Is_coverage_prefilled__c, 'Coverage prefilled flag should be set to true');
        System.assertEquals('1000', questions[0].answer, 'First question should be prefilled with coverage value');
        System.assertEquals('true', questions[1].answer, 'Second question should be prefilled with coverage value');
    }

    @IsTest
    static void testPreFillCoverageValuesEmptyQuestions() {
        // Setup
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Is_coverage_prefilled__c = false;
        insert quoteRequest;

        // Test
        Test.startTest();
        RI_QuotingHelper.preFillCoverageValues(quoteRequest, null);
        Test.stopTest();

        // Verify
        Quote_Request__c updatedQuoteRequest = [SELECT Id, Is_coverage_prefilled__c FROM Quote_Request__c WHERE Id = :quoteRequest.Id];
        System.assertEquals(false, updatedQuoteRequest.Is_coverage_prefilled__c, 'Coverage prefilled flag should remain false for null questions');
    }

    @IsTest
    static void testPreFillCoverageValuesNoCoverageValues() {
        // Setup
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Is_coverage_prefilled__c = false;
        insert quoteRequest;

        List<RI_QuestionWrapper> questions = new List<RI_QuestionWrapper>();
        RI_QuestionWrapper question = new RI_QuestionWrapper();
        question.questionId = 'TEST_QUESTION';
        questions.add(question);

        // Mock empty coverage values
        Test.setMock(RI_Coverage_Extractor.class, new RI_Coverage_ExtractorMock(new Map<String, String>()));

        // Test
        Test.startTest();
        RI_QuotingHelper.preFillCoverageValues(quoteRequest, questions);
        Test.stopTest();

        // Verify
        Quote_Request__c updatedQuoteRequest = [SELECT Id, Is_coverage_prefilled__c FROM Quote_Request__c WHERE Id = :quoteRequest.Id];
        System.assertEquals(false, updatedQuoteRequest.Is_coverage_prefilled__c, 'Coverage prefilled flag should remain false for no coverage values');
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    // Mock classes for testing
    private class RI_Coverage_ExtractorMock implements System.StubProvider {
        private Map<String, String> coverageValues;

        public RI_Coverage_ExtractorMock(Map<String, String> coverageValues) {
            this.coverageValues = coverageValues;
        }

        public Object handleMethodCall(Object stubbedObject, String stubbedMethodName, 
            Type returnType, List<Type> listOfParamTypes, List<Object> listOfArgs) {
            if (stubbedMethodName == 'getCoverageValues') {
                return coverageValues;
            }
            return null;
        }
    }
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private class RI_SobjectToQuotingToolCoverageRuleMock implements System.StubProvider {
        private Map<String, String> mappingRule;

        public RI_SobjectToQuotingToolCoverageRuleMock(Map<String, String> mappingRule) {
            this.mappingRule = mappingRule;
        }

        public Object handleMethodCall(Object stubbedObject, String stubbedMethodName, 
            Type returnType, List<Type> listOfParamTypes, List<Object> listOfArgs) {
            if (stubbedMethodName == 'getFullCoverageFieldsToQuotingToolMappingRule') {
                return mappingRule;
            }
            return null;
        }
    }
    
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private class RI_CoverageMapperUtilityMock implements System.StubProvider {
        public Object handleMethodCall(Object stubbedObject, String stubbedMethodName, 
            Type returnType, List<Type> listOfParamTypes, List<Object> listOfArgs) {
            if (stubbedMethodName == 'transformSalesforceToQuotingToolValue') {
                return listOfArgs[0]; // Return the input value as is
            }
            return null;
        }
    }

}