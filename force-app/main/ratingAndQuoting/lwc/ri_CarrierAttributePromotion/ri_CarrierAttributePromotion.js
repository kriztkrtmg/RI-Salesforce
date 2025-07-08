import { LightningElement, api } from 'lwc';

export default class Ri_CarrierAttributePromotion extends LightningElement {

    @api promotionContent;
    isModalOpen = false;
    
    get isPromotionContent() {
        return this.promotionContent && this.promotionContent.trim().length > 0;
    }

    handleClick() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }
}