public with sharing class RI_DocumentPreviewController {
    /**
     * Upload file to ContentVersion and return the ContentVersion ID
     * @param fileName The name of the file
     * @param base64Data The base64 encoded file data
     * @param contentType The MIME type of the file
     * @return String The ContentVersion ID
     */
    @AuraEnabled
    public static String uploadFileToContentVersion(String fileName, String base64Data, String contentType) {
        try {
            System.debug(
                'Starting file upload - fileName: ' +
                    fileName +
                    ', contentType: ' +
                    contentType +
                    ', base64Data length: ' +
                    (base64Data != null ? base64Data.length() : 0)
            );

            // Validate inputs
            if (String.isBlank(fileName)) {
                throw new AuraHandledException('File name is required');
            }
            if (String.isBlank(base64Data)) {
                throw new AuraHandledException('File data is required');
            }

            // Check file size (Salesforce limit is 2GB for ContentVersion)
            Integer fileSizeBytes = EncodingUtil.base64Decode(base64Data).size();
            if (fileSizeBytes > 2000000000) {
                // 2GB limit
                throw new AuraHandledException('File size exceeds the 2GB limit');
            }

            System.debug('File size: ' + fileSizeBytes + ' bytes');

            // Create ContentVersion record
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            cv.VersionData = EncodingUtil.base64Decode(base64Data);
            cv.ContentLocation = 'S'; // Salesforce

            // Set NetworkId only if we're in a community context
            try {
                String networkId = Network.getNetworkId();
                if (networkId != null) {
                    cv.NetworkId = networkId;
                }
            } catch (Exception networkEx) {
                // Ignore network context errors - this is optional
                System.debug('Network context not available: ' + networkEx.getMessage());
            }

            // Insert the ContentVersion
            insert cv;

            // Return the ContentVersion ID
            return cv.Id;
        } catch (Exception e) {
            System.debug('Error uploading file to ContentVersion: ' + e.getMessage());
            throw new AuraHandledException('Failed to upload file: ' + e.getMessage());
        }
    }

    /**
     * Get the preview URL for a ContentVersion
     * @param contentVersionId The ContentVersion ID
     * @return String The preview URL
     */
    @AuraEnabled
    public static String getPreviewUrl(String contentVersionId) {
        try {
            // Get the ContentVersion record
            ContentVersion cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersionId];

            // Use Visualforce page URL for hybrid environment compatibility
            String orgDomain = URL.getSalesforceBaseUrl().toExternalForm();
            String previewUrl = orgDomain + '/apex/PDFPreviewPage?contentDocumentId=' + cv.ContentDocumentId;

            return previewUrl;
        } catch (Exception e) {
            System.debug('Error getting preview URL: ' + e.getMessage());
            throw new AuraHandledException('Failed to get preview URL: ' + e.getMessage());
        }
    }
}
