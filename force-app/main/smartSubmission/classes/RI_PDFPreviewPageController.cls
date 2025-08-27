/**
 * @description
 * Controller for the PDF preview page.
 *
 * @author
 * @version
 * @since
 */
public with sharing class RI_PDFPreviewPageController {
    public String contentDocumentId { get; set; }
    public Boolean isImage { get; set; }

    /**
     * @description
     * Constructor for the RI_PDFPreviewPageController.
     *
     * @return void
     */
    public RI_PDFPreviewPageController() {
        // Get the contentDocumentId from URL parameter
        this.contentDocumentId = ApexPages.currentPage().getParameters().get('contentDocumentId');

        // Check if it's an image by querying the ContentVersion
        if (String.isNotBlank(this.contentDocumentId) && Schema.sObjectType.ContentVersion.isAccessible()) {
            try {
                ContentVersion cv = [
                    SELECT Id, FileType
                    FROM ContentVersion
                    WHERE ContentDocumentId = :this.contentDocumentId AND IsLatest = TRUE
                    LIMIT 1
                ];
                this.isImage = cv.FileType != null && cv.FileType.toLowerCase().startsWith('image/');
            } catch (Exception e) {
                this.isImage = false;
            }
        } else {
            this.isImage = false;
        }
    }
}
