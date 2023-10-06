import { LightningElement, api, track }    from 'lwc';
import { ShowToastEvent }           from "lightning/platformShowToastEvent";
import { reduceErrors }             from "c/baseUtils";
import getOpportunityEffectiveDate  from "@salesforce/apex/QuotingController.getOpportunityEffectiveDate";
import saveOpportunityEffectiveDate from "@salesforce/apex/QuotingController.saveOpportunityEffectiveDate";

const ERROR_TITLE = "An error has occured.";
const HOME_WARNING = "Carriers do not quote for effective dates far in the future. For HOME it is usually 6 month(s).";
const AUTO_WARNING = "Carriers do not quote for effective dates far in the future. For AUTO it is usually 1 month(s).";
const CONFIRMATION_LABEL = "Would you like to use this Effective Date for the opportunity?";
var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;
export default class QuoteEffectiveDateConfirmation extends LightningElement {
    //Opportunity Id handlers
    @api
    set opportunityId(value){
        this._optyId = value;
        this._refreshValues();
    }
    get opportunityId(){
        return this._optyId;
    }
    _optyId;
    //Line of Business handlers
    @api
    set lobType(value){
        this._lobType = value;
        this._setLobMessage();
    }
    get lobType(){
        return this._lobType;
    }
    _lobType;
    //Dates
    todaysDate;
    effectiveDate;
    //Messages to the user
    @track lobWarning;
    originalEffectiveDate;
    message;

    constructor(){
        super();
        this.message = CONFIRMATION_LABEL;
        this.todaysDate = TODAY_DATE;
    }

    confirmDate(event){
        let dateInput = this.template.querySelector('[data-id="dateInput"]');
        let valid = false;
        valid = dateInput.checkValidity();
        dateInput.reportValidity();
        if(valid){
            saveOpportunityEffectiveDate({optyId: this._optyId, effectiveDate: this.effectiveDate})
                .then(() => {
                    //Do nothing
                })
                .catch(error =>{
                    this._showError(error);
                });
            this.dispatchEvent(
                new CustomEvent("dateconfirmed")
            );
        }
    }

    handleDateChange(event){
        event.stopPropagation();
        let dateInput = event.target;
        let valid = dateInput.checkValidity();
        dateInput.reportValidity();
        if(valid){
            this.effectiveDate = event.detail.value;
        }
    }

    _setLobMessage(){
        if(this._lobType === "AUTO"){
            this.lobWarning = AUTO_WARNING;
        }else if(this._lobType === "HOME"){
            this.lobWarning = HOME_WARNING;
        }
    }

    _refreshValues(){
        getOpportunityEffectiveDate({optyId : this._optyId})
            .then(data => {
                this.effectiveDate = data;
                this.originalEffectiveDate = data;
            })
            .catch(error => {
                this._showError(error);
            });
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
}