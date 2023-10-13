@SuppressWarnings('PMD.MethodNamingConventions,PMD.VariableNamingConventions')
@IsTest
private class RI_InboundDocumentUploadAPI_TEST {
    
    @IsTest
    private static void testDoPost() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
        
        User adminUser = RI_TestUtility.createUser('Test', 'Admin', adminProfiles[0].Id);
        adminUser.Id = null;
        insert adminUser;
        
        System.runAs(adminUser) {
            StaticResource image = [SELECT Id, SystemModStamp, Body FROM StaticResource WHERE Name = 'CONTENT_VERSION_IMG' LIMIT 1];
            String encImage = EncodingUtil.base64Encode(image.Body);
            Account account = RI_TestUtility.createAccount('Personal Test');
            insert account;
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
            insert policy;
            Document_Request__c docRequestRecord = RI_TestUtility.createDocumentRequest(false);
            docRequestRecord.Type__c = 'Personal';
            docRequestRecord.Product_Type__c = 'AUTO';
            docRequestRecord.Document_Types__c = 'Drivers_License';
            docRequestRecord.Policy__c = policy.Id;
            insert docRequestRecord;
            
            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            RI_IncomingDocumentUploadRequest requestWrapper = new RI_IncomingDocumentUploadRequest();
            requestWrapper.parentId = null;
            requestWrapper.documentRequestId = docRequestRecord.Id;
            requestWrapper.attachmentLabel = 'Test Attachment';
            requestWrapper.attachmentType = 'PNG';
            requestWrapper.attachmentBlob = encImage;
            requestWrapper.documentTypeCode = 'DRIVERS_LICENSE';

            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/document/upload/'; 
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueof(JSON.serialize(requestWrapper));
            RestContext.request = req;
            RestContext.response= res;
            
            Boolean exp;
            String errorMessage = '';
            
            Test.startTest();
            try {
                RI_InboundDocumentUploadAPI.doPost();
                exp = false;
            }
            catch (Exception ex) {
                exp = true;
                errorMessage = ex.getMessage();
            }
            System.assertEquals(false, exp, errorMessage); 
            Test.stopTest();
        }
    }
    
    @IsTest
    private static void testDoPostForExceptionPart() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
        
        User adminUser = RI_TestUtility.createUser('Test', 'Admin', adminProfiles[0].Id);
        adminUser.Id = null;
        insert adminUser;
        
        System.runAs(adminUser) {
            StaticResource image = [SELECT Id, SystemModStamp, Body FROM StaticResource WHERE Name = 'CONTENT_VERSION_IMG' LIMIT 1];
            String encImage = EncodingUtil.base64Encode(image.Body);
            Account account = RI_TestUtility.createAccount('Personal Test');
            insert account;
            
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
            insert policy;

            Document_Request__c docRequestRecord = RI_TestUtility.createDocumentRequest(false);
            docRequestRecord.Type__c = 'Personal';
            docRequestRecord.Product_Type__c = 'AUTO';
            docRequestRecord.Document_Types__c = 'Drivers_License';
            docRequestRecord.Policy__c = policy.Id;
            insert docRequestRecord;
            
            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();

            RI_IncomingDocumentUploadRequest requestWrapper = new RI_IncomingDocumentUploadRequest();
            requestWrapper.parentId = null;
            requestWrapper.documentRequestId = 'FakeId';
            requestWrapper.attachmentLabel = 'Test Attachment';
            requestWrapper.attachmentType = 'PNG';
            requestWrapper.attachmentBlob = encImage;
            requestWrapper.documentTypeCode = 'DRIVERS_LICENSE';
            
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/document/upload/'; 
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueof(JSON.serialize(requestWrapper));
            RestContext.request = req;
            RestContext.response= res;
            
            Test.startTest();
            RI_InboundDocumentUploadAPI.doPost();            
            System.assertEquals(500, RestContext.response.statusCode, 'Status code is not 500');
            Test.stopTest();
        }
    }
    
    @IsTest
    private static void testDoDelete(){
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
        
        User adminUser = RI_TestUtility.createUser('Test', 'Admin', adminProfiles[0].Id);
        adminUser.Id = null;
        insert adminUser;
        
        System.runAs(adminUser) {
            StaticResource image = [SELECT Id,SystemModStamp,Body FROM StaticResource WHERE Name = 'CONTENT_VERSION_IMG' LIMIT 1];
            String encImage = EncodingUtil.base64Encode(image.Body);
            
            ContentVersion cVersion = RI_TestUtility.createContentVersion(encImage, false);
            insert cVersion;
            
            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            
            req.requestURI = URL.getOrgDomainUrl() + '/services/apexrest/document/upload/' + cVersion.id;
            req.httpMethod = 'POST';
            RestContext.request = req;
            RestContext.response= res;
            
            Test.startTest();
            RI_InboundDocumentUploadAPI.doDelete();
            System.assertEquals(200, RestContext.response.statusCode, 'Status code is not 200');
            Test.stopTest();
        }
    }
}