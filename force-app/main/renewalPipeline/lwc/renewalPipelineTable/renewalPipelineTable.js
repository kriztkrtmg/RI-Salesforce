import { LightningElement, api } from 'lwc';

const COLUMNS = [
    {
        label: 'Tag',
        fieldName: 'tag',
        type: 'customTag',
        initialWidth: 200,
        typeAttributes: {
            tagValue: { fieldName: 'tag' },
            riskCategory: { fieldName: 'Risk_Category__c' },
            coverageRelatedRisk: { fieldName: 'Coverage_Related_Risk__c' },
            riskProfileRelatedRisk: { fieldName: 'Risk_Profile_Related_Risk__c' },
            carrierRelatedRisk: { fieldName: 'Carrier_Related_Risk__c' },
            claimsRelatedRisk: { fieldName: 'Claims_Related_Risk__c' },
            documentsRelatedRisk: { fieldName: 'Documents_Related_Risk__c' },
            engagementRelatedRisk: { fieldName: 'Engagement_Related_Risk__c' },
            paymentRelatedRisk: { fieldName: 'Payment_Related_Risk__c' },
            peopleRelatedRisk: { fieldName: 'People_Related_Risk__c' },
            status: { fieldName: 'VRNA__Status__c' },
            expirationDate: { fieldName: 'VRNA__Expiration_Date__c' }
        }
    },
    {
        label: 'Risk Category',
        fieldName: 'Risk_Category__c',
        type: 'Picklist',
        initialWidth: 80
    },
    {
        label: 'Policy',
        fieldName: 'policyLink',
        type: 'url',
        wrapText: true,
        typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }
    },
    { label: 'Status', fieldName: 'VRNA__Status__c', type: 'text' },
    { 
        label: 'Issuing Carrier', 
        fieldName: 'issuingCarrier',
        type: 'text'
    },
    { label: 'Premium', fieldName: 'VRNA__Initial_Premium_Amount__c', type: 'currency', initialWidth: 75, cellAttributes:{
        alignment:'left'
    } },
    { label: 'Policy Number', fieldName: 'VRNA__Policy_Number__c', type: 'text' },
    { 
        label: 'Renewal Shell', 
        fieldName: 'renewalShellLink', 
        type: 'url',
        typeAttributes: { label: 'View' , target: '_blank', initialWidth: 50 }
    },
    { label: 'Renewal Premium', fieldName: 'supersededByPremium', type: 'currency', cellAttributes:{
        alignment:'left'
    } },
    { label: 'Renewal Shell Status', fieldName: 'supersededByStatus', type: 'Picklist' },
    { label: 'Email', fieldName: 'email', type:'email', initialWidth: 90 },
    { label: 'Phone', fieldName: 'phone', type:'phone', initialWidth: 90 },
    { label: 'Expiration Date', fieldName: 'expirationDate', type: 'date' }
];

export default class PolicyPipelineTable extends LightningElement {
    @api policies
    @api loading
    columns = COLUMNS;

    //This is for bulk actions
    handleRowAction(event) {
		//To be implemented
        
    }
  
}


