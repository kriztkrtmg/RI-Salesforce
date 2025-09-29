/**
 * @description       : Test class for RI_DocuSealTemplateController
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 06-21-2025
 * @last modified by  : Arijeet
 **/
@isTest
private class RI_DocuSealTemplateController_TEST {
    /**
     * @description Mock class for HTTP callouts
     */
    private class DocuSealMockHttpCallout implements HttpCalloutMock {
        /**
         * @description Responds to the HTTP request
         * @param req The HTTP request
         * @return HttpResponse The response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            if (req.getMethod() == 'GET' && req.getEndpoint().contains('templates')) {
                res.setStatusCode(200);
                res.setBody('{"success": true, "id": "12345"}');
            } else {
                res.setStatusCode(404);
                res.setBody('{"error": "Endpoint not found"}');
            }
            return res;
        }
    }

    @isTest
    static void testCreateTemplateSuccess() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );

            // Insert test record
            insert testCred;

            // Arrange
            String templateName = 'OneTime';
            String htmlContent = '<html>Test Content</html>';
            String folderName = 'Test Folder';
            Map<String, Object> additionalConfig = null;

            // Mock the helper method
            Test.startTest();
            String response = RI_DocuSealTemplateController.createTemplate(
                templateName,
                htmlContent,
                folderName,
                additionalConfig
            );
            Test.stopTest();

            // Assert
            System.assertNotEquals(null, response, 'Test response should not be null');
        }
    }

    @isTest
    static void testGetTemplatesSuccess() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );

            // Insert test record
            insert testCred;
            Test.setMock(HttpCalloutMock.class, new DocuSealMockHttpCallout());

            // Arrange
            String folder = 'OneTime';

            // Mock the helper method
            Test.startTest();
            List<Map<String, Object>> templates = RI_DocuSealTemplateController.getTemplates(folder);
            Test.stopTest();

            // Assert
            System.assertNotEquals(null, templates, 'Expected a list of templates');
        }
    }

    @isTest
    static void testGetTemplatesFailure() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );

            // Insert test record
            insert testCred;
            // Arrange
            String folder = 'Test Folder';

            // Mock the helper method to throw an exception
            Test.startTest();
            try {
                RI_DocuSealTemplateController.getTemplates(folder);
                System.assert(false, 'Expected an exception to be thrown');
            } catch (AuraHandledException e) {
                System.assertEquals('Script-thrown exception', e.getMessage(), 'Expected an exception to be thrown');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testGetFieldMappingsSuccess() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test data
            RI_Docuseal_Template_Field_Map__c testMapping = new RI_Docuseal_Template_Field_Map__c(
                Template_Field__c = 'testTemplateField',
                SF_Field_Name__c = 'testSFField',
                SF_Object_Name__c = 'Account',
                Is_Active__c = true
            );
            insert testMapping;

            Test.startTest();
            List<RI_Docuseal_Template_Field_Map__c> mappings = RI_DocuSealTemplateController.getFieldMappings(
                'Account'
            );
            Test.stopTest();

            System.assertNotEquals(null, mappings, 'Mappings should not be null');
            System.assertEquals(1, mappings.size(), 'Should return one mapping');
            System.assertEquals('testTemplateField', mappings[0].Template_Field__c, 'Template field should match');
        }
    }
}
