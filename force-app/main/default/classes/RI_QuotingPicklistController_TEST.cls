@SuppressWarnings(
    'PMD.ApexUnitTestClassShouldHaveAsserts,PMD.ApexUnitTestShouldNotUseSeeAllDataTrue,PMD.MethodNamingConventions'
)
@IsTest
public class RI_QuotingPicklistController_TEST {
    @TestVisible
    static final String RENEGADE_APPOINTED_CARRIER_MOCK_RESPONSE = '[{"carrierName":"CARRIER_1","carrierCode":"C1","enabled":true,"lineOfBusiness":"AUTO","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED"}]},{"carrierName":"CARRIER_2","carrierCode":"C2","enabled":true,"lineOfBusiness":"AUTO","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED"}]}]';

    @IsTest
    static void shouldReturnAddressMapByPolicyAndLob() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Property__c property = RI_TestUtility.createProperty(account.Id);
        property.Property_Street__c = 'Dead End';
        property.Property_Postal_Code__c = '00100';
        property.Property_County__c = 'CC';
        property.Property_Country__c = 'US';
        property.Property_City__c = 'New City';

        Property__c property1 = RI_TestUtility.createProperty(account.Id);
        property1.Property_Street__c = 'Live Start';
        property1.Property_Postal_Code__c = '11011';
        property1.Property_County__c = 'DD';
        property1.Property_Country__c = 'US';
        property1.Property_City__c = 'Old City';

        RI_PropertySelector.mockedData = new List<Property__c>{ property, property1 };

        String homeLob = RI_LineOfBusinessType.HOME.name();
        List<Map<String, String>> addressMap = RI_QuotingPicklistController.getAddressForConfirmation(
            homeLob,
            policy.Id
        );
        System.assertEquals(2, addressMap.size(), 'Should return 2 property address for Home policy.');

