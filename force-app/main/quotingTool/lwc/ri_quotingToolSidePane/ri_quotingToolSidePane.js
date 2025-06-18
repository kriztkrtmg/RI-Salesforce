import { LightningElement, track , api, wire} from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getNumberOfCarriersAvailable from '@salesforce/apex/RI_RNQ_Controller.getNumberOfCarriersAvailable';
import getLobFromPolicyType from '@salesforce/apex/RI_RNQ_Controller.getLobFromPolicyType';
import getQuoteRequests from "@salesforce/apex/RI_QuotingController.getQuoteRequests";
import cloneQuoteRequest from "@salesforce/apex/RI_QuotingController.cloneQuoteRequest";
import getQuoteRequest from "@salesforce/apex/RI_QuoteRequestSelector.getRequestById";
import lookupAssets from "@salesforce/apex/RI_Lookup_Service.lookupDetails";

import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { reduceErrors } from 'c/baseUtils';

const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c',
    'VRNA__Policy__c.VRNA__Policy_Type__c',
    'VRNA__Policy__c.VRNA__Department__c',
    'VRNA__Policy__c.VRNA__Effective_Date__c',
]

export default class Ri_quotingToolSidePane extends LightningElement {
    _recordId;
    @api set recordId(value){
        this._recordId = value;
        this._getQuoteRequests();
        this._initCols();
    }
    get recordId(){
        return this._recordId;
    }

    @api hideGetQuoteBanner = false;

    @track numberOfCarriersAvailable;
    @track shouldLaunchQuotingTool = false;
    @api quoteRequestId = null;
    selectedRowId;
    

    quotingState;
    policyType; 
    policyDepartment; 
    lineOfBusiness; 
    effectiveDate;
    
    @track listOfQuoteRequest;
    @track showQuoteHistory = false;
    quoteHistoryCols;

    @track showQuoteResults = false;

    @track showConfirmation = true;
    @track showCarriers = false;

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

    @api
    launchQuotingTool() {
        this.shouldLaunchQuotingTool = true;
        this.showConfirmation = true;
        this.showCarriers = false;
        this.showQuoteWizard = false;
    }

    closeQuotingToolModal() {
        this.shouldLaunchQuotingTool = false;
        this.quoteRequestId = null;
        this.showQuoteWizard = false;
        this.showConfirmation = false;
        this.showCarriers = false;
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

    handleRowAction(event){
        const action = event.detail.action;
        const row = event.detail.row;
        if(action.name === "continue"){
            this.quoteRequestId = row.qrId;

            getQuoteRequest({quoteRequestId: this.quoteRequestId})
            .then(data => {
                if(data){
                    const lastStage = data[0].Last_Stage__c;
                    if(lastStage === 'Effective Date and Address Confirmation'){
                        this.showConfirmation = true;
                        this.shouldLaunchQuotingTool = true;
                        this.showQuoteWizard = false;
                        this.showCarriers = false;
                    }else if(lastStage === 'Carrier Selection'){
                        this.showCarriers = true;
                        this.shouldLaunchQuotingTool = true;
                        this.showQuoteWizard = false;
                    }else{
                        this.shouldLaunchQuotingTool = true;
                        this.showConfirmation = false;
                        this.showCarriers = false;
                        this.showQuoteWizard = true;
                    }
                }
            })
            .catch(error => {   
                this._showError(error);
            });

            // lets check if the stage is in Q and A then call the quote wizard
            // if effective date and address confirmation then call this directly
            // if carrier selection then call the quoting carriers component.
        }else if(action.name === "clone"){
            this._cloneRequest(row.qrId);
        }else if(action.name === "showResults"){
            this.selectedRowId = row.qrId;
            this.showQuoteResults = true;
        }
    }

    _cloneRequest(qrId){
        cloneQuoteRequest({requestId: qrId})
            .then(data => {
                if(data){
                    this.quoteRequestId = data;
                    this.showQuoteResults = false;
                    // show from the effective date and address confirmation page.
                    this.shouldLaunchQuotingTool = true;
                    this.showConfirmation = true;
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    refreshQuoteRequests() {
        this.loading = true;
        this._getQuoteRequests();
    }

    handleConfirmationComplete(event) {
        this.showConfirmation = false;
        this.showCarriers = true;
        this.quoteRequestId = event.detail.quoteRequestId;
        this._createAssetsViaLookup();
    }
    /**
     * This method is used to call the lookupDetails method if the policy type is not Personal Auto.
     * If the policy type is Personal Auto, then we don't need to call the lookupDetails method, as
     * Auto lookup is done by the user themselves.
     */
    _createAssetsViaLookup(){
        // Lookup is done by the user themselves for Personal Auto.
        // Initiate lookup for all other policy types via system.
        const notPersonalAuto = this.policyType != 'Personal Auto';
        if(notPersonalAuto){
            lookupAssets({ policyId: this.recordId })
            .catch(error => {
                console.error('Error while calling lookup API:', error);
            });
        }
    }


    _initCols(){
        this.quoteHistoryCols = [
            { label: "Stage", fieldName: "lastStage", type: "text" },
            {   
                label: "Quoting Results",
                cellAttributes: {
                    class: "slds-align_absolute-center"
                },
                type: "button", 
                typeAttributes: {  
                    iconName: "utility:forward_up",
                    iconPosition: "right",
                    label: "Results",  
                    name: "showResults",  
                    variant: "bare",
                    alternativeText: "Show Results",        
                    disabled: false,
                    class: { fieldName: "resultsClass" }
                }
            },
            { 
                label: "Last Modified", 
                fieldName: "lastModDate", 
                type: "date", 
                typeAttributes:{
                    year: "numeric",
                    month: "2-digit",
                    day: "2-digit",
                    hour: "2-digit",
                    minute: "2-digit"
                }
            },
            { label: "Action(s)", fixedWidth: 80, type: "action", typeAttributes: { rowActions: this._getRowActions }}
        ];
    }

    _getRowActions(row, doneCallback){
        const actions = [];
        //Users should always be able to clone a quote
        actions.push({
            "label": "Clone",
            "iconName": "utility:copy",
            "name": "clone"
        });
        if (row["lastStage"] !== "Quote Submitted" && row["lastStage"] !== "") {
            actions.push({
                "label": "Continue",
                "iconName": "utility:edit_form",
                "name": "continue"
            });
        }
        doneCallback(actions);
    }

    handleModalClose(){
        this.showQuoteResults = false;
    }

    get quoteHistoryClass() {
        return this.listOfQuoteRequest.length > 2 ? "large-container" : "small-container";
    }

    get showQuoteBanner() {
        return !this.hideGetQuoteBanner && Boolean(this.numberOfCarriersAvailable);
    }

}