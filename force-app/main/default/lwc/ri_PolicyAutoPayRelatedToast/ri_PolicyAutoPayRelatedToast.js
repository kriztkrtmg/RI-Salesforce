import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { getFieldValue } from 'lightning/uiRecordApi';

const FIELD = "VRNA__Policy__c.Show_Warning_Toast__c";
const TITLE = 'Important Update: Automatic Payment Required';
const MESSAGE = 'All new direct-bill personal lines policies, excluding mortgage-billed policies, must now be rolled in automatic payments. This ensures timely payments and uninterrupted coverage. Thank you for your cooperation.';

export default class RI_PolicyAutoPayRelatedToast extends LightningElement {
    @api recordId;

    @wire(getRecord, { recordId: "$recordId", fields: [FIELD] })
    wiredPolicy({error, data}) {
        if (data) {
            if (getFieldValue(data, FIELD)) {
                this.showWarningToast();
                this.updateWarningDisplayed();
            }
        } else if (error) {
            console.error('Error loading VRNA__Policy__c.Show_Warning_Toast__c: ', error);
        }
    }

    showWarningToast() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: TITLE,
                message: MESSAGE,
                variant: 'warning',
                mode: 'sticky'
            })
        );
    }

    updateWarningDisplayed() {
        const fields = { Id : this.recordId, Show_Warning_Toast__c : false };
        updateRecord({ fields })
            .then(() => {
                console.log('Show_Warning_Toast__c updated to false');
            })
            .catch(error => {
                console.error('Error updating Show_Warning_Toast__c:', error);
            });
    }
}