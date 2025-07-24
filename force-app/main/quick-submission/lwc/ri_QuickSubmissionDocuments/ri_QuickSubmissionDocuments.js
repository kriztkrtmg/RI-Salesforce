import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiQuickSubmissionDocuments extends LightningElement {
    @api caoData; // Data from CAO step
    @api billingData; // Data from Billing step
    @api lob; // Line of Business
    
    @track isLoading = false;
    @track uploadedFiles = [];
    @track documentNotes = '';
    
    // Accepted file formats
    get acceptedFormats() {
        return ['.pdf', '.docx', '.png', '.jpg', '.jpeg'];
    }
    
    // Handle file upload
    handleFileUpload(event) {
        const files = event.detail.files;
        this.uploadedFiles = [...this.uploadedFiles, ...files];
        this.showToast("Success", `${files.length} file(s) uploaded successfully`, "success");
    }
    
    // Handle file removal
    handleFileRemove(event) {
        const fileIndex = event.currentTarget.dataset.index;
        this.uploadedFiles.splice(fileIndex, 1);
        this.showToast("Success", "File removed successfully", "success");
    }
    
    // Handle document notes change
    handleNotesChange(event) {
        this.documentNotes = event.target.value;
    }
    
    // Validate form
    @api
    validate() {
        // Documents are optional, so validation always passes
        return true;
    }
    
    // Get form data
    @api
    getFormData() {
        return {
            uploadedFiles: this.uploadedFiles,
            documentNotes: this.documentNotes,
            lob: this.lob
        };
    }
    
    // Handle form submission
    handleSubmit() {
        this.isLoading = true;
        
        // Simulate processing time
        setTimeout(() => {
            this.isLoading = false;
            
            this.dispatchEvent(new CustomEvent('documentscomplete', {
                detail: {
                    isValid: true,
                    documentsData: this.getFormData()
                }
            }));
        }, 2000);
    }
    
    // Handle back button
    handleBack() {
        this.dispatchEvent(new CustomEvent('back'));
    }
    
    // Show toast message
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
    
    // Getter for showing uploaded files
    get hasUploadedFiles() {
        return this.uploadedFiles.length > 0;
    }
    
    // Getter for file count
    get fileCount() {
        return this.uploadedFiles.length;
    }
    
    // Getter for total file size
    get totalFileSize() {
        return this.uploadedFiles.reduce((total, file) => total + (file.size || 0), 0);
    }
    
    // Getter for formatted total file size
    get formattedTotalFileSize() {
        return this.formatFileSize(this.totalFileSize);
    }
    
    // Getter for files with formatted sizes
    get filesWithFormattedSizes() {
        return this.uploadedFiles.map(file => ({
            ...file,
            formattedSize: this.formatFileSize(file.size || 0)
        }));
    }
    
    // Format file size
    formatFileSize(bytes) {
        if (bytes === 0) return '0 Bytes';
        const k = 1024;
        const sizes = ['Bytes', 'KB', 'MB', 'GB'];
        const i = Math.floor(Math.log(bytes) / Math.log(k));
        return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
    }
} 