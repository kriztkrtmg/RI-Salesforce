import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

export default class RiObjectField extends LightningElement {
    @api recordId;
    @api objectType;
    @api fieldApiName = 'Name';

    @wire(getRecord, {
        recordId: '$recordId', 
        fields: '$fields'
    })
    wiredRecord;

    get fields() {
        return [`${this.objectType}.${this.fieldApiName}`];
    }

    get fieldValue() {
        if (!this.recordId || !this.objectType) {
            return '-';
        }

        if (this.wiredRecord?.data) {
            const field = this.wiredRecord.data.fields[this.fieldApiName];
            if (field && field.value !== undefined) {
                return field.value;
            }
        }

        if (this.wiredRecord?.error) {
            console.error('Error fetching record:', this.wiredRecord.error);
            return this.recordId;
        }

        return '';
    }

    get hasData() {
        return this.recordId && this.objectType;
    }
}
