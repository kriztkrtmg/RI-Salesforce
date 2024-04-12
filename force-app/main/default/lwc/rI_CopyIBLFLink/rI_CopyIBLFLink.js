import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

const OBJECT_API_NAME = 'Inbound_Lead_Form__c';
const FIELD_API_NAME = 'Link__c';
const FIELD_PATH = `${OBJECT_API_NAME}.${FIELD_API_NAME}`;

export default class GenericCopyField extends LightningElement {
    @api recordId;

    @wire(getRecord, {
        recordId: '$recordId', 
        fields: [FIELD_PATH]
    })
    wiredRecord({ error, data }) {
        if (error) {
            this.showToast('Error', 'Failed to load record', 'error');
            this.closeQuickAction();
        } else if (data) {
            this.fieldValue = data.fields[FIELD_API_NAME].value;
        }
    }

    @api
    invoke() {
        if (this.fieldValue) {
            this.copyToClipboard(this.fieldValue);
        } else {
            this.showToast('Warning', 'No link to copy.', 'warning');
            this.closeQuickAction();
        }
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
