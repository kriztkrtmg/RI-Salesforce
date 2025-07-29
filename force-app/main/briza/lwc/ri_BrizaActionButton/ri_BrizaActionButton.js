import { LightningElement, api, track } from 'lwc';

export default class Ri_BrizaActionButton extends LightningElement {
    @api recordId;
    @track isOpen = false;

    @api invoke() {
        this.isOpen = true;
    }
    handleModalOpen() {
        this.isOpen = true;
    }

    handleModalClose() {
        this.isOpen = false;
    }
}