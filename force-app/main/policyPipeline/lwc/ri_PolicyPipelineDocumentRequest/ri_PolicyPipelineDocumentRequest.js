import { LightningElement, wire } from 'lwc';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';

export default class Ri_PolicyPipelineDocumentRequest extends LightningElement {

    @wire(getPicklistLabels, {
        sObjectName: 'Document_Request__c',
        fieldApiNames: ['Document_Types__c'],
    })
    wiredPicklistValues({ error, data }) {
        if (data) {
            if (data.Document_Types__c) {
                this.documentRequestOptions = Object.entries(data.Document_Types__c)
                    .map(([label, value]) => ({
                        label: label,
                        value: value,
                    }));
            }
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }
    get documentRequestOptions() {
        if (this.documentRequestOptions && this.documentRequestOptions.length > 0) {
            return this.documentRequestOptions.map((item) => ({
                label: item.label,
                value: item.value,
            }));
        }
        return [];
    }

    handleDocumentRequestChange(event) {
        const selectedOptions = event.detail.value;
        console.log('Selected Document Request Options:', selectedOptions);
    }
}