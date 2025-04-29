import { LightningElement, api } from 'lwc';

export default class QuotingCommissionInfoController extends LightningElement {

    @api richTextContent; // May have Commission_Percentage__c value of a carrier Account
    isModalOpen = false;

    handleClick() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }
}