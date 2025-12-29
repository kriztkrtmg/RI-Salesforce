import { LightningElement, api } from 'lwc';

export default class RiAppendix extends LightningElement {
    @api appendixData;
    
    get summary() {
        return this.appendixData?.summary || {};
    }
    
    get customers() {
        return this.appendixData?.customers || {};
    }
    
    get policies() {
        return this.appendixData?.policies || {};
    }
    
    get hasAppendixData() {
        return this.appendixData?.summary && this.appendixData?.customers && this.appendixData?.policies;
    }
}