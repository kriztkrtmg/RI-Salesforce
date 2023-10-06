import { LightningElement, api} from 'lwc';

export default class CarrierInfoController extends LightningElement {
    
    @api imgUrl;
    @api carrierName;
    @api carrierImageStyle = 'ri-medium-image';
}
