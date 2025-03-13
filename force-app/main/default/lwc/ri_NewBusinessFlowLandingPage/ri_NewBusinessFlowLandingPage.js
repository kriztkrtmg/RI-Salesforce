import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
 
export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
    @api policyId;
 
    handleGoToPolicyPage() {
        window.open(`/${this.policyId}`, "_self");
    }
}