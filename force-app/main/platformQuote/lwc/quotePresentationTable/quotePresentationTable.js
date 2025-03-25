import { LightningElement, api } from 'lwc';
import {reduceErrors}       from "c/baseUtils";
import getQuoteResultsForTransactionId from "@salesforce/apex/RI_QuotingController.getQuoteResultsForTransactionId";

const API_QUOTE_COLUMNS = [
    {label: "Carrier", fieldName: "carrierName", type:"text", initialWidth: 100, wrapText: true},
    {label: "Premium", fieldName: "amountPremiumTotal", type:"currency", fixedWidth:100},
    {label: "Policy Term", fieldName: "policyTerm", fixedWidth:125},
    {label: "Bridge", fieldName: "bridgeURL", type:"url", fixedWidth:125, 
        typeAttributes: {label: "BRIDGE URL", tooltip: "Click to access bridge url."}
    },
    {label: "Status", fieldName: "quoteResultStatus", initialWidth: 150,
        cellAttributes: { 
            iconName: { fieldName: "quoteResultStatusIco" },
            iconLabel: "",
            iconPosition: "left",
            iconAlternativeText: "Status Icon",
        }
    },
    {label: "Information", fieldName:"statusText", type:"text", wrapText:"true"},
];
const NOTICE_TITLE = "Notice";

export default class QuotePresentationTable extends LightningElement {
    
    @api quoteRequestId;
    @api fetchResults;
    set fetchResults(value){
        if(value === true){
            this.loading = true;
            this._getQuoteData();
        }
        this._fetchResults = value;
    }
    get fetchResults(){
        return this._fetchResults;
    }
    _fetchResults;

    @api displayOnly = false;
    quotesReturnedFromApi;
    maxQuotesForSelection;
    apiQuoteColumns;
    loading;

    constructor(){
        super();
        this.quotesReturnedFromApi = [];
        this.quoteRequestId = '';
        this.fetchResults = false;
        this.maxQuotesForSelection = 5;
        this.apiQuoteColumns = API_QUOTE_COLUMNS;
    }
    _getQuoteData(){
        getQuoteResultsForTransactionId({ quoteRequestId:this.quoteRequestId, makeCallout: !this.displayOnly, isFinished: true })
            .then(data => {
                this.loading = false;
                this.quotesReturnedFromApi = data;
                this.maxQuotesForSelection = this.displayOnly ? 0 : this.quotesReturnedFromApi.length;
            })
            .catch(error => {
                this._showError(error);
            });
    }
    
    handleQuoteRowSelection(event){
        let selectRows = Object.assign([], event.detail.selectedRows);
        // setting the selectedQuoteRows when a row is selected in the lightning-datatable
        if (selectRows) {
            this._selectedCarrierCodes = [];
            for (let selectedRow of [...selectRows]) {
                if (selectedRow.quoteResultStatus === "Quoted") {
                    this._selectedCarrierCodes.push(selectedRow.carrierCode);
                } else {
                    this.dispatchEvent(
                        new CustomEvent("failedquoteselected")
                    );
                }
            }
            if (this._selectedCarrierCodes.length > 0) {
                //Always push the list because we need to be able to clear it in the parent
                this.dispatchEvent(
                    new CustomEvent("rowsselected", {detail: this._selectedCarrierCodes})
                );
            }
        }
    }
    
    _showInvalidQuoteNotice(){
        this.dispatchEvent(
            new ShowToastEvent({
                title: NOTICE_TITLE,
                message: "Any failed or pending quotes will not be created for the Opportunity.",
                variant: "warning",
                mode: "dismissable",
                duration: 3000 //3 seconds
            }),
        );
    }
    _showError(error){
        const reducedError = reduceErrors(error);
        this.dispatchEvent(
            new CustomEvent("showerror", {detail: error})
        );
    }
}