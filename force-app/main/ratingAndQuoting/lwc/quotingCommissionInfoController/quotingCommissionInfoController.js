import { LightningElement, api } from 'lwc';

export default class QuotingCommissionInfoController extends LightningElement {

    @api richTextContent;
    isModalOpen = false;

    handleClick() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }
}