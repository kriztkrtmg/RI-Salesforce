import { LightningElement, api } from 'lwc';

export default class QuotingCommissionInfoController extends LightningElement {

    @api richTextContent ; // Commission_Percentage__c value of a carrier Account
    @api textContent ;    // Commission_Percent__c from Carrier_Attribute__c
    isModalOpen = false;

    get displayText() {
        if (!this.textContent && !this.richTextContent) {
            return 'Upcoming';
        }
        if (this.textContent && this.richTextContent) {
            return `${this.textContent} - `;
        }
        return this.textContent;
    }

    get showPreviewButton() {
        return this.richTextContent !== undefined && this.richTextContent !== null && this.richTextContent !== '';
    }

    handleClick() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }
}