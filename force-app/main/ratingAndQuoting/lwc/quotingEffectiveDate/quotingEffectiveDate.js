import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import savePolicyEffectiveDate from '@salesforce/apex/RI_RNQ_Controller.savePolicyEffectiveDate';

const AUTO_WARNING = "Carriers do not quote for effective dates far in the future. For AUTO it is usually 1 month(s).";
const HOME_WARNING = "Carriers do not quote for effective dates far in the future. For HOME it is usually 6 month(s).";
var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;

const LABEL_MAP = {
    AUTO_WARNING,
    HOME_WARNING
};

export default class QuotingEffectiveDate extends LightningElement {
    @api policyId;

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
    todaysDate = TODAY_DATE;

    @api
    set effectiveDate(value){
        this._effectiveDate = value || TODAY_DATE;
    };
    get effectiveDate(){
        return this._effectiveDate;
    }
    _effectiveDate;

    // Dynamically setting the warning message based on lobType
    _setLobMessage(){
        this.lobWarning = LABEL_MAP[this._lobType + '_WARNING'];
    }

    // Function to close the effective date confirmation lwc modal
    handleCloseModal(){
        this.dispatchEvent( new CustomEvent('closemodal'));
    }

    // Calls this function after Confirm button is clicked 
    confirmDate(event){
        let dateInput = this.template.querySelector('[data-id="dateInput"]');
        let valid = false;
        valid = this.checkDateValidity(dateInput);
        if(valid){
            this.dispatchEvent(new CustomEvent('setloading'));
            // Update effective date of policy.
            savePolicyEffectiveDate({policyId: this.policyId, effectiveDate: this._effectiveDate})
            .then(() => {
                this.dispatchEvent(new CustomEvent('dateconfirmed'));
            })
            .catch(error => {
                console.error('Error saving policy effective date.', error);
            });
        } else {
            this.showToast('Error', 'Please select a valid effective date.', 'error');
        }
    }

    // Effective date change handler
    handleDateChange(event){
        event.stopPropagation();
        let valid = false;
        valid = this.checkDateValidity(event.target);
        if(valid){
            this._effectiveDate = event.detail.value;
        }
    }

    // Helper method to check if the date is valid
    checkDateValidity(dateInput) {
        let valid = dateInput.checkValidity();
        dateInput.reportValidity();
        return valid;
    }

    // Helper method to show toast messages
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
                mode: "dismissable"
            })
        );
    }

}