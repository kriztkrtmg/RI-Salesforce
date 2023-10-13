@SuppressWarnings( 'PMD.ApexUnitTestClassShouldHaveAsserts,PMD.ApexUnitTestShouldNotUseSeeAllDataTrue' )
@isTest
public  class RI_QuotingController_TEST {
    
    /*public static final String ALL_CARRIERS_RESPONSE = '[{"carrierCode":"LEMONADE","carrierName":"Lemonade","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://dashboard.lemonade.com/login#email","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_lemonade.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]}]},{"carrierCode":"FOREMOST","carrierName":"Foremost","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"http://client1.foremoststar.com/","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_foremost.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]}]},{"carrierCode":"ENCOMPASS","carrierName":"Encompass","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://dashboard.encompassinsurance.com/foragents","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_encompass.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]}]},{"carrierCode":"ALLSTATE","carrierName":"Allstate","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://agencyportal-st.allstate.com","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_allstate.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"OPENLY","carrierName":"Openly","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://staging.portal.openly.dev","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_openly.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]}]},{"carrierCode":"AIG","carrierName":"AIG","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://www.aig.com/home#","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_aig.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"AMELIAUNDERWRITERS","carrierName":"Amelia Underwriters","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://www2.virtualunderwriter.net/innovare/Logout.cfm","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_ameliaunderwriters.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"CHUBB","carrierName":"Chubb","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://agents.cabgen.com/login","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_chubb.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"DGA","carrierName":"DGA","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://dgainc.com/","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_dga.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"GATEWAYUNDERWRITERS","carrierName":"Gateway Underwriters","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://www.gua-stl.com/onlinequoting.html","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_gatewayunderwriters.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"NATIONALSECURITY","carrierName":"National Security Fire and Caualty (NSG)","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://www.nationalsecuritygroup.com/","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_nationalsecurity.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED","links":[]}]}]';
    
    @isTest
    static void getQuestionsTestFillFromDB(){
        Account account = TestUtility.createAccount('Test Account');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects();
        Contact cont = TestUtility.createContact();
        cont.Id = null;
        insert cont;

        Opportunity opty = TestUtility.createOpportunity(
            Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opty.Id = null;
        opty.Primary_Contact__c = cont.Id;
        insert opty;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.Policy__c = opty.Id;
        insert quoteRequest;

        Property__c property = new Property__c();
        property.Property_Street__c = '123 Main St';
        property.Property_City__c = 'Dallas';
        property.Property_State__c = 'TX';
        property.Property_Postal_Code__c = '75215';
        property.Account__c = account.Id;
        insert property;

        quoteRequest.Property__c = property.Id;
        update quoteRequest;

        List<RI_QuestionWrapper> questions;
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(RI_QuestionCalloutService_TEST.QUESTION_PAYLOAD);
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            questions = RI_QuotingController.saveAndGetQuestionsForCategory(quoteRequest.Id, 'SAGE_PARTY', new List<RI_QuestionWrapper>());
        }
        Test.stopTest();

        System.assert(!questions.isEmpty(), 'We expect questions to be returned');
        for(RI_QuestionWrapper wrapper : questions){
            if(wrapper.questionId == 'SAGEPL0040'){
                System.assertEquals(wrapper.answer, cont.FirstName, 'The answer should be pulled from the contact.');
                break;
            }
        }
    }

    @isTest
    static void getQuestionsTestFillFromPayload(){
        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects();

        String expectedValue = 'TEST_VALUE';
        //Test acordpath = "driver.firstName"
        Map<String, Object> driverData = new Map<String, Object>();
        driverData.put('firstName', expectedValue);
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('policyData', new Map<String, Object>{
            'driver' => driverData
        });
        
        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.JSON_Payload__c = JSON.serialize(payload);
        insert quoteRequest;

        List<RI_QuestionWrapper> questions;
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(RI_QuestionCalloutService_TEST.QUESTION_PAYLOAD);
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            questions = RI_QuotingController.saveAndGetQuestionsForCategory(quoteRequest.Id, 'SAGE_PARTY', new List<RI_QuestionWrapper>());
        }
        Test.stopTest();

        System.assert(!questions.isEmpty(), 'We expect questions to be returned');
        for(RI_QuestionWrapper wrapper : questions){
            if(wrapper.questionId == 'SAGEPL0040'){
                System.assertEquals(wrapper.answer, expectedValue, 'The answer should be pulled from the contact.');
                break;
            }
        }
    }

    @IsTest
    static void getCarriersForOpportunityAndLOBSuccess() {
        Contact contact = TestUtility.createContact();
        contact.Id = null;
        contact.MailingState = 'Texas';
        contact.MailingStateCode = 'TX';
        insert contact;

        Opportunity opportunity = TestUtility.createOpportunity(
            Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opportunity.Id = null;
        opportunity.Primary_Contact__c = contact.Id;
        insert opportunity;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.Policy__c = opportunity.Id;
        insert quoteRequest;

        Product2 product = TestUtility.createProduct(
            'HOME',
            'Homeowners'
        );
        product.Id = null;
        insert product;

        Map<String, List<RI_CarrierWrapper>> carrierWrappers;

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(ALL_CARRIERS_RESPONSE);
        
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);
        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        carrierWrappers = RI_QuotingPicklistController.getCarriersForOpportunityAndLOB(
            'HOME',
            quoteRequest.Id
        );
        Test.stopTest();

        System.assertEquals(2, carrierWrappers.size(), 'The size of map should be 2.');
    }

    @IsTest(SeeAllData=true)
    static void testSaveQuotesSuccess() {
        Contact contact = TestUtility.createContact();
        contact.Id = null;
        contact.MailingState = 'Texas';
        contact.MailingStateCode = 'TX';
        insert contact;

        Opportunity opportunity = TestUtility.createOpportunity(
            Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opportunity.Id = null;
        opportunity.Primary_Contact__c = contact.Id;
        insert opportunity;

        Pricebook2 pricebookStandard = [SELECT Id, IsActive FROM Pricebook2 WHERE IsStandard = TRUE LIMIT 1];
        if (!pricebookStandard.IsActive) {
            pricebookStandard.IsActive = true;
            update pricebookStandard;
        }

        Pricebook2 pricebook2 = new Pricebook2();
        pricebook2.Name = 'Renegade';
        pricebook2.IsActive = true;
        insert pricebook2;

        Id pricebookId = Test.getStandardPricebookId();

        Product2 product = TestUtility.createProduct(
            'HOME',
            'Homeowners'
        );
        product.Id = null;
        insert product;

        PricebookEntry standardPricebookEntry = new PricebookEntry();
        standardPricebookEntry.IsActive = true;
        standardPricebookEntry.Pricebook2Id = pricebookId;
        standardPricebookEntry.Product2Id = product.Id;
        standardPricebookEntry.Product2 = product;
        standardPricebookEntry.UnitPrice = 1.0;
        insert standardPricebookEntry;

        PricebookEntry pricebookEntry = new PricebookEntry();
        pricebookEntry.IsActive = true;
        pricebookEntry.Pricebook2Id = pricebook2.Id;
        pricebookEntry.Product2Id = product.Id;
        pricebookEntry.UnitPrice = 1.0;
        insert pricebookEntry;

        Provider__c provider = TestUtility.createProvider('ENCOMPASS');
        provider.Id = null;
        insert provider;

        Provider_Product__c providerProduct = new Provider_Product__c();
        providerProduct.Product__c = product.Id;
        providerProduct.Provider__c = provider.Id;
        insert providerProduct;

        Jurisdiction__c jurisdiction1 = new Jurisdiction__c();
        jurisdiction1.Provider__c = provider.Id;
        jurisdiction1.Provider_Product__c = providerProduct.Id;
        jurisdiction1.State__c = 'TX';
        insert jurisdiction1;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ENCOMPASS,PROGRESSIVE';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.Policy__c = opportunity.Id;
        quoteRequest.Transaction_Id__c = 'Trans12345';
        insert quoteRequest;

        List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> quoteResultResponses =
                new List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>();
        RI_QuoteSubmissionCalloutService.QuoteResultResponse quoteResultResponse =
                new RI_QuoteSubmissionCalloutService.QuoteResultResponse();
        quoteResultResponse.policyTerm = 'THREE MONTHS';
        quoteResultResponse.amountPremium = 1500;
        quoteResultResponse.amountPremiumTotal = 2000;
        quoteResultResponse.transactionId = 'Trans123456';
        quoteResultResponse.bridgeURL = 'https://encompass.com/bridge';
        quoteResultResponse.quoteResultStatus = 'PENDING';
        quoteResultResponse.statusText = 'Pending';
        quoteResultResponse.bindable = true;
        RI_QuoteSubmissionCalloutService.CarrierData carrierData = new RI_QuoteSubmissionCalloutService.CarrierData();
        carrierData.carrierId = 'CAR1233';
        carrierData.carrierName = 'Encompass';
        carrierData.carrierCode = 'ENCOMPASS';
        quoteResultResponse.carrierData = carrierData;
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse flattenedResponse =
                new RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse(quoteResultResponse);
        quoteResultResponses.add(flattenedResponse);
        RI_QuoteSubmissionCalloutService.QuoteResultResponse quoteResultResponse2 =
                new RI_QuoteSubmissionCalloutService.QuoteResultResponse();
        quoteResultResponse2.policyTerm = 'TWELVE MONTHS';
        quoteResultResponse2.amountPremium = 1500;
        quoteResultResponse2.amountPremiumTotal = 2500;
        quoteResultResponse2.transactionId = 'Trans123456';
        quoteResultResponse2.bridgeURL = 'https://geico.com/bridge';
        quoteResultResponse2.quoteResultStatus = 'PENDING';
        quoteResultResponse2.statusText = 'Pending';
        quoteResultResponse2.bindable = true;
        RI_QuoteSubmissionCalloutService.CarrierData carrierData2 = new RI_QuoteSubmissionCalloutService.CarrierData();
        carrierData2.carrierId = 'CAR5555';
        carrierData2.carrierName = 'Geico';
        carrierData2.carrierCode = 'GEICO';
        quoteResultResponse2.carrierData = carrierData2;
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse flattenedResponse2 =
                new RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse(quoteResultResponse2);
        quoteResultResponses.add(flattenedResponse2);

        quoteRequest.Rating_Response__c = JSON.serialize(quoteResultResponses);
        update quoteRequest;

        List<String> carrierCodes = new List<String>{'ENCOMPASS','PROGRESSIVE'};
        Test.startTest();
        RI_QuotingController.saveQuotes(quoteRequest.Id, carrierCodes);
        Test.stopTest();

        List<Quote> quotes = [
            SELECT Id,
                Bridge_Url__c,
                Carrier_Response__c,
                ContactId,
                Expected_Premium__c,
                Name,
                OpportunityId,
                Quote_Request__c,
                Quoting_with__c,
                Policy_Term__c,
                Transaction_Id__c
            FROM Quote
            WHERE Quote_Request__c = :quoteRequest.Id
        ];

        Set<Id> quoteIds = new Set<Id>();
        for (Quote quote : quotes) {
            quoteIds.add(quote.Id);
        }

        List<QuoteLIneItem> quoteLineItems = [
            SELECT Id,
                Product2Id,
                Provider__c,
                Quoting_with__c,
                QuoteId
            FROM QuoteLineItem
            WHERE QuoteId IN :quoteIds
        ];

        System.assertEquals(1, quotes.size(), '1 Quote was expected, but not returned.');
        System.assertEquals(1, quoteLineItems.size(), '1 Quote Line Item is expected, but not returned.');
    }


    @IsTest
    static void getOnLoadData(){
        Account acc = TestUtility.createAccount(
            Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId()
        );
        acc.id = null;
        insert acc;
        Contact cont = TestUtility.createContact();
        cont.Id = null;
        cont.accountId = acc.Id;
        insert cont;
        Opportunity opty = TestUtility.createOpportunity(
            Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opty.Id = null;
        opty.AccountId = acc.Id;
        opty.Primary_Contact__c = cont.Id;
        insert opty;
        List<Question_Display_Screen__mdt> questionDisplayScreens = new List<Question_Display_Screen__mdt>();
        questionDisplayScreens.addAll(generateQuestionFieldScreens());
        RI_QuotingController.OnloadWrapper results;
        Test.startTest();
            RI_QuestionDisplayScreenSelector.mockedData = questionDisplayScreens;
            results = RI_QuotingController.getOnloadValues(opty.Id);
        Test.stopTest();
        System.assertEquals(acc.Name, results.accName, 'The account name should be set in the load wrapper');
        // System.assert(!results.autoCategories.isEmpty(), 'The auto categories should be populated in the load wrapper');
        // System.assert(!results.homeCategories.isEmpty(), 'The home categories should be populated in the load wrapper');
    }

    @IsTest
    static void getCategoryForQuoteRequest(){
        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Quick_Quote__c = true;
        insert quoteRequest;

        List<Question_Display_Screen__mdt> questionDisplayScreens = new List<Question_Display_Screen__mdt>();
        questionDisplayScreens.addAll(generateQuestionFieldScreens());

        RI_QuotingController.OnloadWrapper results;
        Test.startTest();
            RI_QuestionDisplayScreenSelector.mockedData = questionDisplayScreens;
            results = RI_QuotingController.getCategoryForQuoteRequest(quoteRequest.Id);
        Test.stopTest();

        System.assert(!results.autoCategories.isEmpty(), 'The auto categories should be populated in the load wrapper');
        System.assert(!results.homeCategories.isEmpty(), 'The home categories should be populated in the load wrapper');

    }
    
    @IsTest
    static void saveCarriersForQuoteRequest(){
        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Quick_Quote__c = true;
        insert quoteRequest;

        List<String> carrierCodes = new List<String>{'ENCOMPASS','SAFECO'};
        List<Question_Display_Screen__mdt> questionDisplayScreens = new List<Question_Display_Screen__mdt>();
        questionDisplayScreens.addAll(generateQuestionFieldScreens());

        RI_QuotingController.OnloadWrapper results;

        Test.startTest();
            RI_QuestionDisplayScreenSelector.mockedData = questionDisplayScreens;
            results = RI_QuotingController.saveCarriersForQuoteRequest(quoteRequest.Id,carrierCodes,true);
        Test.stopTest();
        
        Quote_Request__c finalQuoteRequest = [Select Carrier_Codes__c, Quick_Quote__c from Quote_Request__c where Id = : quoteRequest.Id];
        
        System.assertEquals('ENCOMPASS,SAFECO',finalQuoteRequest.Carrier_Codes__c,'The carrier codes should be saved in the quote request');
        System.assertEquals(true,finalQuoteRequest.Quick_Quote__c,'The quick quote should be saved in the quote request');
        System.assert(!results.autoCategories.isEmpty(), 'The auto categories should be populated in the load wrapper');
        System.assert(!results.homeCategories.isEmpty(), 'The home categories should be populated in the load wrapper');
    }

    static void testCreateAssetsVehicle() {
        Account account = TestUtility.createAccount('Test Account');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects();
        Contact cont = TestUtility.createContact();
        cont.AccountId = account.Id;
        cont.Id = null;
        insert cont;

        Opportunity opty = TestUtility.createOpportunity(
                Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opty.Id = null;
        opty.Primary_Contact__c = cont.Id;
        opty.AccountId = account.Id;
        insert opty;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Policy__c = opty.Id;
        quoteRequest.Opportunity__r = opty;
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
        RI_QuotingController.createAssetsOnAccount(quoteRequest.Id, 'SAGE_VEHICLE', entries);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id, Annual_Mileage__c, Anti_Lock_Brakes__c, Unique_Key__c FROM Vehicle__c];

        System.assertEquals(1, vehicles.size(), 'New vehicle should not be inserted.');
        System.assertEquals(123, vehicles[0].Annual_Mileage__c, 'Annual Mileage was not updated.');
        System.assertEquals(false, vehicles[0].Anti_Lock_Brakes__c, 'Anti Lock Brakes was not updated.');
    }

    static void testCreateAssetsDriver() {
        Account account = TestUtility.createAccount('Test Account');
        account.Id = null;
        insert account;

        RI_QuoteFieldDefinitionSelector.mockedData = generateQuoteFieldDefinitionObjects();
        Contact cont = TestUtility.createContact();
        cont.Id = null;
        cont.AccountId = account.Id;
        insert cont;

        Opportunity opty = TestUtility.createOpportunity(
                Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opty.Id = null;
        opty.Primary_Contact__c = cont.Id;
        opty.AccountId = account.Id;
        insert opty;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        quoteRequest.Policy__c = opty.Id;
        quoteRequest.Opportunity__r = opty;
        insert quoteRequest;

        Driver__c driver = new Driver__c();
        driver.First_Name__c = 'TestFirst';
        driver.Last_Name__c = 'TestLastName';
        driver.Date_of_Birth__c = Date.today().addDays(-15);
        driver.Account__c = account.Id;
        insert driver;

        Map<String, List<RI_QuestionWrapper>> entries = new Map<String, List<RI_QuestionWrapper>>();
        List<RI_QuestionWrapper> questionWrappers = getQuestionWrappers('Driver__c');
        entries.put('testName', questionWrappers);

        Test.startTest();
        RI_QuotingController.createAssetsOnAccount(quoteRequest.Id, 'SAGE_DRIVER', entries);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id, Date_of_Birth__c, First_Name__c, Good_Driver__c FROM Driver__c];

        System.assertEquals(2, drivers.size(), 'New Driver should not be inserted.');
        System.assertEquals(driver.First_Name__c, drivers[0].First_Name__c, 'First Name does not match.');
        System.assertEquals(true, drivers[0].Good_Driver__c, 'Good Driver not updated.');
    }

    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(){
        Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
        qfd.Question_Id__c = 'SAGEPL0040';
        qfd.SF_Field__c = 'FirstName';
        qfd.sObject_Source__c = 'Contact';
        qfd.Quote_Type__c = 'AUTO';
        qfd.Category__c = 'Parties';
        Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
        qfd2.Question_Id__c = 'SAGEPL0041';
        qfd2.SF_Field__c = 'LastName';
        qfd2.sObject_Source__c = 'Contact';
        qfd2.Quote_Type__c = 'AUTO';
        qfd2.Category__c = 'Parties';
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
        Quote_Field_Definition__mdt qfd7 = new Quote_Field_Definition__mdt();
        qfd7.Question_Id__c = 'SAGEPL0042';
        qfd7.SF_Field__c = 'Annual_Mileage__c';
        qfd7.sObject_Source__c = 'Vehicle__c';
        qfd7.Quote_Type__c = 'AUTO';
        qfd7.Category__c = 'Vehicle';
        Quote_Field_Definition__mdt qfd8 = new Quote_Field_Definition__mdt();
        qfd8.Question_Id__c = 'SAGEPL0043';
        qfd8.SF_Field__c = 'Anti_Lock_Brakes__c';
        qfd8.sObject_Source__c = 'Vehicle__c';
        qfd8.Quote_Type__c = 'AUTO';
        qfd8.Category__c = 'Vehicle';
        return new List<Quote_Field_Definition__mdt>{qfd, qfd2, qfd3, qfd4, qfd5, qfd6, qfd7, qfd8};
    }

    static List<Question_Display_Screen__mdt> generateQuestionFieldScreens(){
        Question_Display_Screen__mdt autoQDS = new Question_Display_Screen__mdt();
        autoQDS.MasterLabel = 'TEST LABEL';
        autoQDS.Priority__c = 1;
        autoQDS.API_Name__c = 'TEST_QUESTION_SCREEN';
        autoQDS.Lob__c = 'AUTO';
        Question_Display_Screen__mdt homeQDS = new Question_Display_Screen__mdt();
        homeQDS.MasterLabel = 'TEST LABEL HOME';
        homeQDS.Priority__c = 1;
        homeQDS.API_Name__c = 'TEST_QUESTION_SCREEN_HOME';
        homeQDS.Lob__c = 'HOME';
        return new List<Question_Display_Screen__mdt>{ autoQDS, homeQDS };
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
            questionWrapper.questionId = 'SAGEPL0042';
            questionWrapper.answer = 123;
            questionWrappers.add(questionWrapper);
            RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
            questionWrapper2.inputType = 'boolean';
            questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
            questionWrapper2.sourceObjectType = 'Vehicle__c';
            questionWrapper2.questionId = 'SAGEPL0043';
            questionWrapper2.answer = 'NO';
            questionWrappers.add(questionWrapper2);
        }

        return questionWrappers;
    }*/
}