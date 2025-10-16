/**
 * @description Test class for RI_VehicleAPIService
 * @author Sumee
 * @group Underwriting
 * @last modified on 2025-10-16
 */
@IsTest
private class RI_VehicleAPIService_TEST {
    private static User testUser;

    /**
     * @description Setup test data for all tests
     */
    @TestSetup
    static void setupTestData() {
        // Get RNG Producer Profile
        Profile rngProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];

        // Create test user
        testUser = RI_TestUtility.createUser('Test', 'User', rngProfile.Id);
        testUser.Username = 'test.vehicle.api@yopmail.com';
        testUser.Email = 'test.vehicle.api@yopmail.com';
        testUser.id = null;
        insert testUser;

        // Assign minimal access permission set
        Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1]
        .Id;
        insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = minimalPermSetId);
    }

    /**
     * @description Test successful retrieval of vehicle years
     */
    @IsTest
    static void testGetVehicleYearsSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given - Mock HTTP response
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIResponse());

            // When
            Test.startTest();
            List<Map<String, String>> years = RI_VehicleAPIService.getVehicleYears();
            Test.stopTest();

            // Then
            System.assertNotEquals(null, years, 'Years should not be null');
            System.assert(years.size() > 0, 'Should return at least one year');
        }
    }

    /**
     * @description Test vehicle years API with error response
     */
    @IsTest
    static void testGetVehicleYearsError() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given - Mock HTTP error response
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIErrorResponse());

            // When & Then
            Test.startTest();
            try {
                RI_VehicleAPIService.getVehicleYears();
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Script-thrown exception') ||
                    e.getMessage().contains('Failed to fetch vehicle years'),
                    'Error message should indicate failure: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test successful retrieval of vehicle makes
     */
    @IsTest
    static void testGetVehicleMakesSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIResponse());

            // When
            Test.startTest();
            List<Map<String, String>> makes = RI_VehicleAPIService.getVehicleMakes('2023');
            Test.stopTest();

            // Then
            System.assertNotEquals(null, makes, 'Makes should not be null');
            System.assert(makes.size() > 0, 'Should return at least one make');
        }
    }

    /**
     * @description Test vehicle makes API with error response
     */
    @IsTest
    static void testGetVehicleMakesError() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIErrorResponse());

            // When & Then
            Test.startTest();
            try {
                RI_VehicleAPIService.getVehicleMakes('2023');
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Script-thrown exception') ||
                    e.getMessage().contains('Failed to fetch vehicle makes'),
                    'Error message should indicate failure: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test successful retrieval of vehicle models
     */
    @IsTest
    static void testGetVehicleModelsSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIResponse());

            // When
            Test.startTest();
            List<Map<String, String>> models = RI_VehicleAPIService.getVehicleModels('2023', 'Toyota');
            Test.stopTest();

            // Then
            System.assertNotEquals(null, models, 'Models should not be null');
            System.assert(models.size() > 0, 'Should return at least one model');
        }
    }

    /**
     * @description Test vehicle models API with error response
     */
    @IsTest
    static void testGetVehicleModelsError() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIErrorResponse());

            // When & Then
            Test.startTest();
            try {
                RI_VehicleAPIService.getVehicleModels('2023', 'Toyota');
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Script-thrown exception') ||
                    e.getMessage().contains('Failed to fetch vehicle models'),
                    'Error message should indicate failure: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test successful retrieval of vehicle body types
     */
    @IsTest
    static void testGetVehicleBodyTypesSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIResponse());

            // When
            Test.startTest();
            List<Map<String, String>> bodyTypes = RI_VehicleAPIService.getVehicleBodyTypes('2023', 'Toyota', 'Camry');
            Test.stopTest();

            // Then
            System.assertNotEquals(null, bodyTypes, 'Body types should not be null');
            System.assert(bodyTypes.size() > 0, 'Should return at least one body type');
        }
    }

    /**
     * @description Test vehicle body types API with error response
     */
    @IsTest
    static void testGetVehicleBodyTypesError() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.api@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Test.setMock(HttpCalloutMock.class, new MockVehicleAPIErrorResponse());

            // When & Then
            Test.startTest();
            try {
                RI_VehicleAPIService.getVehicleBodyTypes('2023', 'Toyota', 'Camry');
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Script-thrown exception') ||
                    e.getMessage().contains('Failed to fetch vehicle body types'),
                    'Error message should indicate failure: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Mock HTTP response for successful API calls
     */
    private class MockVehicleAPIResponse implements HttpCalloutMock {
        /**
         * @description Responds to HTTP requests with mock successful API responses
         * @param req The HTTP request
         * @return HTTPResponse Mock response with successful data
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);

            // Return mock data based on endpoint - API expects {data: [{name, code}]} format
            String endpoint = req.getEndpoint();
            if (endpoint.contains('years')) {
                res.setBody('{"data": [{"name": "2023", "code": "2023"}, {"name": "2024", "code": "2024"}]}');
            } else if (endpoint.contains('makes')) {
                res.setBody('{"data": [{"name": "Toyota", "code": "Toyota"}, {"name": "Honda", "code": "Honda"}]}');
            } else if (endpoint.contains('models')) {
                res.setBody('{"data": [{"name": "Camry", "code": "Camry"}, {"name": "Accord", "code": "Accord"}]}');
            } else if (endpoint.contains('body-types')) {
                res.setBody('{"data": [{"name": "Sedan", "code": "Sedan"}, {"name": "SUV", "code": "SUV"}]}');
            }

            return res;
        }
    }

    /**
     * @description Mock HTTP response for error scenarios
     */
    private class MockVehicleAPIErrorResponse implements HttpCalloutMock {
        /**
         * @description Responds to HTTP requests with mock error responses
         * @param req The HTTP request
         * @return HTTPResponse Mock response with error status and message
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(500);
            res.setBody('{"error": "Internal Server Error"}');
            return res;
        }
    }
}
