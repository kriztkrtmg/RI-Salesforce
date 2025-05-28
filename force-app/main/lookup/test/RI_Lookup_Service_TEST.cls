@IsTest
private class RI_Lookup_Service_TEST {
    @TestSetup
    static void setupTestData() {
        Renegade_Lookup__c config = new Renegade_Lookup__c(
            Name = 'Test',
            Base_Url__c = 'https://api.example.com/lookup',
            Client_Id__c = 'testClientId',
            Client_Secret__c = 'testSecret'
        );
        insert config;

        // Create Account
        Account acct = RI_TestUtility.createAccount('Alia Gabriel');
        acct.VRNA__First_Name__c = 'Alia';
        acct.VRNA__Last_Name__c = 'Gabriel';
        acct.VRNA__Birthdate__c = Date.newInstance(1996, 10, 19);
        acct.ShippingStreet = '620 Navigation Blvd';
        acct.ShippingCity = 'New Castle';
        acct.ShippingStateCode = 'DE';
        acct.ShippingPostalCode = '19720';
        insert acct;

        VRNA__Policy__c policyAuto = RI_TestUtility.createPolicy(acct.Id, null, false);
        policyAuto.VRNA__Policy_Type__c = 'Personal Auto';
        policyAuto.VRNA__Expiration_Date__c = Date.today().addDays(10);

        VRNA__Policy__c policyHome = RI_TestUtility.createPolicy(acct.Id, null, false);
        policyHome.VRNA__Policy_Type__c = 'Homeowners';
        policyHome.VRNA__Expiration_Date__c = Date.today().addDays(10);

        VRNA__Policy__c policyFlood = RI_TestUtility.createPolicy(acct.Id, null, false);
        policyFlood.VRNA__Policy_Type__c = 'Flood';
        policyFlood.VRNA__Expiration_Date__c = Date.today().addDays(10);

        VRNA__Policy__c policyCompleted = RI_TestUtility.createPolicy(acct.Id, null, false);
        policyCompleted.VRNA__Policy_Type__c = 'Personal Auto';
        policyCompleted.Lookup_Source__c = 'FENRIS';
        policyCompleted.VRNA__Expiration_Date__c = Date.today().addDays(10);

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            policyAuto,
            policyHome,
            policyFlood,
            policyCompleted
        };
        insert policies;
    }

    private class Mock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);

            if (req.getEndpoint().contains('lookup/api/v1/fenris/property')) {
                res.setBody(
                    '{"dwellUse":"OWNERPRIMARY","airConditioningType":"","basementType":"","totalArea":1659,"buildingCondition":"","buildingQuality":"C","garageType":"ATTACHED","numberOfGarageSpaces":0,"lotSize":8381,"numberOfFullBaths":2,"numberOfHalfBaths":0,"numberOfBedrooms":3,"numberOfRooms":0,"numberOfStories":"ONESTORY","swimmingPoolType":"","roofShapeType":"","roofMaterialType":"COMPOSITESHINGLE","yearBuilt":"2007","primaryHeatSource":"","heatingFuelType":"","constructionType":"SOLIDBRICK","unitNumber":1,"dwellingOccupancy":"","ownerName":"THE BEST INVESTMENTS LLC","numberOfOtherStructures":0,"exteriorWallMaterialType":"","foundationType":"","constructionStyle":"","assessorParcelNumber":"123456123456123456","estimatedMinimumMarketValue":227506,"estimatedMaximumMarketValue":273418,"landValue":29000,"improvementValue":126794,"assessmentYear":"2020","assessedValue":155794,"assessedMarketValue":155794,"lastSalePrice":109300,"lastSaleDate":"2015-11-04","mortgageLoanToValue":408.5379,"mortgageBalance":917000,"mortgageTotalLienBalance":917000,"mortgageLoanAmount":917000,"mortgageFullName":"BANK OF THE STATE","mortgageLoanType":"Future Advance Clause / Open End Mortgage","mortgageTitleCompany":"NONE AVAILABLE"}'
                );
            } else if (req.getEndpoint().contains('lookup/api/v1/fenris/autoprefill')) {
                res.setBody(
                    '{"primaryDetail":{"gender":"Female","maritalStatus":"Single","memberCode":"Primary Household Member"},"drivers":[{"firstName":"ALIA","middleName":"","lastName":"GABRIEL","dateOfBirth":"1996-10-19","gender":"FEMALE","maritalStatus":"SINGLE","memberCode":"Primary Household Member","verificationDate":"2021-06-09"}],"vehicles":[{"confidence":0,"year":"2014","make":"VW","model":"BEETLE","vin":"3VWJ17AT0EM000000","brandedTitleCode":"","addressType":"Street Address","addressLine1":"620 NAVIGATION BLVD","city":"NEW CASTLE","state":"DE","zipCode":"19720","ownerFirstname":"ALIA","ownerLastname":"GABRIEL","ownerBusinessName":"","ownerBusinessEntityType":"Person","ownershipType":"Owner"}]}'
                );
            }
            return res;
        }
    }

    @IsTest
    static void testLookupDetailsAutoPolicy() {
        Test.setMock(HttpCalloutMock.class, new Mock());

        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'Personal Auto' AND Lookup_Source__c = NULL
            LIMIT 1
        ];

        Test.startTest();
        Boolean result = RI_Lookup_Service.lookupDetails(policy.Id);
        Test.stopTest();

        policy = [SELECT Id, Lookup_Source__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(true, result, 'Lookup should return true for successful auto lookup');
        System.assertEquals('FENRIS', policy.Lookup_Source__c, 'Lookup source should be updated to FENRIS');
    }

    @IsTest
    static void testLookupDetailsHomePolicy() {
        Test.setMock(HttpCalloutMock.class, new Mock());

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Type__c = 'Homeowners' LIMIT 1];

        Test.startTest();
        Boolean result = RI_Lookup_Service.lookupDetails(policy.Id);
        Test.stopTest();

        policy = [SELECT Id, Lookup_Source__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(true, result, 'Lookup should return true for successful home lookup');

        System.assertEquals('FENRIS', policy.Lookup_Source__c, 'Lookup source should be updated to FENRIS');
    }

    @IsTest
    static void testLookupDetailsFloodPolicy() {
        Test.setMock(HttpCalloutMock.class, new Mock());

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Type__c = 'Flood' LIMIT 1];

        Test.startTest();
        Boolean result = RI_Lookup_Service.lookupDetails(policy.Id);
        Test.stopTest();

        policy = [SELECT Id, Lookup_Source__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(true, result, 'Lookup should return true for successful flood lookup');
        System.assertEquals('FENRIS', policy.Lookup_Source__c, 'Lookup source should be updated to FENRIS');
    }

    @IsTest
    static void testLookupDetailsAlreadyCompleted() {
        Test.setMock(HttpCalloutMock.class, new Mock());

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Lookup_Source__c = 'FENRIS' LIMIT 1];

        Test.startTest();
        Boolean result = RI_Lookup_Service.lookupDetails(policy.Id);
        Test.stopTest();

        System.assertEquals(false, result, 'Lookup should return false when already completed');
    }

    @IsTest
    static void testLookupDetailsInvalidPolicyId() {
        Test.startTest();
        Boolean result = RI_Lookup_Service.lookupDetails(null);
        Test.stopTest();

        System.assertEquals(false, result, 'Lookup should return false for invalid policy ID');
    }

    @IsTest
    static void testProceedWithAutoLookup() {
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.VRNA__First_Name__c,
                VRNA__Account__r.VRNA__Last_Name__c,
                VRNA__Account__r.VRNA__Birthdate__c,
                VRNA__Account__r.ShippingStreet,
                VRNA__Account__r.ShippingPostalCode,
                VRNA__Account__r.ShippingStateCode,
                VRNA__Account__r.ShippingCity,
                VRNA__Policy_Type__c,
                Lookup_Source__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'Personal Auto' AND Lookup_Source__c = NULL
            LIMIT 1
        ];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new Mock());
        Boolean result = RI_Lookup_Service.proceedWithAutoLookup(policy);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id FROM Driver__c WHERE Account__c = :policy.VRNA__Account__c];
        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Account__c = :policy.VRNA__Account__c];

        System.assertEquals(true, result, 'Auto lookup should return true for successful process');
    }

    @IsTest
    static void testProceedWithHomeLookup() {
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.VRNA__First_Name__c,
                VRNA__Account__r.VRNA__Last_Name__c,
                VRNA__Account__r.VRNA__Birthdate__c,
                VRNA__Account__r.ShippingStreet,
                VRNA__Account__r.ShippingPostalCode,
                VRNA__Account__r.ShippingStateCode,
                VRNA__Account__r.ShippingCity,
                VRNA__Policy_Type__c,
                Lookup_Source__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'Homeowners'
            LIMIT 1
        ];

        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new Mock());
        Boolean result = RI_Lookup_Service.proceedWithHomeLookup(policy);
        Test.stopTest();

        List<Property__c> properties = [SELECT Id FROM Property__c WHERE Account__c = :policy.VRNA__Account__c];

        System.assertEquals(true, result, 'Home lookup should return true for successful process');
    }

    @IsTest
    static void testCreatePropertyObject() {
        RI_Lookup_Property_Response_DTO response = new RI_Lookup_Property_Response_DTO();
        response.yearBuilt = '1990';
        response.totalArea = 2000.0;
        response.numberOfGarageSpaces = 1;
        response.lotSize = 5000;
        response.numberOfFullBaths = 2;
        response.numberOfHalfBaths = 1;
        response.numberOfBedrooms = 3;
        response.numberOfRooms = 6;
        response.dwellingOccupancy = 'Primary';
        response.numberOfOtherStructures = 1;
        response.lastSaleDate = '2020-01-01';
        response.assessorParcelNumber = '123456789';
        response.numberOfStories = 'ONESTORY';
        response.estimatedMinimumMarketValue = 300000.0;
        response.estimatedMaximumMarketValue = 350000.0;
        response.mortgageLoanToValue = 80;
        response.mortgageBalance = 240000;
        response.mortgageFullName = 'Test Mortgagee';

        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Property__c property = RI_Lookup_Service.createPropertyObject(response, testAccount.Id);
        Test.stopTest();

        System.assertEquals(testAccount.Id, property.Account__c, 'Account ID should match');
        System.assertEquals('1990', property.Year_Built__c, 'Year built should match');
        System.assertEquals(2000.0, property.Total_Area__c, 'Total area should match');
        System.assertEquals('Test Mortgagee', property.Mortgagee_Full_Name__c, 'Mortgage full name should match');
        System.assertEquals('FENRIS', property.Lookup_Source__c, 'Lookup source should be FENRIS');
    }
}