        String autoLob = RI_LineOfBusinessType.AUTO.name();
        List<Map<String, String>> addressMap1 = RI_QuotingPicklistController.getAddressForConfirmation(
            autoLob,
            policy.Id
        );
        System.assertEquals(1, addressMap1.size(), 'Should return account address for Auto policy.');
    }

    @IsTest
    static void shouldReturnStateCodes() {
        List<Map<String, String>> stateCodes = RI_QuotingPicklistController.getStateCodes();

        System.assert(stateCodes.size() > 0, 'Should return state codes from defined picklist.');
    }

    @IsTest
    static void shouldReturnCarrierMapForOpportunityAndLob() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Property__c property = RI_TestUtility.createProperty(account.Id);
        property.Property_Street__c = 'Dead End';
        property.Property_Postal_Code__c = '00100';
        property.Property_County__c = 'CC';
        property.Property_Country__c = 'US';
        property.Property_City__c = 'New City';
        insert property;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Property__c = property.Id;
        quoteRequest.Line_of_Business_Type__c = 'HOME';
        insert quoteRequest;

        HttpResponse carrierRes = new HttpResponse();
        carrierRes.setStatusCode(200);
        carrierRes.setBody(RI_TestUtility.CARRIER_JSON);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(RI_TestUtility.CARRIER_JSON)
        );
        mock.addResponse(carrierRes);

        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            Map<String, List<RI_CarrierWrapper>> carriers = RI_QuotingPicklistController.getCarriersForOpportunityAndLOB(
                'HOME',
                quoteRequest.Id
            );
            System.assertEquals(2, carriers.size(), 'Should return carriers for opportunity and lob.');
            System.assertEquals(
                4,
                carriers.get(RI_QuotingPicklistController.RATER_AVAILABLE).size(),
                'Should return rater available carriers with count 4.'
            );
            System.assertEquals(
                1,
                carriers.get(RI_QuotingPicklistController.RENEGADE_APPOINTED).size(),
                'Should return renegade appointed carriers with count 1.'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnRenegadeAppointedCarriers() {
        Account account = RI_TestUtility.createAccount('Test Account');
        account.Id = null;
        account.ShippingStateCode = 'GA';
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Line_of_Business_Type__c = 'AUTO';
        insert quoteRequest;

        HttpResponse carrierRes = new HttpResponse();
        carrierRes.setStatusCode(200);
        carrierRes.setBody(RENEGADE_APPOINTED_CARRIER_MOCK_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(RENEGADE_APPOINTED_CARRIER_MOCK_RESPONSE)
        );
        mock.addResponse(carrierRes);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        List<RI_CarrierWrapper> carriers = RI_QuotingPicklistController.fetchRenegadeAppointedCarriers(quoteRequest.Id);
        System.assertEquals(2, carriers.size(), 'Should return RENEGADE_APPOINTED carriers.');
        System.assertEquals(2, carriers.size(), 'Should return 2 Renegade appointed carriers.');
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnAssetChoiceByType() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Driver__c driver = new Driver__c();
        driver.First_Name__c = 'Superman';
        driver.Last_Name__c = 'Batman';
        driver.Date_of_Birth__c = Date.today().addDays(-15);
        driver.Account__c = account.Id;
        insert driver;

        Vehicle__c vehicle = new Vehicle__c();
        vehicle.Unique_Key__c = 'Redbull';
        vehicle.VIN__c = '5J8TB1H58BA002459';
        vehicle.Account__c = account.Id;
        insert vehicle;

        Vehicle__c vehicle1 = new Vehicle__c();
        vehicle1.Unique_Key__c = 'BlackPanda';
        vehicle1.VIN__c = '5J8TB1H58BA002459';
        vehicle1.Account__c = account.Id;
        insert vehicle1;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Drivers__c = String.valueOf(driver.Id);
        quoteRequest.Vehicles__c = String.valueOf(vehicle.Id) + ',' + String.valueOf(vehicle1.Id);
        insert quoteRequest;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Vehicle__c');
        List<RI_ChoiceWrapper> vehicleChoices = RI_QuotingPicklistControllerHelper.getAssetsByType(
            quoteRequest.Id,
            'Vehicle'
        );
        System.assertEquals(2, vehicleChoices.size(), 'Should return vehicle picklist count 2.');

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');
        List<RI_ChoiceWrapper> driverChoices = RI_QuotingPicklistControllerHelper.getAssetsByType(
            quoteRequest.Id,
            'Driver'
        );
        System.assertEquals(1, driverChoices.size(), 'Should return vehicle picklist count 1.');
    }

    @IsTest
    static void testGetPolicyIdByQuoteRequestId() {
        Account accountA = RI_TestUtility.createAccount('TestA Account');
        accountA.VRNA__Email__c = 'account.aa@yopmail.com';
        accountA.Phone = '9998881111';
        accountA.Agency__c = 'Renegade Insurance LLC';
        accountA.Branch__c = 'Platform';
        insert accountA;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountA.Id, 'Pre-Qualification', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        policy.VRNA__Department__c = 'Personal';
        insert policy;

        Driver__c driver = RI_TestUtility.createDriver(accountA.Id);
        driver.First_Name__c = 'John';
        driver.Last_Name__c = 'Wick';
        insert driver;

        Vehicle__c vehicle = RI_TestUtility.createVehicle(accountA.Id);
        vehicle.VIN__c = '5J8TB1H58BA002459';
        insert vehicle;

        Vehicle__c vehicle1 = RI_TestUtility.createVehicle(accountA.Id);
        vehicle1.VIN__c = '5J8TB1H58BA002459';
        insert vehicle1;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Drivers__c = String.valueOf(driver.Id);
        quoteRequest.Vehicles__c = String.valueOf(vehicle.Id) + ',' + String.valueOf(vehicle1.Id);
        insert quoteRequest;

        Map<String, String> policyIdByQuoteRequestId = RI_QuotingPicklistControllerHelper.getPolicyIdByQuoteRequestId(
            quoteRequest.Id
        );
        System.assertEquals(
            policy.Id,
            policyIdByQuoteRequestId.get('policyId'),
            'Should return policy id for quote request.'
        );
        System.assertEquals(
            'NO',
            policyIdByQuoteRequestId.get('lookupStatus'),
            'Should return lookup status for quote request.'
        );
    }

    @IsTest
    static void testForGetAllAssetsByType() {
        Account accountA = RI_TestUtility.createAccount('TestA Account');
        accountA.VRNA__Email__c = 'account.aa@yopmail.com';
        accountA.Phone = '9998881111';
        accountA.Agency__c = 'Renegade Insurance LLC';
        accountA.Branch__c = 'Platform';
        insert accountA;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountA.Id, 'Pre-Qualification', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        policy.VRNA__Department__c = 'Personal';
        insert policy;

        Driver__c driver = RI_TestUtility.createDriver(accountA.Id);
        driver.First_Name__c = 'John';
        driver.Last_Name__c = 'Wick';
        insert driver;

        Vehicle__c vehicle = RI_TestUtility.createVehicle(accountA.Id);
        vehicle.VIN__c = '5J8TB1H58BA002459';
        insert vehicle;

        Vehicle__c vehicle1 = RI_TestUtility.createVehicle(accountA.Id);
        vehicle1.VIN__c = '5J8TB1H58BA002459';
        insert vehicle1;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Drivers__c = String.valueOf(driver.Id);
        quoteRequest.Vehicles__c = String.valueOf(vehicle.Id) + ',' + String.valueOf(vehicle1.Id);
        insert quoteRequest;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Vehicle__c');
        List<sObject> vehicleChoices = RI_QuotingPicklistControllerHelper.getAllAssetsByType(
            quoteRequest.Id,
            'Vehicle'
        );
        System.assertEquals(2, vehicleChoices.size(), 'Should return vehicle picklist count 2.');

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');
        List<sObject> driverChoices = RI_QuotingPicklistControllerHelper.getAllAssetsByType(quoteRequest.Id, 'Driver');
        System.assertEquals(1, driverChoices.size(), 'Should return vehicle picklist count 1.');
    }
}
