import { LightningElement, api, wire } from 'lwc';
import savePolicyEffectiveDate from '@salesforce/apex/RI_RNQ_Controller.savePolicyEffectiveDate';

const AUTO_WARNING = "Carriers do not quote for effective dates far in the future. For AUTO it is usually 1 month(s).";
const HOME_WARNING = "Carriers do not quote for effective dates far in the future. For HOME it is usually 6 month(s).";
const CONFIRMATION_LABEL = "Please confirm your policy Effective Date before we proceed.";
var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;

const LABEL_MAP = {
    AUTO_WARNING,
    HOME_WARNING
};

export default class QuotingEffectiveDate extends LightningElement {
    @api policyId;
    @api effectiveDate;

    @api
    set lobType(value){
        this._lobType = value;
        this._setLobMessage();
    }
    get lobType(){
        return this._lobType;
    }
    _lobType;

    lobWarning;
    message = CONFIRMATION_LABEL;
    todaysDate = TODAY_DATE;
    isModelOpen = true;

    _setLobMessage(){
        this.lobWarning = LABEL_MAP[this._lobType + '_WARNING'];
    }

    handleCloseModal(){
        this.dispatchEvent( new CustomEvent('closemodal', {bubbles:true}));
    }

    confirmDate(event){
        this.dispatchEvent(new CustomEvent('setloading'));
        let dateInput = this.template.querySelector('[data-id="dateInput"]');
        let valid = false;
        valid = dateInput.checkValidity();
        dateInput.reportValidity();
        if(valid){
            savePolicyEffectiveDate({policyId: this.policyId, effectiveDate: this.effectiveDate})
            .then(() => {
                this.dispatchEvent(new CustomEvent('dateconfirmed'));
            })
            .catch(error => {
                console.error('Error saving policy effective date.', error);
            });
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

}