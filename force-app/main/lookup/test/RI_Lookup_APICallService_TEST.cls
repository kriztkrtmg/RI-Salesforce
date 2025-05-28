@IsTest
private class RI_Lookup_APICallService_TEST {
    @TestSetup
    static void setupTestData() {
        Renegade_Lookup__c config = new Renegade_Lookup__c(
            Name = 'Test',
            Base_Url__c = 'https://api.example.com/lookup',
            Client_Id__c = 'testClientId',
            Client_Secret__c = 'testSecret'
        );
        insert config;
    }

    // Mock class for successful API responses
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
                    '{"primaryDetail":{"gender":"Female","maritalStatus":"Single","memberCode":"Primary Household Member","shippingStreet":"620 NAVIGATION BLVD","shippingCity":"NEW CASTLE","shippingState":"DE","shippingPostalCode":"19720","homeOwnerStatus":"R","lengthOfResidence":""},"drivers":[{"firstName":"ALIA","middleName":"","lastName":"GABRIEL","dateOfBirth":"1996-10-19","gender":"FEMALE","maritalStatus":"SINGLE","memberCode":"Primary Household Member","verificationDate":"2021-06-09"}],"vehicles":[{"confidence":0,"year":"2014","make":"VW","model":"BEETLE","vehicleUsageCode":"","fuelType":null,"annualMileage":null,"marketValue":null,"vin":"3VWJ17AT0EM000000","vehicleColor":"","vehicleTrim":"","registeredState":"DE","registrationEndDate":"2021-12-31","plateType":"Regular","leaseIndicator":false,"brandedTitleIndicator":false,"newCostAmount":null,"price":null,"driveSystem":"","vinChangeIndicator":"S - No VIN Change","bodyType":"Hatchback","purchaseDate":"2020-11-30","brandedTitleCode":"","addressType":"Street Address","addressLine1":"620 NAVIGATION BLVD","city":"NEW CASTLE","state":"DE","zipCode":"19720","weight":null,"vehicleType":"","ownerFirstname":"ALIA","ownerLastname":"GABRIEL","ownerBusinessName":"","ownerBusinessEntityType":"Person","ownershipType":"Owner"}]}'
                );
            }
            return res;
        }
    }

    // Mock class for failed API responses
    private class MockFailure implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            if (req.getEndpoint().contains('lookup/api/v1/fenris/property')) {
                res.setStatusCode(500);
                res.setBody('{"error": "Internal Server Error"}');
            } else if (req.getEndpoint().contains('lookup/api/v1/fenris/autoprefill')) {
                res.setStatusCode(500);
                res.setBody('{"error": "Internal Server Error"}');
            }
            return res;
        }
    }

    @IsTest
    static void testSuccessfulPropertyDetailsCall() {
        Test.setMock(HttpCalloutMock.class, new Mock());
        Test.startTest();
        RI_Lookup_Property_Response_DTO response = RI_Lookup_APICallService.getPropertyDetails(
            createSamplePropertyRequest()
        );
        Test.stopTest();

        System.assertEquals('2020', response.assessmentYear, 'Expected assessment year to be 2020');
        System.assertEquals('OWNERPRIMARY', response.dwellUse, 'Expected dwell use to be OWNERPRIMARY');
        System.assertEquals(8381, response.lotSize, 'Expected lot size to be 8381');
    }

    @IsTest
    static void testSuccessfulAutoPrefillCall() {
        Test.setMock(HttpCalloutMock.class, new Mock());
        Test.startTest();
        RI_Lookup_Auto_Prefill_Response_DTO response = RI_Lookup_APICallService.getAutoPrefill(
            createSampleAutoPrefillRequest()
        );
        Test.stopTest();

        System.assertEquals('Female', response.primaryDetail.gender, 'Expected gender to be Female');
        System.assertEquals('ALIA', response.drivers[0].firstName, 'Expected first name to be ALIA');

        System.assertNotEquals(null, response.vehicles[0].year, 'Expected year to be 2014');
        System.assertEquals('BEETLE', response.vehicles[0].model, 'Expected model to be BEETLE');
        System.assertEquals('3VWJ17AT0EM000000', response.vehicles[0].vin, 'Expected vin to be 3VWJ17AT0EM000000');
    }

    @IsTest
    static void testNullRequestForAutoPrefill() {
        Test.setMock(HttpCalloutMock.class, new MockFailure());

        Test.startTest();
        try {
            RI_Lookup_Auto_Prefill_Response_DTO response = RI_Lookup_APICallService.getAutoPrefill(null);
            System.assert(false, 'Expected an exception to be thrown');
        } catch (RI_Lookup_Remote_Exception e) {
            System.assertEquals(e.statusCode, 400, 'Expected 400 status code');
        }
        Test.stopTest();
    }

    @IsTest
    static void testRequestInvalidForPropertyDetails() {
        RI_Lookup_Property_Request_DTO dto = new RI_Lookup_Property_Request_DTO();
        dto.city = 'Richmond';
        dto.zipCode = '23220';

        // Missing addressLine1 and state
        try {
            dto.validate();
            System.assert(false, 'Validation should have failed due to missing required fields.');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('addressLine1'), 'Should mention addressLine1');
            System.assert(e.getMessage().contains('state'), 'Should mention state');
        }
    }

    @IsTest
    static void testNullRequestForPropertyDetails() {
        Test.setMock(HttpCalloutMock.class, new MockFailure());

        Test.startTest();
        try {
            RI_Lookup_Property_Response_DTO response = RI_Lookup_APICallService.getPropertyDetails(null);
            System.assert(false, 'Expected an exception to be thrown');
        } catch (RI_Lookup_Remote_Exception e) {
            System.assertEquals(e.statusCode, 400, 'Expected 400 status code');
        }
        Test.stopTest();
    }

    @IsTest
    static void testRequestInvalidForAutoPrefill() {
        RI_Lookup_Auto_Prefill_Request_DTO dto = new RI_Lookup_Auto_Prefill_Request_DTO();
        dto.person = new RI_Lookup_Auto_Prefill_Request_DTO.Person(); // Missing firstName and lastName
        dto.address = new RI_Lookup_Auto_Prefill_Request_DTO.Address(); // Missing addressLine1 and state

        try {
            dto.validate();
            System.assert(false, 'Expected validation to fail due to missing nested fields');
        } catch (IllegalArgumentException e) {
            String message = e.getMessage();
            System.assert(message.contains('firstName'), 'Expected "firstName" in error message');
            System.assert(message.contains('lastName'), 'Expected "lastName" in error message');
            System.assert(message.contains('state'), 'Expected "state" in error message');
        }
    }

    @IsTest
    static void testFailedAutoPrefillCall() {
        Test.setMock(HttpCalloutMock.class, new MockFailure());

        RI_Lookup_Auto_Prefill_Request_DTO request = createSampleAutoPrefillRequest();
        Test.startTest();
        try {
            RI_Lookup_Auto_Prefill_Response_DTO response = RI_Lookup_APICallService.getAutoPrefill(request);
            System.assert(false, 'Expected an exception to be thrown');
        } catch (RI_Lookup_Remote_Exception e) {
            System.assertEquals(500, e.statusCode, 'Expected status code to be 500');
            System.assertEquals(
                '{"error": "Internal Server Error"}',
                e.responseBody,
                'Expected specific response body'
            );
            // Optional: You can check if the message contains a keyword instead of exact match
            System.assert(e.getMessage().contains('Failed to get'), 'Error message should indicate failure');
        }
        Test.stopTest();
    }

    @IsTest
    static void testFailedPropertyDetailsCall() {
        Test.setMock(HttpCalloutMock.class, new MockFailure());

        RI_Lookup_Property_Request_DTO request = createSamplePropertyRequest();
        Test.startTest();
        try {
            RI_Lookup_APICallService.getPropertyDetails(request);
            System.assert(false, 'Expected RI_Lookup_Remote_Exception to be thrown');
        } catch (RI_Lookup_Remote_Exception ex) {
            System.assertEquals(500, ex.statusCode, 'Expected status code to be 500');
            System.assertEquals('{"error": "Internal Server Error"}', ex.responseBody, 'Expected correct error body');
            System.assert(
                ex.getMessage().contains('Failed to get property details'),
                'Message should indicate failure'
            );
        }
        Test.stopTest();
    }

    private static RI_Lookup_Property_Request_DTO createSamplePropertyRequest() {
        RI_Lookup_Property_Request_DTO request = new RI_Lookup_Property_Request_DTO();
        request.addressLine1 = '63724 Ramsey Way';
        request.city = 'Dallas';
        request.state = 'TX';
        request.zipCode = '75246';
        return request;
    }

    private static RI_Lookup_Auto_Prefill_Request_DTO createSampleAutoPrefillRequest() {
        RI_Lookup_Auto_Prefill_Request_DTO dto = new RI_Lookup_Auto_Prefill_Request_DTO();

        dto.person = new RI_Lookup_Auto_Prefill_Request_DTO.Person();
        dto.person.firstName = 'Alia';
        dto.person.lastName = 'Gabriel';
        dto.person.dateOfBirth = '10/19/1996';

        dto.address = new RI_Lookup_Auto_Prefill_Request_DTO.Address();
        dto.address.addressLine1 = '620 Navigation Blvd';
        dto.address.city = 'NEW CASTLE';
        dto.address.state = 'DE';
        dto.address.zipCode = '19720';

        return dto;
    }
}
