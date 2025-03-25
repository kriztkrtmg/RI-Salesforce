import { LightningElement, api } from 'lwc';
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

export default class QuoteFetchingTable extends LightningElement {
    @api quoteRequestId;
    @api
    set carrierCodes(value){
        if (value) {
            this._carrierCodes = value;
        }        
    }
    get carrierCodes(){
        return this._carrierCodes;
    }
    _carrierCodes;

    quotesReturnedFromApi = [];
    apiQuoteColumns = API_QUOTE_COLUMNS;
   
    connectedCallback() {
        this._getQuoteData();
    }

    _getQuoteData(){
        getQuoteResultsForTransactionId({ quoteRequestId:this.quoteRequestId, makeCallout: true, isFinished: false })
            .then(data => {
                const filteredData = data.filter(quote => this.carrierCodes.includes(quote.carrierCode));
                this.quotesReturnedFromApi = filteredData;
            })
            .catch(error => {
                console.error('Error fetching quote results in fetching state : ', error);
            });
    }
}