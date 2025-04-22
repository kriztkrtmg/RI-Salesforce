import { LightningElement, api, track } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        typeAttributes: {
            tagValue: { fieldName: 'tag' }
        }
    },
    {
        label: 'Account',
        fieldName: 'accountLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'accountName' }, target: '_blank' }
    },
    {
        label: 'Policy Name',
        fieldName: 'policyLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }
    },
    { label: 'Added Date', fieldName: 'CreatedDate', type: 'date' },
    { label: 'Status', fieldName: 'VRNA__Status__c' },
    { label: 'Effective Date', fieldName: 'VRNA__Effective_Date__c', type: 'date' },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency' },
    { label: 'Email', fieldName: 'email' },
    { label: 'Phone', fieldName: 'phone' }
];

export default class PolicyPipelineTable extends LightningElement {
    @track _policies = [];

    @api
    set policies(value) {
        console.log('policies setter', value);

        this._policies = value.map((policy) => ({
            ...policy,
            accountLink: `/lightning/r/Account/${policy.VRNA__Account__r.Id}/view`,
            accountName: policy.VRNA__Account__r.Name,
            policyLink: `/lightning/r/VRNA__Policy__c/${policy.Id}/view`
        }));
    }
    
    get policies() {
        console.log("getter policies", this._policies);
        return this._policies;
    }
    
    columns = COLUMNS;
    
    handleRowAction(event) {
        console.log('Row action triggered', event.detail.row);
    }
}