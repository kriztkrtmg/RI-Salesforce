/**
 * @description Test class for RI_HelpMeController
 * @author Salesforce Developer
 * @date 2025
 */
@IsTest
private class RI_HelpMeController_TEST {
    
    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser@example.com.test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
    }
    
    /**
     * @description Test attaching screenshot to existing HelpMe record
     */
    @IsTest
    static void testAttachScreenshotToRecord() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@example.com.test' LIMIT 1];
        
        System.runAs(testUser) {
            // Create a HelpMe record first
            HelpMe__c helpMe = new HelpMe__c(
                Area__c = 'Technical',
                Priority__c = 'High',
                Subject__c = 'Test Subject',
                Ticket_Details__c = 'Test Details',
                Requestor__c = testUser.Id,
                Status__c = 'New'
            );
            insert helpMe;
            
            // Create a simple base64 image (1x1 pixel PNG)
            String base64Image = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
            
            Test.startTest();
            Map<String, String> result = RI_HelpMeController.attachScreenshotToRecord(
                helpMe.Id,
                base64Image,
                'test_screenshot.png'
            );
            Test.stopTest();
            
            // Verify result
            System.assertEquals('true', result.get('success'), 'Success should be true');
            
            // Verify screenshot was attached
            List<ContentDocumentLink> links = [
                SELECT Id, ContentDocumentId, LinkedEntityId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :helpMe.Id
            ];
            
            System.assertEquals(1, links.size(), 'Screenshot should be attached');
            
            // Verify Screenshot__c field was updated
            HelpMe__c updatedHelpMe = [
                SELECT Id, Screenshot__c
                FROM HelpMe__c 
                WHERE Id = :helpMe.Id
                LIMIT 1
            ];
            
            System.assertNotEquals(null, updatedHelpMe.Screenshot__c, 'Screenshot field should be populated');
            System.assert(updatedHelpMe.Screenshot__c.contains('<img'), 'Screenshot should contain HTML img tag');
        }
    }
    
    /**
     * @description Test error handling when record ID is missing
     */
    @IsTest
    static void testAttachScreenshotWithMissingRecordId() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@example.com.test' LIMIT 1];
        
        System.runAs(testUser) {
            String base64Image = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
            
            Test.startTest();
            try {
                RI_HelpMeController.attachScreenshotToRecord(
                    null,
                    base64Image,
                    'test_screenshot.png'
                );
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Record ID and screenshot are required'));
            }
            Test.stopTest();
        }
    }
    
    /**
     * @description Test screenshot attachment failure doesn't break the method
     */
    @IsTest
    static void testScreenshotAttachmentFailure() {
        User testUser = [SELECT Id FROM User WHERE Username = 'testuser@example.com.test' LIMIT 1];
        
        System.runAs(testUser) {
            // Create a HelpMe record first
            HelpMe__c helpMe = new HelpMe__c(
                Area__c = 'Technical',
                Priority__c = 'High',
                Subject__c = 'Test Subject',
                Ticket_Details__c = 'Test Details',
                Requestor__c = testUser.Id,
                Status__c = 'New'
            );
            insert helpMe;
            
            // Invalid base64 image
            String invalidBase64Image = 'invalid_base64_string';
            
            Test.startTest();
            // Should still update the Screenshot__c field even if file attachment fails
            Map<String, String> result = RI_HelpMeController.attachScreenshotToRecord(
                helpMe.Id,
                invalidBase64Image,
                'test_screenshot.png'
            );
            Test.stopTest();
            
            // Verify result
            System.assertEquals('true', result.get('success'), 'Success should be true');
        }
    }
}

