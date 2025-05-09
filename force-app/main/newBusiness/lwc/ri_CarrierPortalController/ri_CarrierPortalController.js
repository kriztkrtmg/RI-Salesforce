import { LightningElement, api } from 'lwc';

export default class Ri_CarrierPortalController extends LightningElement {

    @api portalUrl;

    get formattedUrl() {
        if (!this.portalUrl) return '';
        return this.portalUrl.startsWith('http') ? this.portalUrl : `https://${this.portalUrl}`;
    }
}