import { LightningElement, wire } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';
export default class PolicyPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;

    @wire(getPolicyPipelineData)
    wiredPolicies({ data, error }) {
        if (data) {
            console.log('policies', data[0], '\n \nlength', data.length);
            this.policies = data.map((policy, index) => ({
                ...policy,
                email: policy.VRNA__Account__r?.VRNA__Email__c,
                phone: policy.VRNA__Account__r?.Phone
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policies = [];
        }
        this.loading = false;
    }
}
