import { LightningElement, api, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import sendToDocuSeal from '@salesforce/apex/RI_TruckingFormController.sendToDocuSeal';

export default class GenerateTruckingForm extends LightningElement {
    @api recordId;
    @track isLoading = false;
    @track templateResponse;
    @track pdfFileName;

    @api invoke() {
        this.handleGenerateForm();
    }

    handleGenerateForm() {
        this.isLoading = true;
    
        if (!this.recordId) {
            this.handleError('No Account ID provided');
            return;
        }
    
        sendToDocuSeal({ accountId: this.recordId })
            .then((result) => {
                this.isLoading = false;
    
                const parsedResult = JSON.parse(result);
    
                if (parsedResult.documents && parsedResult.documents.length > 0) {
                    this.templateResponse = parsedResult.documents[0].url;
                    this.pdfFileName = parsedResult.documents[0].filename;
    
                    // ✅ Open PDF in new tab
                    window.open(this.templateResponse, '_blank');
    
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: `Trucking Form PDF "${this.pdfFileName}" sent to DocuSeal.`,
                            variant: 'success'
                        })
                    );
                } else {
                    throw new Error('No documents found in the DocuSeal response.');
                }
    
                this.closeAction();
            })
            .catch((error) => {
                this.isLoading = false;
                this.handleError(this.getErrorMessage(error));
            });
    }

    getErrorMessage(error) {
        if (typeof error === 'string') return error;
        if (error.body?.message) return error.body.message;
        if (error.message) return error.message;
        return 'Unknown error occurred.';
    }

    handleError(message) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message,
                variant: 'error'
            })
        );
        this.closeAction();
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}