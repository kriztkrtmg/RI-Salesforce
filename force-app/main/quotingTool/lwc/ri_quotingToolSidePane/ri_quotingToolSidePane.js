import { LightningElement, track , api, wire} from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getNumberOfCarriersAvailable from '@salesforce/apex/RI_RNQ_Controller.getNumberOfCarriersAvailable';
import getLobFromPolicyType from '@salesforce/apex/RI_RNQ_Controller.getLobFromPolicyType';
import getQuoteRequests from "@salesforce/apex/RI_QuotingController.getQuoteRequests";

import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { reduceErrors } from 'c/baseUtils';

const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c',
    'VRNA__Policy__c.VRNA__Policy_Type__c',
    'VRNA__Policy__c.VRNA__Department__c',
    'VRNA__Policy__c.VRNA__Effective_Date__c',
]
// const COLS = [
//     { 
//         label: "Line of Business Type", 
//         fieldName: "lobType", 
//         type: "text"//,
//         // actions: [
//         //     { label: "All", checked: false, name: "ALL" },
//         //     { label: "Auto", checked: false, name: "AUTO" },
//         //     { label: "Home", checked: false, name: "HOME" }
//         // ] 
//     },
//     { label: "Stage of Wizard", fieldName: "lastStage", type: "text" },
//     { label: "Asset", fieldName: "assetName", type: "text", wrapText: true },
//     { 
//         label: "Last Modified", 
//         fieldName: "lastModDate", 
//         type: "date", 
//         typeAttributes:{
//             year: "numeric",
//             month: "2-digit",
//             day: "2-digit",
//             hour: "2-digit",
//             minute: "2-digit"
//         }
//     },
//     {   
//         label: "Quoting Results",
//         cellAttributes: {
//             class: "slds-align_absolute-center"
//         },
//         type: "button", 
//         typeAttributes: {  
//             iconName: "utility:forward_up",
//             iconPosition: "right",
//             label: "Results",  
//             name: "showResults",  
//             variant: "bare",
//             alternativeText: "Show Results",        
//             disabled: false,
//             class: { fieldName: "resultsClass" }
//         }
//     },
//     { label: "Action(s)", fixedWidth: 80, type: "action", typeAttributes: { rowActions: this._getRowActions }}
// ];

export default class Ri_quotingToolSidePane extends LightningElement {

    @api recordId;
    @track numberOfCarriersAvailable;
    @track shouldLaunchQuotingTool = false;
    @api quoteRequestId = null;
    

    quotingState;
    policyType; 
    policyDepartment; 
    lineOfBusiness; 
    effectiveDate;
    
    @track listOfQuoteRequest;
    @track showQuoteHistory = false;
    quoteHistoryCols;

    @track showConfirmation = true;
    @track showCarriers = false;

    // connectedCallback(){
    //     this._getQuoteRequests();
    //     this.quoteHistoryCols = COLS;
    // }

    // First get the POLICY_FIELDS information from policyId
    @wire(getRecord, {recordId : "$recordId", fields : POLICY_FIELDS})
    wiredPolicyRecord({error, data}){
        if (data) {
            this.quotingState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
            this.policyType = data.fields.VRNA__Policy_Type__c.value;
            this.policyDepartment = data.fields.VRNA__Department__c.value;
            this.effectiveDate = data.fields.VRNA__Effective_Date__c.value;
            this.getLineOfBusiness();

            this.fetchNumberOfCarriersAvailable();
        } else if (error) {
            console.error('Error loading policy record.', error);
        }
    }

    fetchNumberOfCarriersAvailable(){
        getNumberOfCarriersAvailable({
            policyType: this.policyType,
            quotingState: this.quotingState,
            policyDepartment: this.policyDepartment
        }).then(result => {
            if(result > 0 && result !== null){
                this.numberOfCarriersAvailable = result;
            }
        }).catch(error => {
            console.error('Error fetching number of carriers available.', error);
        });
    }

    launchQuotingTool() {
        this.shouldLaunchQuotingTool = true;
        this.showConfirmation = true;
        this.showCarriers = false;
    }

    closeQuotingToolModal() {
        this.shouldLaunchQuotingTool = false;
        this.quoteRequestId = null;
    }

    handleResetTool() {
        this.quoteRequestId = null;
    }

    _showError(error) {
        const reducedError = reduceErrors(error);
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: Array.isArray(reducedError) ? reducedError[0] : reducedError,
                variant: 'error',
                mode: 'sticky',
                duration: 3000
            })
        );
    }

    getLineOfBusiness(){
        getLobFromPolicyType({policyType: this.policyType})
        .then(result => {
            this.lineOfBusiness = result;
            console.log('Line of Business', this.lineOfBusiness);
            if (!this.lineOfBusiness) {
                return;
            }
        })
        .catch(error => {
            console.error('Error getting LOB from Policy Type.', error);
        });
    }

    _getQuoteRequests(){
        getQuoteRequests({opportunityId: this.recordId})
        .then(requests => {
            this.listOfQuoteRequest = requests;
            this.loading = false;
            this.showQuoteHistory = requests && requests.length > 0;
        })
        .catch(error => {
            this._showError(error);
        });
    }
    handleConfirmationComplete(event) {
        this.showConfirmation = false;
        this.showCarriers = true;
        this.quoteRequestId = event.detail.quoteRequestId;
    }

}