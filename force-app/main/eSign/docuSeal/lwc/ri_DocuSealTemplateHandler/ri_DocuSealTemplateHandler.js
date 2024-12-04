import { LightningElement, track } from 'lwc';
import createTemplate from '@salesforce/apex/RI_DocuSealTemplateController.createTemplate';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_DocuSealTemplateHandler extends LightningElement {
    @track templateName = '';
    @track folderName = '';
    @track htmlContent = '';
    @track templateResponse = null;

    handleTemplateNameChange(event) {
        this.templateName = event.detail.value;
    }

    handleFolderNameChange(event) {
        this.folderName = event.detail.value;
    }

    handleHtmlContentChange(event) {
        this.htmlContent = event.detail.value;
    }

    async createTemplate() {
        if (!this.validateInputs()) return;

        try {
            const result = await createTemplate({
                templateName: this.templateName,
                htmlContent: this.htmlContent,
                folderName: this.folderName,
                additionalConfig: null
            });

            this.templateResponse = result;
            this.showToast('Success', 'Template Created Successfully', 'success');
        } catch (error) {
            this.showToast('Error', error.body.message, 'error');
        }
    }

    validateInputs() {
        const inputs = [
            { field: 'templateName', label: 'Template Name' },
            { field: 'htmlContent', label: 'HTML Content' }
        ];

        for (let input of inputs) {
            if (!this[input.field]) {
                this.showToast('Validation Error', `${input.label} is required`, 'error');
                return false;
            }
        }

        return true;
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}