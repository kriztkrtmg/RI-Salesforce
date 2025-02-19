import { LightningElement, api, wire } from 'lwc';
import { getFieldValue, getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from "lightning/platformShowToastEvent";


const FILE_URL_FIELD = "Call_Log__c.Audio_File__c";
const TITLE = "Audio file not found";
const MESSAGE = "There is no audio file available for this call.";


export default class Ri_S3AudioDownloader extends LightningElement {

    @api recordId;
    fileUrl;

    @api invoke(){
        this.handleClick();
    }

    @wire(getRecord, { recordId: "$recordId", fields: [FILE_URL_FIELD] })
    wiredRecord({ error, data }) {
        if (data) {
            this.fileUrl = getFieldValue(data, FILE_URL_FIELD) || '';
        } else if (error) {
            console.error('Error fetching record:', error);
        }
    }

    handleClick() {
        if (this.fileUrl) {
            this.checkUrlAccessibility(this.fileUrl);
        } else {
            this.showToast();
        }
    }

    async checkUrlAccessibility(url) {
        try {
            const response = await fetch(url);
            if (response.ok) {
                window.open(url, "_blank");
            } else {
                this.showToast();
            }
        } catch (error) {
            console.error('Error checking URL:', error);
            this.showToast();
        }
    }

    showToast() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: TITLE,
                message: MESSAGE,
                variant: "info",
                mode: "pester"
            })
        );
    }
}