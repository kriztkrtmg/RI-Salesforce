import { LightningElement, api, track, wire } from 'lwc';
import getAvailableCarriers from '@salesforce/apex/FilteredCarrierLibraryController.getAvailableCarriers';
import { getRecord } from 'lightning/uiRecordApi';

const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c',
    'VRNA__Policy__c.VRNA__Policy_Type__c',
    'VRNA__Policy__c.VRNA__Department__c'
]    

export default class Ri_MarketAccessTable extends LightningElement {

    @track CarrierLibraryInfo = false;
    @api policyId;

    policyDepartment;
    riskState;
    policyType;

    carrierData = [];
    COLUMNS = [
        {
            label: 'Carrier',
            fieldName: 'carrierName',
            cellAttributes: {
                style: "background-color: #FFFFFF",
            },
            hideDefaultActions: true
        },
        {
            label: 'NB Appetite',
            fieldName: 'nbAppetite',
            cellAttributes: {
                style: "background-color: #FFFFFF",
            },
            hideDefaultActions: true
        },
        {
            label: 'Renegade Appointed',
            fieldName: 'renegadeAppointed',
            cellAttributes: {
                style: "background-color: #FFFFFF",
            },
            hideDefaultActions: true
        },
        {
            label: 'Carrier Portal Link',
            fieldName: 'carrierPortalLink',
            type: 'url',
            typeAttributes: {
                label: 'Go to Carrier Portal',
                target: '_blank'
            },
            cellAttributes: {
                style: "background-color: #FFFFFF",
            },
            hideDefaultActions: true
        },
        {
            label: 'Commission Structure',
            fieldName: 'commissionStructure',
            type: 'commisionInfoType',
            typeAttributes: {
                richTextContent: { fieldName: 'commissionStatement'}
            },
            cellAttributes: {
                style: "background-color: #FFFFFF",
            },
            hideDefaultActions: true
        }
    ];
    
    @wire(getRecord, {recordId : "$policyId", fields: POLICY_FIELDS})
    wiredPolicyRecord({error, data}){
        if(data){
            console.log("Policy record data : ", data);
            this.policyDepartment = data.fields.VRNA__Department__c.value;
            this.riskState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
            this.policyType = data.fields.VRNA__Policy_Type__c.value;
            this.getCarrierAttributes();
        } else if (error) {
            console.error("Error loading policy record : ", error);
        }
    }

    getCarrierAttributes(){
        getAvailableCarriers({
            riskState: this.riskState,
            policyType: this.policyType,
            department: this.policyDepartment})
        .then(result => {
            console.log("Carrier Attribute records : ", result);
        })
        .catch(error => {
            console.error("Error loading carrier attributes : ", error);
        });
        
    }
}