import { LightningElement, api, track } from "lwc";
import { loadStyle }                        from 'lightning/platformResourceLoader';
import getQuoteRequests from "@salesforce/apex/RI_QuotingController.getQuoteRequests";
import cloneQuoteRequest from "@salesforce/apex/RI_QuotingController.cloneQuoteRequest";
import fetchRenegadeAppointedCarriers from "@salesforce/apex/RI_QuotingPicklistController.fetchAppointedCarriers";
import {reduceErrors}   from "c/baseUtils";
import {ShowToastEvent} from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import getPolicyDetails from "@salesforce/apex/RI_QuotingController.getPolicyDetails";
import fetchAppointedCarriersForPolicy from "@salesforce/apex/RI_QuotingPicklistController.fetchAppointedCarriersForPolicy";

import styleSheet from "@salesforce/resourceUrl/CSS_Animations";

const ERROR_TITLE = "An error has occurred.";
export default class QuoteToolWrapper extends NavigationMixin(LightningElement) {
    @api recordId; //auto populated by the record page (internal salesforce functionality )

    @track showTable = true;
    
    cols;
    loading = true;
    quoteRequests;
    quoteRequestId;
    originalData;
    selectedRowId;
    @track quoteEligibility;
    lineOfBusiness;
    effectiveDate;
    @track showQuoteResults;
    activeFilter = "ALL";
    @track renegadeAppointedProviderOptions;

    constructor(){
        super();
        this._initCols();
    }

    connectedCallback(){
        this.handlePolicyDetails();
        loadStyle(this, styleSheet);
        this._getQuoteRequests();
    }

    renderedCallback(){
        if(!this.quoteEligibility){
            fetchAppointedCarriersForPolicy({policyId: this.recordId})
                .then(data => {
                    if(data != null && data.length > 0){
                    this.renegadeAppointedProviderOptions = data;
                    }
                })
                .catch(error => {
                    console.log("error while fetching the appointed carrier for the policy:",error);
                    this._showError(error);
                });
        }
    }

    handlePolicyDetails(){
        getPolicyDetails({policyId: this.recordId})
            .then(data => {
                

                this.quoteEligibility = data.isEligibleForQuoting;
                this.lineOfBusiness = data.lobType;
                this.effectiveDate = data.effectiveDate;
                
            })
            .catch(error => {
                this._showError(error);
            });
    }

    /**
     * Top level button functions
     */
    handleResetTool(event){
        this.loading = true;
        this._initCols;
        this._getQuoteRequests();
        this.activeFilter = "ALL";
        this.showTable = true;
    }

    handleNewQuote(event){
        this.quoteRequestId = null;
        this.showTable = false;
        this.handlePolicyDetails();
    }

    /**
     * Table action functions
     */
    handleHeaderAction(event){
        const actionName = event.detail.action.name;
        const columns = this.cols;
        const af = this.activeFilter;

        if (actionName !== af) {
            //This is straight from the salesforce docs, but it doesn't draw the checkmark correctly
            //Leaving for future reference
            // const colDef = event.detail.columnDefinition;
            // var idx = columns.findIndex(element => 
            //     element.label === colDef.label
            // );
            // var actions = columns[idx].actions;
            // actions.forEach((action) => {
            //     action.checked = action.name === actionName;
            // });
            this.activeFilter = actionName;
            this.cols = columns;
            this._filterData();
        }
    }

    handleRowAction(event){
        const action = event.detail.action;
        const row = event.detail.row;
        if(action.name === "continue"){
            this.showTable = false;
            this.quoteRequestId = row.qrId;
        }else if(action.name === "clone"){
            this._cloneRequest(row.qrId);
        }else if(action.name === "showResults"){
            this.selectedRowId = row.qrId;
            this.getRenegadeAppointedCarriers(row.qrId);
            this.showQuoteResults = true;
        }
    }

    getRenegadeAppointedCarriers(quoteRequestId){
        fetchRenegadeAppointedCarriers({quoteRequestId: quoteRequestId})
            .then(data => {
                if(data){
                    this.renegadeAppointedProviderOptions = data;
                }
            })        
            .catch(error => {
                console.log(error);
            });
    }

    handleModalClose(){
        this.showQuoteResults = false;
    }

    /**
     * Private helpers
     */
    _initCols(){
        this.cols = [
            { 
                label: "Line of Business Type", 
                fieldName: "lobType", 
                type: "text"//,
                // actions: [
                //     { label: "All", checked: false, name: "ALL" },
                //     { label: "Auto", checked: false, name: "AUTO" },
                //     { label: "Home", checked: false, name: "HOME" }
                // ] 
            },
            { label: "Stage of Wizard", fieldName: "lastStage", type: "text" },
            { label: "Asset", fieldName: "assetName", type: "text", wrapText: true },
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
            { label: "Action(s)", fixedWidth: 80, type: "action", typeAttributes: { rowActions: this._getRowActions }}
        ];
    }


    _getQuoteRequests(){
        getQuoteRequests({opportunityId: this.recordId})
        .then(requests => {
            this.originalData = requests;
            this.quoteRequests = requests;
            this.loading = false;
            // If there are no quote requests, then we should show the quote wizard directly instead of empty table.
            this.showTable = requests && requests.length > 0;
        })
        .catch(error => {
            this._showError(error);
        });
    }

    _cloneRequest(qrId){
        cloneQuoteRequest({requestId: qrId})
            .then(data => {
                if(data){
                    this.showTable = false;
                    this.quoteRequestId = data;
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    _filterData(){
        const rawData = this.originalData;
        const af = this.activeFilter;
        let filteredRows = rawData;
        if(af !== "ALL"){
            filteredRows = rawData.filter(quoteRequest => 
                quoteRequest.lobType == af
            );
        }
        this.quoteRequests = filteredRows;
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

    _showError(error){
        const reducedError = reduceErrors(error);
        this.dispatchEvent(
            new ShowToastEvent({
                title: ERROR_TITLE,
                message: Array.isArray(reducedError) ? reducedError[0] : reducedError,
                variant: "error",
                mode: "sticky",
                duration: 3000 //3 seconds
            })
        );
    }

    handleManageCredentials() {
        this[NavigationMixin.Navigate]({
            type: 'standard__navItemPage',
            attributes: {
                apiName: 'Carrier_Login_Management'
            },
        });
    }

    // getCarriersForOpportunityAndLOB({ lobType:this.lineOfBusiness, quoteRequestId: this._quoteRequestId })
}