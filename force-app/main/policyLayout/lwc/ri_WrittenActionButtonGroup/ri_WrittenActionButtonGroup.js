import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { deleteRecord } from 'lightning/uiRecordApi';

export default class RiWrittenActionButtonGroup extends NavigationMixin(LightningElement) {
    @api recordId;
    
    // Example visibility logic
    get showEdit() { return true; }
    get showDelete() { return true; }
    get showChangeType() { return true; }

    handleEdit() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'VRNA__Policy__c', // or @api objectApiName
                actionName: 'edit'
            }
        });
    }

    handleDelete() {
        deleteRecord(this.recordId)
            .then(() => {
                // Optionally show toast and navigate away
            });
    }

    handleChangeType() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Policy__c',
                actionName: 'changeRecordType'
            },
            state: {
                recordId: this.recordId
            }
        });
    }
}