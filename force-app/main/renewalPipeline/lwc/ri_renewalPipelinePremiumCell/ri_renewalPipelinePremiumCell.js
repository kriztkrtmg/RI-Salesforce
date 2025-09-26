import { LightningElement, api } from 'lwc';

export default class Ri_RenewalPipelinePremiumCell extends LightningElement {
    @api premiumAmount;
    @api premiumChange;
    @api changeClass;
    @api premiumAmountClass;
}
