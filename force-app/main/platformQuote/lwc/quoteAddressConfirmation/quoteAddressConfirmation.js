import { LightningElement, api, track } from 'lwc';
import getAddressForConfirmation from "@salesforce/apex/RI_QuotingPicklistController.getAddressForConfirmation";
import saveAddressForOpportunity from "@salesforce/apex/RI_QuotingController.saveAddressForOpportunity";
import {reduceErrors}            from "c/baseUtils";
import {ShowToastEvent}          from "lightning/platformShowToastEvent";

const ERROR_TITLE = "An error has occurred";
const CONFIRMATION_LABEL = "Would you like to use this address to quote with?";
const ENTER_NEW_ADDRESS = "Please enter the new address above and click save.";
const OVERWRITE_ADDRESS = "Overwrite the Primary Contact's Address?";
export default class QuoteAddressConfirmation extends LightningElement {
    
    //Opportunity Id handlers
    @api
    set policyId(value){
        if(this._policyId !== value){
            this._policyId = value;
        }
    }
    get policyId(){
        return this._policyId;
    }
    _policyId;

    @api
    set lobType(value){
        if(this._lobType !== value){
            this._lobType = value;
            this._getAddresses();
        }
        this.disablePrimary = this._lobType === "HOME" ? false : true;
    }
    get lobType(){
        this._lobType;
    }
    _lobType;

    @api quoteRequestId;
    //region Home lookups
    @api googleMaps;
    @api zillowLookup;
    @api femaLookup;
    renderAddressLookup = true;
    //endregion Home lookups
    disablePrimary;
    message;
    showSave;
    overwritePrimary;
    updateAddressLabel;
    disableInputs = true;
    disablePropertySelect = false;
    primaryInputValue;
    primaryInputDisabled = false;
    selectedAddress = {};
    options = [];
    stateCode;
    country;
    county;
    street;
    city;
    postalCode;
    propertyId; 

    @track errorMessage = null;

    booleanOptions = [
        {label: "Yes", value: "true"},
        {label: "No", value: "false"}
    ];

    constructor(){
        super();
        this.message = CONFIRMATION_LABEL;
        this.showSave = false;
        this.updateAddressLabel = OVERWRITE_ADDRESS;
    }

    confirmAddress(){
        let valid = this._isInputValid();
        if(!valid){
            return;
        }
        if(!this.overwritePrimary){
            //The question has not been answered because it was not displayed
            this.overwritePrimary = false;
        }
        let payload = {
            quoteRequestId : this.quoteRequestId,
            lobType : this._lobType,
            dataPayload : {
                addressData : this._buildAddressPayload(),
                updatePrimary : this.overwritePrimary
            }
        };
        
        //Clear the error message
        this.errorMessage = null;

        this.dispatchEvent(
            new CustomEvent("confirmaddressevent", { detail: payload.dataPayload })
        );

        this.selectedAddress = JSON.parse(JSON.stringify(this._buildAddressPayload()));
        this._refreshInputValues();
        this.showSave = false;
    }

    createNewAddress(){
        this.stateCode = "";
        this.country = "US";
        this.street = "";
        this.city = "";
        this.postalCode = "";
        this.county = "";
        this.message = ENTER_NEW_ADDRESS;
        this.disableInputs = false;
        this.disablePropertySelect = true;
        this.showSave = true;
        this.propertyId = "";
        this.errorMessage = "";
        //If we are in auto the user MUST overwrite the primary contact address
        if(this.disablePrimary && this._lobType == "AUTO"){
            this.primaryInputValue = "true";
            this.primaryInputDisabled = true;
            this.overwritePrimary = true;
        }
    }

    saveAddress(){
        const overwriteInput = this.template.querySelector(".primary-overwrite");
        let primaryAnswered = overwriteInput.checkValidity();
        if(primaryAnswered){
            this.confirmAddress();
        }else{
            overwriteInput.reportValidity();
        }
    }

    handleBooleanChanged(event){
        event.stopPropagation();
        let selectedValue = event.detail.value;
        this.overwritePrimary = selectedValue;
    }

