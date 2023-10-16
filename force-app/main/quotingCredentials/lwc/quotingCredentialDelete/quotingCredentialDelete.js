import { LightningElement, api } from 'lwc';
import deleteQuotingCredential from '@salesforce/apex/RI_QuotingCredsController.deleteQuotingCredential';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const ERROR_TITLE = "An error has occurred";
export default class QuotingCredentialDelete extends LightningElement {

    @api providerId;

    isDeleting = false;

    closeModal(){
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    handleDeleteCredentials(){
        this.isDeleting = true;
        deleteQuotingCredential({ providerId : this.providerId})
        .then(result => {
            this.dispatchEvent(new ShowToastEvent({
                title : 'Success',
                message: 'Credentials has been successfully deleted.',
                variant: 'success'
            }));
            this.dispatchEvent(new CustomEvent('deletecreds'));
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title: ERROR_TITLE,
                message: error.body.message,
                variant: "error",
                mode: "sticky",
                duration: 3000 //3 seconds
            }));
        })
        .finally(() => {
            this.isDeleting = true;
            this.closeModal();
        })
    }
}