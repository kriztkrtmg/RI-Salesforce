import { LightningElement, api, track }    from 'lwc';
import { ShowToastEvent }           from "lightning/platformShowToastEvent";
import { reduceErrors }             from "c/baseUtils";
import getPolicyEffectiveDate  from "@salesforce/apex/RI_QuotingController.getPolicyEffectiveDate";
import savePolicyEffectiveDate from "@salesforce/apex/RI_QuotingController.savePolicyEffectiveDate";

const ERROR_TITLE = "An error has occured.";
const HOME_WARNING = "Carriers do not quote for effective dates far in the future. For HOME it is usually 6 month(s).";
const AUTO_WARNING = "Carriers do not quote for effective dates far in the future. For AUTO it is usually 1 month(s).";
const CONFIRMATION_LABEL = "Would you like to use this Effective Date for the opportunity?";
var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;
export default class QuoteEffectiveDateConfirmation extends LightningElement {
    //Opportunity Id handlers
    @api
    set policyId(value){
        console.log("PolicyID = "+value);
        this._policyId = value;
        this._refreshValues();
    }
    get policyId(){
        return this._policyId;
    }
    _policyId;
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
            savePolicyEffectiveDate({policyId: this._policyId, effectiveDate: this.effectiveDate})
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
        getPolicyEffectiveDate({policyId : this._policyId})
            .then(data => {
                console.log("Effective Date from the Policy = "+data);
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