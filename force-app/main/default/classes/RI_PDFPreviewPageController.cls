public with sharing class RI_PDFPreviewPageController {
    
    private final String versionData;
    
    public RI_PDFPreviewPageController() {
        System.debug('=== RI_PDFPreviewPageController Constructor START ===');
        
        String contentDocumentId = ApexPages.currentPage().getParameters().get('id');
        System.debug('contentDocumentId from URL: ' + contentDocumentId);
        
        if (String.isNotBlank(contentDocumentId)) {
            try {
                // Query the ContentVersion to get the PDF data
                ContentVersion cv = [
                    SELECT Id, VersionData, Title 
                    FROM ContentVersion 
                    WHERE ContentDocumentId = :contentDocumentId 
                    AND IsLatest = true 
                    LIMIT 1
                ];
                
                System.debug('ContentVersion found: ' + cv.Id + ', Title: ' + cv.Title);
                
                // Convert the blob data to base64
                versionData = EncodingUtil.base64Encode(cv.VersionData);
                System.debug('Base64 data length: ' + versionData.length());
                System.debug('=== RI_PDFPreviewPageController Constructor END ===');
                
            } catch (Exception e) {
                System.debug('First query failed: ' + e.getMessage());
                // If no ContentVersion found, try to get it directly by ID
                try {
                    ContentVersion cv = [
                        SELECT Id, VersionData, Title 
                        FROM ContentVersion 
                        WHERE Id = :contentDocumentId 
                        LIMIT 1
                    ];
                    
                    System.debug('Second query succeeded: ' + cv.Id + ', Title: ' + cv.Title);
                    versionData = EncodingUtil.base64Encode(cv.VersionData);
                    System.debug('Base64 data length: ' + versionData.length());
                    System.debug('=== RI_PDFPreviewPageController Constructor END ===');
                    
                } catch (Exception e2) {
                    System.debug('Second query also failed: ' + e2.getMessage());
                    versionData = '';
                    ApexPages.addMessage(new ApexPages.Message(
                        ApexPages.Severity.ERROR, 
                        'Error loading PDF: ' + e2.getMessage()
                    ));
                }
            }
        } else {
            System.debug('No ContentDocument ID provided in URL');
            versionData = '';
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR, 
                'No ContentDocument ID provided'
            ));
        }
        System.debug('=== RI_PDFPreviewPageController Constructor END ===');
    }
    
    public String getVersionData() {
        return versionData;
    }
    
    // Test method to verify the controller is working
    public String getTestMessage() {
        return 'RI_PDFPreviewPageController is working!';
    }
} 