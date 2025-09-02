import { LightningElement, api } from 'lwc';
import { CONSTANTS } from 'c/ri_BrizaUtils';


export default class Ri_BrizaCarrierIcon extends LightningElement {
    @api carrierSlug;
    get imageUrl() {
        return `${CONSTANTS.S3_URL}/${this.carrierSlug}.png`;
    }
}