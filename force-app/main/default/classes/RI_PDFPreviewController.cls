public with sharing class RI_PDFPreviewController {
    
    @AuraEnabled
    public static String getPDFPreviewUrl(String base64Data, String fileName) {
        try {
            System.debug('=== RI_PDFPreviewController.getPDFPreviewUrl START ===');
            System.debug('fileName: ' + fileName);
            System.debug('base64Data length: ' + (base64Data != null ? String.valueOf(base64Data.length()) : 'null'));
            System.debug('base64Data is null: ' + (base64Data == null));
            System.debug('fileName is null: ' + (fileName == null));
            
            // Validate inputs
            if (String.isBlank(base64Data)) {
                System.debug('ERROR: Base64 data is blank');
                throw new AuraHandledException('Base64 data is required');
            }
            
            if (String.isBlank(fileName)) {
                System.debug('ERROR: File name is blank');
                throw new AuraHandledException('File name is required');
            }
            
            // Check base64 data size (Salesforce has limits)
            if (base64Data.length() > 6000000) { // ~4.5MB base64 = ~3.4MB binary
                System.debug('ERROR: Base64 data too large: ' + base64Data.length() + ' characters');
                throw new AuraHandledException('File size too large. Maximum size is approximately 3.4MB.');
            }
            
            // Validate base64 data format
            try {
                System.debug('About to decode base64 data...');
                Blob testBlob = EncodingUtil.base64Decode(base64Data);
                System.debug('Base64 decode successful. Blob size: ' + testBlob.size() + ' bytes');
                System.debug('Blob is null: ' + (testBlob == null));
            } catch (Exception decodeError) {
                System.debug('ERROR: Invalid base64 data format: ' + decodeError.getMessage());
                System.debug('ERROR: Decode error stack trace: ' + decodeError.getStackTraceString());
                throw new AuraHandledException('Invalid file data format: ' + decodeError.getMessage());
            }
            
            // Create a ContentVersion record with the PDF data
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            cv.VersionData = EncodingUtil.base64Decode(base64Data);
            cv.IsMajorVersion = true;
            
            System.debug('About to insert ContentVersion...');
            System.debug('ContentVersion Title: ' + cv.Title);
            System.debug('ContentVersion PathOnClient: ' + cv.PathOnClient);
            System.debug('ContentVersion VersionData size: ' + cv.VersionData.size() + ' bytes');
            
            try {
                insert cv;
                System.debug('ContentVersion inserted successfully with ID: ' + cv.Id);
            } catch (DmlException dmlError) {
                System.debug('ERROR: DML Exception during ContentVersion insert: ' + dmlError.getMessage());
                throw new AuraHandledException('Failed to save file: ' + dmlError.getMessage());
            }
            
            // Get the ContentDocument ID
            try {
                cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
                System.debug('ContentDocumentId retrieved: ' + cv.ContentDocumentId);
            } catch (Exception queryError) {
                System.debug('ERROR: Failed to query ContentVersion after insert: ' + queryError.getMessage());
                throw new AuraHandledException('Failed to retrieve file information: ' + queryError.getMessage());
            }
            
            // Return the Visualforce page URL with the ContentDocument ID
            String previewUrl = '/apex/RI_PDFPreview?id=' + cv.ContentDocumentId;
            System.debug('Preview URL generated: ' + previewUrl);
            System.debug('=== RI_PDFPreviewController.getPDFPreviewUrl END ===');
            
            return previewUrl;
            
        } catch (AuraHandledException e) {
            System.debug('AuraHandledException in getPDFPreviewUrl: ' + e.getMessage());
            throw e; // Re-throw AuraHandledException as-is
        } catch (Exception e) {
            System.debug('ERROR in getPDFPreviewUrl: ' + e.getMessage());
            System.debug('ERROR stack trace: ' + e.getStackTraceString());
            System.debug('ERROR type: ' + e.getTypeName());
            throw new AuraHandledException('Error creating PDF preview: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static String getContentVersionPreviewUrl(Id contentVersionId) {
        try {
            // Return the Visualforce page URL with the ContentVersion ID
            return '/apex/RI_PDFPreview?id=' + contentVersionId;
        } catch (Exception e) {
            throw new AuraHandledException('Error getting preview URL: ' + e.getMessage());
        }
    }
} 