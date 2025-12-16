import { LightningElement, api } from 'lwc';

export default class Ri_ProducerAccountManagerCell extends LightningElement {
    @api producer;
    @api accountManager;

    get displayProducer() {
        return this.producer || '-';
    }

    get displayAccountManager() {
        return this.accountManager || '-';
    }
}