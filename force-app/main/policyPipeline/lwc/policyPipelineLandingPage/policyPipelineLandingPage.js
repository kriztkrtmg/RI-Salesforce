import { LightningElement, wire } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';

export default class PolicyPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    
    @wire(getPolicyPipelineData)
    wiredPolicies({ data, error }) {
        if (data) {
            this.policies = data.map((policy) => ({
                ...policy,
                email: policy.VRNA__Account__r?.VRNA__Email__c,
                phone: policy.VRNA__Account__r?.Phone,
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policies = [];
        }
        this.loading = false;
    }
}

