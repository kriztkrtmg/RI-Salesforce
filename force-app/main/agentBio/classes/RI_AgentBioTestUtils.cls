/**
 * @description Test utility class for Agent Bio test classes.
 *             Provides shared HTTP mocks, test data builders, and helper methods.
 * @author Ranjan Koirala
 */
@SuppressWarnings(
    'PMD.ApexUnitTestClassShouldHaveRunAs, PMD.AvoidHardcodedCredentialsInVarAssign, PMD.ApexCRUDViolation'
)
@TestVisible
public with sharing class RI_AgentBioTestUtils {
    // ==================== HTTP MOCKS ====================

    /**
     * @description Mock for successful HTTP 200 responses with status and data
     */
    public class SuccessMock implements HttpCalloutMock {
        /**
         * @description Responds with a successful HTTP 200 response
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setStatus('OK');
            res.setBody('{"status":200,"httpStatus":"OK","data":["Bio line 1","Bio line 2","Bio line 3"]}');
            return res;
        }
    }

    /**
     * @description Mock for successful HTTP 200 responses with null status but data
     */
    public class SuccessMockNullStatus implements HttpCalloutMock {
        /**
         * @description Responds with a successful HTTP 200 response with null status but data
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"data":["Bio line 1","Bio line 2"]}');
            return res;
        }
    }

    /**
     * @description Mock for successful HTTP 200 responses with generated bio content
     */
    public class SuccessMockWithGeneratedBio implements HttpCalloutMock {
        /**
         * @description Responds with a successful HTTP 200 response with generated bio content
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":200,"httpStatus":"OK","data":["Generated bio line 1","Generated bio line 2"]}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 400 Bad Request with detailed error in errors array
     */
    public class Error400Mock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 400 Bad Request response with detailed error in errors array
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setStatus('Bad Request');
            res.setBody(
                '{"requestd":"123","message":"An error occured","errors":[{"code":"500","title":"INVALID DATA","detail":"Agent last name is required","trace":{"reason":"lastName"}}]}'
            );
            return res;
        }
    }

    /**
     * @description Mock for HTTP 400 Bad Request with simple error message
     */
    public class Error400SimpleMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 400 Bad Request response with simple error message
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody(
                '{"requestd":"123","message":"An error occured","errors":[{"detail":"Agent last name is required"}]}'
            );
            return res;
        }
    }

    /**
     * @description Mock for HTTP 400 Bad Request with message but no errors array
     */
    public class Error400NoErrorsMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 400 Bad Request response with message but no errors array
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody('{"message":"An error occured"}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 400 Bad Request with title but no detail
     */
    public class Error400NoDetailMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 400 Bad Request response with title but no detail
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody('{"errors":[{"title":"INVALID DATA"}]}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 403 Forbidden with long body to test truncation
     */
    public class Error403Mock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 403 Forbidden response with long body to test truncation
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(403);
            res.setStatus('Forbidden');
            String longBody = 'x'.repeat(600);
            res.setBody('{"error":"' + longBody + '"}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 404 Not Found
     */
    public class Error404Mock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 404 Not Found response
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(404);
            res.setStatus('Not Found');
            res.setBody('{"error":"Not found"}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 500 Internal Server Error
     */
    public class Error500Mock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 500 Internal Server Error response
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setStatus('Internal Server Error');
            res.setBody('{"error":"Server error"}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 200 with empty body
     */
    public class EmptyBodyMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 200 OK response with empty body
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 200 with invalid JSON
     */
    public class InvalidJsonMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 200 OK response with invalid JSON
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"invalid": json}');
            return res;
        }
    }

    /**
     * @description Mock for HTTP 200 with malformed JSON (missing closing brace)
     */
    public class MalformedJsonMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 200 OK response with malformed JSON (missing closing brace)
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":200,"data":["test"]'); // Missing closing brace
            return res;
        }
    }

    /**
     * @description Mock for HTTP 200 with status but no data array (invalid response)
     */
    public class InvalidResponseMock implements HttpCalloutMock {
        /**
         * @description Responds with a HTTP 200 OK response with status but no data array (invalid response)
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":200}'); // No data array
            return res;
        }
    }

    /**
     * @description Mock for successful Oracle API response with generated bio
     */
    public class OracleSuccessMock implements HttpCalloutMock {
        /**
         * @description Responds with a successful Oracle API response with generated bio
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(
                '{"success":true,"data":{"npn":"NPN123456","agentName":"John Doe","bio":"Generated bio text","cacheHit":false,"version":1}}'
            );
            return res;
        }
    }

    /**
     * @description Mock for Oracle API error response
     */
    public class OracleErrorMock implements HttpCalloutMock {
        /**
         * @description Responds with an Oracle API error response
         * @param req The HTTP request
         * @return HttpResponse The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(
                '{"success":false,"error":{"code":"500","message":"Oracle service error","details":"Something went wrong"}}'
            );
            return res;
        }
    }

    // ==================== TEST DATA BUILDERS ====================

    /**
     * @description Creates a valid RI_AgentBioPayload for testing
     * @return RI_AgentBioPayload A valid payload with required fields
     */
    public static RI_AgentBioPayload createValidPayload() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';
        payload.lastName = 'Doe';
        payload.city = 'Atlanta';
        payload.state = 'GA';
        payload.tone = 'professional';
        return payload;
    }

    /**
     * @description Creates a complete RI_AgentBioPayload with all fields populated
     * @return RI_AgentBioPayload A complete payload
     */
    public static RI_AgentBioPayload createCompletePayload() {
        RI_AgentBioPayload payload = createValidPayload();
        payload.experienceYears = 10;
        payload.specializations = new List<String>{ 'Auto', 'Home' };
        payload.licensedStates = new List<String>{ 'GA', 'FL' };
        payload.agencyName = 'Test Agency';
        payload.certifications = new List<String>{ 'CPCU', 'CIC' };
        payload.communityInvolvement = 'Volunteer work';
        payload.approach = 'Client-focused';
        payload.targetMarket = 'Small businesses';
        payload.leadGenerationStrategy = 'Referrals';
        payload.whatMakesYouGreat = 'Experience';
        payload.marketingNiche = 'Commercial';
        payload.bioToImprove = 'Existing bio';
        return payload;
    }

    /**
     * @description Creates an invalid RI_AgentBioPayload (missing required fields)
     * @return RI_AgentBioPayload An invalid payload
     */
    public static RI_AgentBioPayload createInvalidPayload() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John'; // Missing lastName
        return payload;
    }

    /**
     * @description Creates a RI_AgentBioController.AgentBioRequest with minimal required fields
     * @return RI_AgentBioController.AgentBioRequest A valid request
     */
    public static RI_AgentBioController.AgentBioRequest createValidAgentBioRequest() {
        RI_AgentBioController.AgentBioRequest request = new RI_AgentBioController.AgentBioRequest();
        request.firstName = 'John';
        request.lastName = 'Doe';
        request.city = 'Atlanta';
        request.state = 'GA';
        request.tone = 'professional';
        return request;
    }

    /**
     * @description Creates a complete RI_AgentBioController.AgentBioRequest with all fields
     * @return RI_AgentBioController.AgentBioRequest A complete request
     */
    public static RI_AgentBioController.AgentBioRequest createCompleteAgentBioRequest() {
        RI_AgentBioController.AgentBioRequest request = createValidAgentBioRequest();
        request.experienceYears = 10;
        request.specializations = new List<String>{ 'Auto', 'Home' };
        request.licensedStates = new List<String>{ 'GA', 'FL' };
        request.agencyName = 'Test Agency';
        request.certifications = new List<String>{ 'CPCU' };
        request.communityInvolvement = 'Volunteer';
        request.approach = 'Client-focused';
        request.targetMarket = 'Small business';
        request.leadGenerationStrategy = 'Referrals';
        request.whatMakesYouGreat = 'Experience';
        request.marketingNiche = 'Commercial';
        request.bioToImprove = 'Existing bio';
        return request;
    }

    /**
     * @description Creates an invalid RI_AgentBioController.AgentBioRequest (missing required fields)
     * @return RI_AgentBioController.AgentBioRequest An invalid request
     */
    public static RI_AgentBioController.AgentBioRequest createInvalidAgentBioRequest() {
        RI_AgentBioController.AgentBioRequest request = new RI_AgentBioController.AgentBioRequest();
        request.firstName = 'John'; // Missing lastName
        return request;
    }

    /**
     * @description Creates a test Account for Agent Bio testing
     * @return Account A test account with common fields populated
     */
    public static Account createTestAccount() {
        Id employeeRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        Account account = new Account();
        account.RecordTypeId = employeeRecordTypeId;
        account.VRNA__First_Name__c = 'John';
        account.VRNA__Last_Name__c = 'Doe';
        account.Residence_Address__City__s = 'Atlanta';
        account.Residence_Address__StateCode__s = 'GA';
        account.VRNA__License_State__c = 'GA';
        account.Years_In_Industry__c = 10;
        account.VRNA__Target_LOBs__c = 'Auto;Home';
        account.License_outside_your_resident_state__c = 'FL';
        account.Agency__c = 'Test Agency';
        account.Certifications__c = 'CPCU\nCIC';
        account.Community_Involvement__c = 'Volunteer';
        account.Approach__c = 'Client-focused';
        account.Target_Market__c = 'Small business';
        account.Lead_Generation_Strategy__c = 'Referrals';
        account.What_Makes_You_a_Great_Insurance_Agent__c = 'Experience';
        account.Marketing_Niche__c = 'Commercial';
        account.Agent_Bio__c = 'Existing bio';
        return account;
    }

    /**
     * @description Creates a test User for test setup
     * @return User A test user
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static User createTestUser() {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        return new User(
            FirstName = 'Test',
            LastName = 'Employee',
            Email = 'testemployee@test.com',
            Username = 'testemployee' + System.now().getTime() + '@test.com',
            Alias = 'testemp',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = adminProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
    }

    /**
     * @description Creates a test Employee Account for test setup
     * @param testUser The user to associate with the account
     * @return Account A test employee account
     */
    public static Account createTestEmployeeAccount(User testUser) {
        Id employeeRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        Account employeeAccount = new Account();
        employeeAccount.RecordTypeId = employeeRecordTypeId;
        employeeAccount.Name = 'Test Employee';
        employeeAccount.VRNA__Email__c = 'testemployee@test.com';
        employeeAccount.VRNA__Active_Employee__c = true;
        employeeAccount.VRNA__Producers_User_Record__c = testUser.Id;
        employeeAccount.VRNA__First_Name__c = 'John';
        employeeAccount.VRNA__Last_Name__c = 'Doe';
        employeeAccount.Residence_Address__City__s = 'Atlanta';
        employeeAccount.Residence_Address__StateCode__s = 'GA';
        employeeAccount.VRNA__License_State__c = 'GA';
        employeeAccount.Years_In_Industry__c = 10;
        employeeAccount.Agent_Bio__c = 'Existing bio';
        employeeAccount.National_Producer_Number__c = 'NPN123456';
        return employeeAccount;
    }

    /**
     * @description Creates a test non-Employee Account
     * @return Account A test non-employee account
     */
    public static Account createTestNonEmployeeAccount() {
        Id nonEmployeeRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Individual_Account_Suspect_Prospect')
            .getRecordTypeId();
        Account nonEmployeeAccount = new Account();
        nonEmployeeAccount.RecordTypeId = nonEmployeeRecordTypeId;
        nonEmployeeAccount.Name = 'Non Employee';
        nonEmployeeAccount.VRNA__First_Name__c = 'Jane';
        nonEmployeeAccount.VRNA__Last_Name__c = 'Smith';
        return nonEmployeeAccount;
    }

    // ==================== HELPER METHODS ====================

    /**
     * @description Gets an Employee Account from test data
     * @return Account The first Employee account found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Account getEmployeeAccount() {
        return [
            SELECT Id, National_Producer_Number__c
            FROM Account
            WHERE RecordType.DeveloperName = 'Employee'
            LIMIT 1
        ];
    }

    /**
     * @description Gets a non-Employee Account from test data
     * @return Account The first non-Employee account found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Account getNonEmployeeAccount() {
        return [SELECT Id FROM Account WHERE RecordType.DeveloperName != 'Employee' LIMIT 1];
    }

    /**
     * @description Asserts that an exception contains expected message text
     * @param e The exception to check
     * @param expectedText The text that should be in the exception message
     * @param message The assertion message
     */
    public static void assertExceptionContains(Exception e, String expectedText, String message) {
        System.assert(e.getMessage().contains(expectedText), message);
    }

    /**
     * @description Asserts that an AuraHandledException contains expected message text
     * @param e The exception to check
     * @param expectedText The text that should be in the exception message
     * @param message The assertion message
     */
    public static void assertAuraExceptionContains(AuraHandledException e, String expectedText, String message) {
        System.assert(e.getMessage().contains(expectedText), message);
    }
}
