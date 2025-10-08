import { LightningElement, api } from 'lwc';

export default class Ri_PipelineCommunicationModal extends LightningElement {
    @api isOpen = false;
    @api rowId;

    handleCloseModal() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}
