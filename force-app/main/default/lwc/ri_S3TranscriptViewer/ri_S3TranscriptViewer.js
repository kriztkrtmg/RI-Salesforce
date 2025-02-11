import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import FILE_URL_FIELD from '@salesforce/schema/Call_Log__c.Transcript_Link__c';

export default class ExternalTextViewer extends LightningElement {
    @api recordId;
    fileUrl;
    isModalOpen = false;
    fileContent = 'There is no transcript available for this call.'

    @api invoke() {
        this.isModalOpen = true; // Open the modal
        this.fetchFileContent(); // Fetch data when the action is clicked
    }

    @wire(getRecord, { recordId: '$recordId', fields: [FILE_URL_FIELD] })
    wiredRecord({ error, data }) {
        if (data) {
            this.fileUrl = data.fields?.Transcript_Link__c?.value || '';
        } else if (error) {
            console.error('Error fetching record:', error);
        }
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }

    async fetchFileContent() {
        if (!this.fileUrl) {
            return;
        } 
        
        try {
            const response = await fetch(this.fileUrl);
            console.log(response)
            if (response.ok) {
                this.fileContent = await response.text();
            } else {
                this.fileContent = 'Failed to load file content.';
            }
        } catch (error) {
            this.fileContent = 'Error fetching file content.';
        }
    }
}
