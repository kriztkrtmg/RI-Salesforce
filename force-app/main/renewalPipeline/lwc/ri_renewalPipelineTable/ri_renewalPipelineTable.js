import { LightningElement, api } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tagValue',
        type: 'customTag',
        initialWidth: 160,
        typeAttributes: {
            tagValue: { fieldName: 'tagValue' }
        },
        hideDefaultActions:true
    },
    {
        label: 'Stage',
        fieldName: 'VRNA__Status__c',
        type: 'text',
        initialWidth: 100
    },
    {
        label: 'Policy',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        initialWidth: 200,
        typeAttributes: { label: { fieldName: 'name' }, target: '_self' }
    },
    { label: 'Producer', fieldName: 'primaryProducer', type: 'text', initialWidth: 130 },
    { label: 'Expiry Date', fieldName: 'priorExpiredPolicyExpirationDate', type: 'text', initialWidth: 130 },
    { label: 'Expiring Premium', fieldName: 'priorExpiredPolicyPremium', type: 'currency', initialWidth: 170, cellAttributes:{
        alignment:'left'
    } },
    { label: 'Renewal Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', initialWidth: 170, cellAttributes:{
        alignment:'left'
    } },
    { 
        label: 'Premium Increase', 
        fieldName: 'premiumIncrease', 
        type: 'percent', 
        initialWidth: 170, 
        cellAttributes: {
            alignment: 'left'
        },
        typeAttributes: {
            minimumFractionDigits: 0, // Optional: set to 0, 1, 2, etc.
            maximumFractionDigits: 0  // Optional
        } 
    },
    { 
        label: 'Risk Flags',
        fieldName: 'priorRiskFlags',
        type: 'text',
        wrapText: true,
        initialWidth: 250
    },
    { label: 'Risk Category', fieldName: 'riskCategory', type: 'text', initialWidth: 110 },
    {
        label: 'Communication',
        fieldName: 'communication',
        type: 'communicationCell',
        wrapText: true,
        initialWidth: 180,
        typeAttributes: {
            email: { fieldName: 'email' },
            phone: { fieldName: 'phone' }
        }
    }
];

export default class PolicyPipelineTable extends LightningElement {
    @api policies
    @api loading
    columns = COLUMNS;

    //This is for bulk actions
    // handleRowAction(event) {
	// 	To be implemented
        
    // }
  
}
