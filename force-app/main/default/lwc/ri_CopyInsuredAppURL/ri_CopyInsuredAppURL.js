import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import BASE_URL from '@salesforce/label/c.Insured_App_Base_URL';
import encryptedString from '@salesforce/apex/RI_Utils.encryptString';

export default class Ri_CopyInsuredAppURL extends LightningElement {
    @api recordId;
    fieldValue;

    @api
    invoke() {
        this.handleCopyLink();
    }

    handleCopyLink() {
        encryptedString({ plainText: this.recordId })
            .then((result) => {
                this.fieldValue = `${BASE_URL}${result}`;
                if (this.fieldValue) {
                    this.copyToClipboard(this.fieldValue);
                } else {
                    this.showToast('Warning', 'No link to copy.', 'warning');
                    this.closeQuickAction();
                }
            })
            .catch((error) => {
                this.showToast('Error', 'Failed to load record', 'error');
                this.closeQuickAction();
            });
    }

    copyToClipboard(data) {
        navigator.clipboard.writeText(data)
            .then(() => {
                this.showToast('Success', 'Link copied to clipboard!', 'success');
                this.closeQuickAction();
            })
            .catch(error => {
                this.showToast('Error', 'Failed to copy link: ' + error.message, 'error');
                this.closeQuickAction();
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    closeQuickAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}