    handlePropertyChange(event){
        event.stopPropagation();
        let selectedPropertyKey = event.detail.value;
        const index = this.options.findIndex(element => 
            element.street+element.stateCode+element.postalCode === selectedPropertyKey
        );
        this.selectedAddress = this.options[index];
        this._refreshInputValues();
    }

    addressSelected(event){
        //We recieved the address from the child (quoteAddressQuestion)
        event.stopPropagation();
        this.selectedAddress = JSON.parse(JSON.stringify(event.detail));
        this._refreshInputValues();
    }

    _getAddresses(){
        getAddressForConfirmation({lobType: this._lobType, policyId: this._policyId})
            .then(addressesData => {
                if (addressesData && Array.isArray(addressesData) && addressesData.length) {
                    let configuredAddresses = [];
                    for (let address of addressesData) {
                        if(address.street != null){
                            const propertyKey = address.street+address.stateCode+address.postalCode;
                            address.value =  propertyKey;
                            address.label = address.street;
                            address.description = address.city + " " + address.stateCode + " " + address.postalCode;
                            configuredAddresses.push(address);
                        }
                    }
                    this.options = [...configuredAddresses];
                    this.selectedAddress = this.options[0];
                }else{
                    this.options = [];
                    this.selectedAddress = {};
                }
                this._refreshInputValues();
                this._isInputValid(); //Check if the address is valid 
            })
            .catch(error => {
                this._showError(error);
            });
    }

    _refreshInputValues(){
        this.stateCode = this.selectedAddress.stateCode;
        this.country = this.selectedAddress.country;
        this.street = this.selectedAddress.street;
        this.city = this.selectedAddress.city;
        this.postalCode = this.selectedAddress.postalCode;
        this.county = this.selectedAddress.county;
        if(this.selectedAddress.id){
            this.propertyId = this.selectedAddress.id;
        }
        this._buildPropertyLookupQueries();
    }

    _buildAddressPayload(){
        let addressData = {
            street     : this.street,
            city       : this.city,
            stateCode  : this.stateCode,
            country    : this.country,
            postalCode : this.postalCode,
            county     : this.county,
            propertyId : this.propertyId
        };
        return addressData;
    }

    _isInputValid(){
        const addressInput = this.template.querySelector(".addressInput");
        let valid = addressInput.report();
        let missingFields = [];
        
        if(this.street == null || this.street === ""){
            missingFields.push("Street");
            valid = false;
        }
        if(this.city == null || this.city === ""){
            missingFields.push("City");
            valid = false;
        }
        if(this.stateCode == null || this.stateCode === ""){
            missingFields.push("State Code");
            valid = false;
        }
        if(this.postalCode == null || this.postalCode === ""){
            missingFields.push("Zip Code");
            valid = false;
        }
        if(this.county == null || this.county === ""){
            missingFields.push("County");
            valid = false;
        }
        
        if(!valid){
            const fieldList = missingFields.join(", ");
            const isPlural = missingFields.length > 1;
            const verb = isPlural ? "are" : "is";
            const fieldListForSecondPart = missingFields.join(", ");
            
            this.errorMessage = `${fieldList} ${verb} missing. Please create a new address with the ${fieldListForSecondPart} included.`;
            
            this.dispatchEvent(
                new CustomEvent("invalidaddressevent", { detail: this.errorMessage })
            );
            // this._showError({
            //     message: errorMessage
            // });
        }
        return valid;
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

    _buildPropertyLookupQueries() {
        let commonAddressQueryParameter = this.street + "," + this.city + "," + this.stateCode + "," + this.postalCode + "," + this.country;
        let zillowAddress = this.street + "-" + this.city + "-" + this.stateCode + "-" + this.postalCode;
        zillowAddress = this._replaceWhiteSpaceWithDash(zillowAddress);

        this.googleMaps = "https://www.google.com/maps?q=" + commonAddressQueryParameter
        this.zillowLookup = "https://www.zillow.com/homes/" + zillowAddress;
        this.femaLookup = "https://msc.fema.gov/portal/search?AddressQuery=" + commonAddressQueryParameter;
    }

    _replaceWhiteSpaceWithDash(string) {
        return string.replace(/\s+/g, "-");
    }
}