/**
 * @description       : Test class for RI_DocuSealTemplatePDFController
 * @author            : Arijeet
 * @last modified on  : 06-21-2025
 **/
@isTest
private class RI_DocuSealTemplatePDFController_TEST {
    @isTest
    static void testUploadFileSuccess() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );
            insert testCred;
            // Arrange
            String parentID = '001XXXXXXXXXXXXXXX';
            String templateName = 'Test Template';
            String fileName = 'test.pdf';
            String base64Data = 'data:application/pdf;base64,JVBERi0xLjQKJcfs...'; // Mock base64 data
            List<Map<String, Object>> fieldParams = null;

            // Act
            Test.startTest();
            String result = RI_DocuSealTemplatePDFController.uploadFile(
                parentID,
                templateName,
                fileName,
                base64Data,
                fieldParams
            );
            Test.stopTest();

            // Assert
            System.assertNotEquals(null, result, 'The result should not be null');
        }
    }

    @isTest
    static void testUploadFileFailure() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Arrange
            String parentID = null; // Invalid parentID
            String templateName = 'Test Template';
            String fileName = 'test.pdf';
            String base64Data = 'data:application/pdf;base64,JVBERi0xLjQKJcfs...'; // Mock base64 data
            List<Map<String, Object>> fieldParams = new List<Map<String, Object>>();

            // Act & Assert
            Test.startTest();
            try {
                RI_DocuSealTemplatePDFController.uploadFile(parentID, templateName, fileName, base64Data, fieldParams);
                System.assert(false, 'Expected an exception to be thrown');
            } catch (AuraHandledException e) {
                System.assertEquals('Script-thrown exception', e.getMessage(), 'Expected error message');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testGenerateJWTSuccess() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
                webhook_key__c = 'testWebhookKey',
                key__c = 'adminKey',
                adminEmail__c = 'admin@renegadeinsurance.com'
            );
            insert testCred;
            // Arrange
            Map<String, String> submissionBody = new Map<String, String>();

            // Act
            Test.startTest();
            submissionBody.put('key1', 'value1');
            submissionBody.put('key2', 'value2');
            String jwt = RI_DocuSealTemplatePDFController.generateJWT(submissionBody);
            Test.stopTest();

            // Assert
            System.assertNotEquals(null, jwt, 'The JWT should not be null');
        }
    }

    @isTest
    static void testGenerateJWTFailure() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Arrange
            Map<String, String> submissionBody = new Map<String, String>(); // Invalid submission body

            // Act & Assert
            Test.startTest();
            try {
                RI_DocuSealTemplatePDFController.generateJWT(submissionBody);
                System.assert(false, 'Expected an exception to be thrown');
            } catch (Exception e) {
                System.assertEquals('Script-thrown exception', e.getMessage(), 'Expected an exception to be thrown');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testGetSynergyUrlforUpload() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Test.startTest();
            try {
                String url = RI_DocuSealTemplatePDFController.getSynergyUrlforUpload();
                System.assertNotEquals(null, url, 'URL was expected');
            } catch (Exception e) {
                System.assertEquals('Script-thrown exception', e.getMessage(), 'Expected an exception to be thrown');
            }
            Test.stopTest();
        }
    }
}
