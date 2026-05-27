@IsTest
private class RI_PatchRestApi_TEST {
    @TestSetup
    static void setup() {
        User admin = RI_CapApi_TestData.adminUser();
        System.runAs(admin) {
            Account a = new Account(
                Name = 'REST Test',
                Legacy_AccountId__c = 'acc-rest',
                VRNA__First_Name__c = 'R',
                VRNA__Last_Name__c = 'U',
                VRNA__Email__c = 'r@example.com',
                Phone = '5550004444'
            );
            insert a;
            Contact c = new Contact(
                AccountId = a.Id,
                Legacy_ContactId__c = 'ctc-rest',
                FirstName = 'X',
                LastName = 'Y',
                Email = 'xy@example.com'
            );
            insert c;
            VRNA__Policy__c p = new VRNA__Policy__c(
                Legacy_PolicyId__c = 'pol-rest',
                VRNA__Account__c = a.Id,
                VRNA__Status__c = 'Submission to Underwriters',
                VRNA__Effective_Date__c = Date.newInstance(2026, 1, 1),
                VRNA__Expiration_Date__c = Date.newInstance(2027, 1, 1)
            );
            insert p;
        }
    }

    private static void setRest(String method, String uri, String body) {
        RestRequest req = new RestRequest();
        req.httpMethod = method;
        req.requestURI = uri;
        if (body != null) {
            req.requestBody = Blob.valueOf(body);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    @IsTest
    static void accountPatchUpdatesAndReturns200() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('PATCH', '/api/v2/cap/accounts/acc-rest', '{"phone":"5557778888"}');
            RI_AccountRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            Account a = [SELECT Phone FROM Account WHERE Legacy_AccountId__c = 'acc-rest'];
            System.assertEquals('5557778888', a.Phone);
        }
    }

    @IsTest
    static void accountPatchUnknownReturnsConflict() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('PATCH', '/api/v2/cap/accounts/nope', '{"phone":"5550000000"}');
            RI_AccountRestApi.handlePatch();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void contactPatchUpdatesAndReturns200() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('PATCH', '/api/v2/cap/contacts/ctc-rest', '{"role":"spouse","isPrimary":true}');
            RI_ContactRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            Contact c = [SELECT Contact_Role__c, Is_Primary__c FROM Contact WHERE Legacy_ContactId__c = 'ctc-rest'];
            System.assertEquals('spouse', c.Contact_Role__c);
            System.assertEquals(true, c.Is_Primary__c);
        }
    }

    @IsTest
    static void policyPatchUpdates() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('PATCH', '/api/v2/cap/policies/pol-rest', '{"policyNumber":"PN-1"}');
            RI_PolicyRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            VRNA__Policy__c p = [
                SELECT VRNA__Policy_Number__c
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c = 'pol-rest'
            ];
            System.assertEquals('PN-1', p.VRNA__Policy_Number__c);
        }
    }

    @IsTest
    static void policyPatchCoverages() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-rest' LIMIT 1];
            String body = '{"coverages":[{"type":"bodily_injury_liability","perOccurrenceLimit":300000}]}';
            setRest('PATCH', '/api/v2/cap/policies/pol-rest/coverages', body);
            RI_PolicyRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertEquals(1, [SELECT COUNT() FROM RI_Coverage__c WHERE Policy__c = :policy.Id]);
        }
    }

    @IsTest
    static void policyPatchDriversWithAccount() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body = '{"drivers":[{"driverId":"drv-r-1","firstName":"A","lastName":"B","licenseNumber":"CO-R1","licenseState":"CO","isPrimary":true,"relationship":"insured"}]}';
            setRest('PATCH', '/api/v2/cap/policies/pol-rest/drivers', body);
            RI_PolicyRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertEquals(1, [SELECT COUNT() FROM Driver__c WHERE Legacy_DriverId__c = 'drv-r-1']);
        }
    }

    @IsTest
    static void policyPatchVehicles() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body = '{"vehicles":[{"vehicleId":"veh-r-1","vin":"1HGCV1F34LA000001","year":2024,"make":"Honda","model":"Accord","usage":"pleasure","ownershipType":"owned"}]}';
            setRest('PATCH', '/api/v2/cap/policies/pol-rest/vehicles', body);
            RI_PolicyRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertEquals(1, [SELECT COUNT() FROM Vehicle__c WHERE Legacy_VehicleId__c = 'veh-r-1']);
        }
    }

    @IsTest
    static void policyPatchMissingIdReturns400() {
        setRest('PATCH', '/api/v2/policies', '{}');
        RI_PolicyRestApi.handlePatch();
        System.assertEquals(400, RestContext.response.statusCode);
    }
}
