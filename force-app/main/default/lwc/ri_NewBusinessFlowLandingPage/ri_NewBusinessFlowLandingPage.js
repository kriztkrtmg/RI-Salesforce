import { api, LightningElement } from 'lwc';

export default class Ri_NewBusinessFlowLandingPage extends LightningElement {
    @api policyId
    
    connectedCallback(){
        console.log('Callback');
    }
}