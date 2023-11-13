@SuppressWarnings('PMD.MethodNamingConventions,PMD.VariableNamingConventions')
@IsTest
private class RI_CompleteDocumentRequestAPI_TEST {
    
    @IsTest 
    private static void testDoPutWithStatusCompleted(){
        List<Profile> adminProfiles = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        
        User adminUser = RI_TestUtility.createUser('Test', 'Admin', adminProfiles[0].Id);
        adminUser.Id = null;
        insert adminUser;
        
        System.runAs(adminUser) {
            Account account = RI_TestUtility.createAccount('Personal Test');
            insert account;
            
            Contact contact = RI_TestUtility.createContact();
            contact.AccountId = account.Id;
            Insert contact;
            
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
            insert policy;

            Document_Request__c docrequest = RI_TestUtility.createDocumentRequest(false);
            docrequest.Type__c = 'Personal';
            docrequest.Product_Type__c = 'AUTO';
            docrequest.Document_Types__c = 'Drivers_License';
            docrequest.Policy__c = policy.Id;
            insert docrequest;

            RI_IncomingDocumentRequest requestWrapper = new RI_IncomingDocumentRequest(docrequest.Id, 'COMPLETED', '');

            RestRequest request = new RestRequest();
            request.requestUri = URL.getOrgDomainUrl() + '/services/apexrest/document/request';
            request.httpMethod = 'PUT';
            request.requestBody = Blob.valueOf(JSON.serialize(requestWrapper));
            RestContext.request = request;
            
            RestContext.response = new RestResponse();
            
            Test.startTest();
            RI_CompleteDocumentRequestAPI.doPut();
            System.assertEquals(200, RestContext.response.statusCode, 'Status code is not 200');
            Test.stopTest();
        }
    }
    
    @IsTest
    private static void testDoPutWithStatusError(){
        List<Profile> adminProfiles = [SELECT Id FROM Profile WHERE Name = 'System Administrator'];
        
        User adminUser = RI_TestUtility.createUser('Test', 'Admin', adminProfiles[0].Id);
        adminUser.Id = null;
        insert adminUser;

        System.runAs(adminUser) {

            Account account = RI_TestUtility.createAccount('Personal Test');
            insert account;
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
            insert policy;

            Document_Request__c docrequest = RI_TestUtility.createDocumentRequest(false);
            docrequest.Type__c = 'Personal';
            docrequest.Product_Type__c = 'AUTO';
            docrequest.Document_Types__c = 'Drivers_License';
            docrequest.Policy__c = policy.Id;
            insert docrequest;

            RI_IncomingDocumentRequest requestWrapper = new RI_IncomingDocumentRequest(docrequest.Id, 'ERROR', 'Test Error');
            
            RestRequest request = new RestRequest();
            request.requestUri = URL.getOrgDomainUrl() + '/services/apexrest/document/request';
            request.httpMethod = 'PUT';
            request.requestBody = Blob.valueOf(JSON.serialize(requestWrapper));
            RestContext.request = request;
            
            RestContext.response = new RestResponse();
            
            Test.startTest();
            RI_CompleteDocumentRequestAPI.doPut();
            System.assertEquals(200, RestContext.response.statusCode, 'Status code is not 200');
            Test.stopTest();
        }
    }
}