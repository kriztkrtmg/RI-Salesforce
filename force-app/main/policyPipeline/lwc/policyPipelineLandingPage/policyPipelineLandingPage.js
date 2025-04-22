import { LightningElement, wire } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';

const dummyTags = ['Fresh', 'Cross-sell', 'Win-back', 'Follow-up', 'Late'];

export default class PolicyPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    
    @wire(getPolicyPipelineData)
    wiredPolicies({ data, error }) {
        if (data) {
            console.log('data', data);
            this.policies = data.map((policy, index) => ({
                ...policy,
                email: policy.VRNA__Account__r?.VRNA__Email__c,
                phone: policy.VRNA__Account__r?.Phone,
                tag: dummyTags[index % dummyTags.length] // Rotate through dummy tags
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policies = [];
        }
        this.loading = false;
    }
}

