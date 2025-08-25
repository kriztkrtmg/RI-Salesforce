@IsTest
private class RI_EnigmaOutBoundApi_TEST {
    @IsTest
    static void testGetAgentCredentialsSuccess() {
        // Create test user (admin)
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Insert a test Agent_Carrier_Credential__c record
            Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c(
                Agent__c = adminUser.Id,
                Username__c = 'testuser',
                Password__c = 'testpass',
                Sub_Code__c = 'SUB123',
                Carrier_Code__c = 'CARRIER1',
                State__c = 'NY',
                Policy_Type__c = 'Homeowners'
            );
            insert cred;

            // Prepare request payload
            RI_EnigmaRequestPayload reqPayload = new RI_EnigmaRequestPayload();
            reqPayload.agentId = adminUser.Id;
            reqPayload.policyTypes = new List<String>{ 'HOME', 'AUTO' }; // Use LOB codes
            reqPayload.states = new List<String>{ 'NY', 'CA' };
            reqPayload.carrierCodes = new List<String>{ 'CARRIER1' };
            String jsonPayload = JSON.serialize(reqPayload);

            // Set up RestContext
            RestRequest req = new RestRequest();
            req.requestBody = Blob.valueOf(jsonPayload);
            req.httpMethod = 'POST';
            RestResponse res = new RestResponse();
            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_EnigmaOutBoundApi.getAgentCredentials();
            Test.stopTest();

            System.assertEquals(200, RestContext.response.statusCode, 'Should return 200 for valid request');
            String responseBody = RestContext.response.responseBody != null
                ? RestContext.response.responseBody.toString()
                : null;
            System.assertNotEquals(null, responseBody, 'Response body should not be null');
            RI_EnigmaResponsePayload resp = (RI_EnigmaResponsePayload) JSON.deserialize(
                responseBody,
                RI_EnigmaResponsePayload.class
            );
            System.assert(
                resp.credentials != null && resp.credentials.size() > 0,
                'Should return at least one credential'
            );
            System.assertEquals('testuser', resp.credentials[0].username, 'Username should match');
            System.assert(resp.credentials[0].password != null, 'Password should be available for outbound request');
        }
    }

    @IsTest
    static void testGetAgentCredentialsBadJson() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Set up RestContext with invalid JSON
            RestRequest req = new RestRequest();
            req.requestBody = Blob.valueOf('{bad json');
            req.httpMethod = 'POST';
            RestResponse res = new RestResponse();
            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_EnigmaOutBoundApi.getAgentCredentials();
            Test.stopTest();

            System.assertEquals(400, RestContext.response.statusCode, 'Should return 400 for bad JSON');
            System.assert(
                RestContext.response.responseBody != null &&
                RestContext.response.responseBody.toString().contains('Unexpected'),
                'Should contain error message'
            );
        }
    }

    @IsTest
    static void testGetAgentCredentialsServiceException() {
        // Create a user but do not insert any credentials, and use a payload that will cause no results
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Prepare request payload with valid JSON but no matching credentials
            RI_EnigmaRequestPayload reqPayload = new RI_EnigmaRequestPayload();
            reqPayload.agentId = adminUser.Id;
            reqPayload.policyTypes = new List<String>{ 'AUTO' }; // Use LOB code
            reqPayload.states = new List<String>{ 'NY' };
            reqPayload.carrierCodes = new List<String>{ 'NONEXISTENT' };
            String jsonPayload = JSON.serialize(reqPayload);

            // Set up RestContext
            RestRequest req = new RestRequest();
            req.requestBody = Blob.valueOf(jsonPayload);
            req.httpMethod = 'POST';
            RestResponse res = new RestResponse();
            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_EnigmaOutBoundApi.getAgentCredentials();
            Test.stopTest();

            System.assertEquals(200, RestContext.response.statusCode, 'Should return 200 even if no credentials found');
            String responseBody = RestContext.response.responseBody != null
                ? RestContext.response.responseBody.toString()
                : null;
            System.assertNotEquals(null, responseBody, 'Response body should not be null');
            RI_EnigmaResponsePayload resp = (RI_EnigmaResponsePayload) JSON.deserialize(
                responseBody,
                RI_EnigmaResponsePayload.class
            );
            System.assertEquals(0, resp.credentials.size(), 'Should return zero credentials for no match');
        }
    }
}
