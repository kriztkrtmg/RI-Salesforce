@SuppressWarnings(
    'PMD.ApexUnitTestClassShouldHaveAsserts,PMD.ApexUnitTestShouldNotUseSeeAllDataTrue,PMD.MethodNamingConventions'
)
@IsTest
public class RI_QuotingPicklistController_TEST {
    @TestVisible
    static final String RENEGADE_APPOINTED_CARRIER_MOCK_RESPONSE = '[{"carrierName":"CARRIER_1","carrierCode":"C1","enabled":true,"lineOfBusiness":"AUTO","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED"}]},{"carrierName":"CARRIER_2","carrierCode":"C2","enabled":true,"lineOfBusiness":"AUTO","broadLineBusinessCode":"P","jurisdictions":[{"stateOrProvinceName":"GA","stateOrProvinceCode":"GA","integrationType":"RENEGADE_APPOINTED"}]}]';

    @TestSetup
    static void setupTestData() {
        // Create Account
        Account account = RI_TestUtility.createAccount('Test Account');
        account.VRNA__Email__c = 'test@yopmail.com';
        account.Phone = '9998881111';
        account.Agency__c = 'Renegade Insurance LLC';
        account.Branch__c = 'Platform';
        account.ShippingStateCode = 'GA';
        insert account;

        // Create Policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        policy.VRNA__Department__c = 'Personal';
        insert policy;

        // Create Properties
        Property__c property1 = RI_TestUtility.createProperty(account.Id);
        property1.Property_Street__c = 'Dead End';
        property1.Property_Postal_Code__c = '00100';
        property1.Property_County__c = 'CC';
        property1.Property_Country__c = 'US';
        property1.Property_City__c = 'New City';
        property1.Property_State__c = 'GA';

        Property__c property2 = RI_TestUtility.createProperty(account.Id);
        property2.Property_Street__c = 'Live Start';
        property2.Property_Postal_Code__c = '11011';
        property2.Property_County__c = 'DD';
        property2.Property_Country__c = 'US';
        property2.Property_City__c = 'Old City';
        property2.Property_State__c = 'GA';

        insert new List<Property__c>{ property1, property2 };

        // Create Driver
        Driver__c driver = RI_TestUtility.createDriver(account.Id);
        driver.First_Name__c = 'John';
        driver.Last_Name__c = 'Wick';
        driver.Date_of_Birth__c = Date.today().addDays(-15);
        insert driver;

        // Create Vehicles
        Vehicle__c vehicle1 = RI_TestUtility.createVehicle(account.Id);
        vehicle1.Unique_Key__c = 'Redbull';
        vehicle1.VIN__c = '5J8TB1H58BA002459';

        Vehicle__c vehicle2 = RI_TestUtility.createVehicle(account.Id);
        vehicle2.Unique_Key__c = 'BlackPanda';
        vehicle2.VIN__c = '5J8TB1H58BA002459';

        insert new List<Vehicle__c>{ vehicle1, vehicle2 };

        // Create Quote Requests
        Quote_Request__c quoteRequestHome = RI_TestUtility.createQuoteRequest();
        quoteRequestHome.Policy__c = policy.Id;
        quoteRequestHome.Property__c = property1.Id;
        quoteRequestHome.Line_of_Business_Type__c = 'HOME';
        quoteRequestHome.Drivers__c = String.valueOf(driver.Id);
        quoteRequestHome.Vehicles__c = String.valueOf(vehicle1.Id) + ',' + String.valueOf(vehicle2.Id);

        Quote_Request__c quoteRequestAuto = RI_TestUtility.createQuoteRequest();
        quoteRequestAuto.Policy__c = policy.Id;
        quoteRequestAuto.Line_of_Business_Type__c = 'AUTO';
        quoteRequestAuto.Drivers__c = String.valueOf(driver.Id);
        quoteRequestAuto.Vehicles__c = String.valueOf(vehicle1.Id) + ',' + String.valueOf(vehicle2.Id);

        insert new List<Quote_Request__c>{ quoteRequestHome, quoteRequestAuto };
    }

    @IsTest
    static void shouldReturnAddressMapByPolicyAndLob() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        List<Property__c> properties = [
            SELECT
                Id,
                Property_Street__c,
                Property_Postal_Code__c,
                Property_County__c,
                Property_Country__c,
                Property_City__c,
                Property_State__c
            FROM Property__c
        ];

        RI_PropertySelector.mockedData = properties;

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
        Quote_Request__c quoteRequest = [
            SELECT Id
            FROM Quote_Request__c
            WHERE Line_of_Business_Type__c = 'HOME'
            LIMIT 1
        ];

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
        Quote_Request__c quoteRequest = [
            SELECT Id
            FROM Quote_Request__c
            WHERE Line_of_Business_Type__c = 'AUTO'
            LIMIT 1
        ];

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
        Quote_Request__c quoteRequest = [SELECT Id FROM Quote_Request__c LIMIT 1];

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
        System.assertEquals(1, driverChoices.size(), 'Should return driver picklist count 1.');
    }

    @IsTest
    static void testGetPolicyIdByQuoteRequestId() {
        Quote_Request__c quoteRequest = [SELECT Id FROM Quote_Request__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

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
        Quote_Request__c quoteRequest = [SELECT Id FROM Quote_Request__c LIMIT 1];

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Vehicle__c');
        List<sObject> vehicleChoices = RI_QuotingPicklistControllerHelper.getAllAssetsByType(
            quoteRequest.Id,
            'Vehicle'
        );
        System.assertEquals(2, vehicleChoices.size(), 'Should return vehicle picklist count 2.');

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');
        List<sObject> driverChoices = RI_QuotingPicklistControllerHelper.getAllAssetsByType(quoteRequest.Id, 'Driver');
        System.assertEquals(1, driverChoices.size(), 'Should return driver picklist count 1.');
    }
}
