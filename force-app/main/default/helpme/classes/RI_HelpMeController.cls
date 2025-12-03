/**
 * @description Controller for HelpMe functionality with automatic context capture
 * @author Salesforce Developer
 * @date 2025
 */
public with sharing class RI_HelpMeController {
    
    /**
     * @description Creates HTML string with embedded screenshot image
     * @param base64Image Base64 encoded image (without data URI prefix)
     * @return HTML string with embedded image
     */
    private static String createScreenshotHtml(String base64Image) {
        // Ensure base64 string doesn't have data URI prefix
        String cleanBase64 = base64Image;
        if (base64Image.startsWith('data:image')) {
            // Extract base64 part after comma
            cleanBase64 = base64Image.substring(base64Image.indexOf(',') + 1);
        }
        
        // Create HTML with embedded base64 image
        String html = '<img src="data:image/png;base64,' + cleanBase64 + '" ' +
                     'alt="HelpMe Screenshot" ' +
                     'style="max-width: 100%; height: auto; border: 1px solid #ddd; border-radius: 4px;"/>';
        
        return html;
    }
    
    /**
     * @description Attaches screenshot to existing HelpMe record
     * @param recordId HelpMe record ID
     * @param base64Image Base64 encoded image
     * @param fileName File name for the screenshot
     * @return Map with success status
     */
    @AuraEnabled
    public static Map<String, String> attachScreenshotToRecord(
        String recordId, 
        String base64Image, 
        String fileName
    ) {
        try {
            if (String.isBlank(recordId) || String.isBlank(base64Image)) {
                throw new AuraHandledException('Record ID and screenshot are required');
            }
            
            // Update Screenshot__c field
            if (Schema.sObjectType.HelpMe__c.isUpdateable()) {
                HelpMe__c helpMe = new HelpMe__c(
                    Id = recordId,
                    Screenshot__c = createScreenshotHtml(base64Image)
                );
                update helpMe;
            }
            
            // Also attach as file
            attachScreenshot(recordId, base64Image, fileName);
            
            Map<String, String> result = new Map<String, String>();
            result.put('success', 'true');
            return result;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error attaching screenshot: ' + e.getMessage());
        }
    }
    
    /**
     * @description Attaches screenshot to HelpMe record (private helper)
     * @param recordId HelpMe record ID
     * @param base64Image Base64 encoded image
     * @param fileName File name for the screenshot
     */
    private static void attachScreenshot(String recordId, String base64Image, String fileName) {
        try {
            // Check CRUD permissions
            if (!Schema.sObjectType.ContentVersion.isCreateable() || 
                !Schema.sObjectType.ContentDocumentLink.isCreateable()) {
                System.debug('Insufficient permissions to attach screenshot');
                return;
            }
            
            ContentVersion contentVersion = new ContentVersion();
            contentVersion.Title = String.isNotBlank(fileName) ? fileName : 'HelpMe_Screenshot_' + Datetime.now().format('yyyy-MM-dd_HH-mm-ss');
            contentVersion.PathOnClient = contentVersion.Title + '.png';
            contentVersion.VersionData = EncodingUtil.base64Decode(base64Image);
            contentVersion.IsMajorVersion = true;
            contentVersion.ContentLocation = 'S';
            
            insert contentVersion;
            
            ContentVersion insertedContentVersion = [
                SELECT Id, ContentDocumentId 
                FROM ContentVersion 
                WHERE Id = :contentVersion.Id 
                LIMIT 1
            ];
            
            ContentDocumentLink contentLink = new ContentDocumentLink();
            contentLink.LinkedEntityId = recordId;
            contentLink.ContentDocumentId = insertedContentVersion.ContentDocumentId;
            contentLink.ShareType = 'V';
            
            insert contentLink;
            
        } catch (Exception e) {
            System.debug('Error attaching screenshot: ' + e.getMessage());
            // Don't throw - screenshot is optional
        }
    }
}

