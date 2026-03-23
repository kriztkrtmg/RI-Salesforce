import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { reduceErrors } from "c/baseUtils";
import createOrUpdateQuoteRequest from "@salesforce/apex/RI_QuotingController.createOrUpdateQuoteRequest";
import savePolicyEffectiveDate from "@salesforce/apex/RI_QuotingController.savePolicyEffectiveDate";
import saveAddressForOpportunity from "@salesforce/apex/RI_QuotingController.saveAddressForOpportunity";

const ERROR_TITLE = "An error has occurred";
const HOME_WARNING = "Carriers do not quote for effective dates far in the future. For HOME it is usually 6 month(s).";
const AUTO_WARNING = "Carriers do not quote for effective dates far in the future. For AUTO it is usually 1 month(s).";
const CONFIRMATION_LABEL = "Effective Date and Address Confirmation";

var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;

export default class QuoteConfirmationContainer extends LightningElement {
    @api recordId;
    @api lineOfBusiness;
    @api set effectiveDate(value){
        if(value){
            this._effectiveDate = value;
        }else{
            this._effectiveDate = TODAY_DATE;
        }
    }
    get effectiveDate(){
        return this._effectiveDate;
    }
    _effectiveDate;

    @track isDateConfirmed = false;
    @track isAddressConfirmed = false;
    @track addressData = null;
    @api quoteRequestId = null;
    @track bufferLoading = false;
    @track lobWarning;
    @track message = CONFIRMATION_LABEL;
    @track todaysDate = TODAY_DATE;
    @track confirmButtonDisabled = false;
    @track errorMessage = null;


    connectedCallback() {
        this._setLobMessage();
    }

    handleDateChange(event) {
        event.stopPropagation();
        let dateInput = event.target;
        let valid = dateInput.checkValidity();
        dateInput.reportValidity();
        if(valid) {
            this.effectiveDate = event.detail.value;
        }
    }

    handleConfirmAddressEvent(event) {
        if(event.detail){
            this.addressData = event.detail;
            this.confirmButtonDisabled = false;
        }
    }

    handleInvalidAddressEvent(event) {
        if(event.detail){
            this.confirmButtonDisabled = true;
        }
    }

    async handleConfirm() {
        // Validate date input
        let dateInput = this.template.querySelector('[data-id="dateInput"]');
        let valid = dateInput.checkValidity();
        dateInput.reportValidity();
        
        if (!valid) return;

        this.bufferLoading = true;
        this.errorMessage = null;
        try {
            // Step 1: Save effective date
            await savePolicyEffectiveDate({
                policyId: this.recordId, 
                effectiveDate: this._effectiveDate
            });

            // Step 2: Create or update quote request
            this.quoteRequestId = await createOrUpdateQuoteRequest({
                quoteRequestId: this.quoteRequestId,
                quoteRequest: {
                    Line_of_Business_Type__c: this.lineOfBusiness, 
                    Policy__c: this.recordId,
                    Effective_Date__c: this._effectiveDate,
                    Last_Stage__c: 'Effective Date and Address Confirmation'
                }
            });
           

            // Step 3: Save address
            if (this.addressData) {
                const payload = {
                    quoteRequestId: this.quoteRequestId,
                    lobType: this.lineOfBusiness,
                    dataPayload: this.addressData
                };
                await saveAddressForOpportunity(payload);
            }

            // Step 4: Dispatch completion event
            this.dispatchEvent(
                new CustomEvent("confirmationcomplete", {
                    detail: {
                        quoteRequestId: this.quoteRequestId,
                        addressData: this.addressData,
                        effectiveDate: this.effectiveDate
                    }
                })
            );
        } catch (error) {
            const reducedError = reduceErrors(error);
            this.errorMessage = Array.isArray(reducedError) ? reducedError[0] : reducedError;
        } finally {
            this.bufferLoading = false;
        }
    }

    _setLobMessage() {
        if(this.lineOfBusiness === "AUTO") {
            this.lobWarning = AUTO_WARNING;
        } else if(this.lineOfBusiness === "HOME") {
            this.lobWarning = HOME_WARNING;
        }
    }

    _showError(error) {
        const reducedError = reduceErrors(error);
        this.dispatchEvent(
            new ShowToastEvent({
                title: ERROR_TITLE,
                message: Array.isArray(reducedError) ? reducedError[0] : reducedError,
                variant: "error",
                mode: "sticky",
                duration: 3000
            })
        );
    }
} 