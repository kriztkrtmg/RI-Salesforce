import { LightningElement, api } from "lwc";
import { ShowToastEvent }        from "lightning/platformShowToastEvent";
import { reduceErrors }          from "c/baseUtils";
import getStateCodes             from "@salesforce/apex/RI_QuotingPicklistController.getStateCodes";
import getAddressesForTerm       from "@salesforce/apex/RI_QuotingPicklistController.getAddressesForTerm";
import getPlaceDetails           from "@salesforce/apex/RI_QuotingQuestionHelper.getPlaceDetails";

const DELAY = 500; // dealy apex callout timing in miliseconds 
const STREET_INPUT_NAME = "street";
const CITY_INPUT_NAME = "city";
const STATE_INPUT_NAME = "stateCode";
const ZIP_INPUT_NAME = "postalCode";
const COUNTY_INPUT_NAME = "county";
const COUNTRY_INPUT_NAME = "country";
const ERROR_TITLE = "An error has occured.";

export default class QuoteAddressQuestion extends LightningElement {
    @api required;
    @api disableInputs
    stateOptions;
    //input names
    streetInputName;
    cityInputName;
    stateInputName;
    zipInputName;
    countyInputName;
    countryInputName;
    //values
    @api street;
    @api city;
    @api stateCode;
    @api postalCode;
    @api country;
    @api county;
    @api prePopulatedPayload;
    //Home lookups
    @api googleMaps;
    @api zillowLookup;
    @api femaLookup;

    //Google Look up vars
    lstResult = []; // to store list of returned records
    hasRecords = true; 
    searchKey = ""; // to store input field value
    isSearchLoading = false; // to control loading spinner
    delayTimeout;
    selectedRecord = {}; // to store selected lookup record in object format
    valid = false;

    constructor(){ 
        super();
        this.streetInputName = STREET_INPUT_NAME;
        this.cityInputName = CITY_INPUT_NAME;
        this.stateInputName = STATE_INPUT_NAME;
        this.zipInputName = ZIP_INPUT_NAME;
        this.countyInputName = COUNTY_INPUT_NAME;
        this.countryInputName = COUNTRY_INPUT_NAME;
        this.disableInputs = true;
        this.required = true;
        console.log("From Quote Address Question google Maps "+this.googleMaps); 
    }

    connectedCallback(){
        getStateCodes()
            .then(data => {
                this.stateOptions = data;
            });
        if(this.prePopulatedPayload){
            this.street = this.prePopulatedPayload.street;
            this.city = this.prePopulatedPayload.city;
            this.stateCode = this.prePopulatedPayload.stateCode;
            this.postalCode = this.prePopulatedPayload.postalCode;
            this.country = this.prePopulatedPayload.country;
            this.county = this.prePopulatedPayload.county;
            this.valid = true;
        }
    }

    @api
    checkValidity(){
        if(this.required && !this.valid){
            return false;
        }
        return true;
    }

    @api
    report(){
        const inputFieldsPopulated = [...this.template.querySelectorAll("lightning-input")]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        const stateInput = this.template.querySelector("lightning-combobox");
        const addressValid = inputFieldsPopulated && stateInput.checkValidity();
        stateInput.reportValidity();
        return addressValid;
    }

    onBlurHandler(event){
        event.stopPropagation();
        let input = event.target;
        this[input.name] = input.value;
        let addressValid = this.report();
        if (addressValid) {
            this.valid = true;
            this._commitAddress()
        }
    }
    
    handleKeyChange(event) {
        window.clearTimeout(this.delayTimeout);
        this.valid = false;
        const searchKey = event.target.value;
        if(searchKey.length >= 4){
            this.isSearchLoading = true;
            this.delayTimeout = setTimeout(() => {
                this.searchKey = searchKey;
                this._getSearchResult();
            }, DELAY);
        }
    }

    openResultsContainer(event){
        const lookupInputContainer = this.template.querySelector(".lookupInputContainer");
        const clsList = lookupInputContainer.classList;
        clsList.add("slds-is-open");
        this.isSearchLoading = false;
    }

    closeResultsContainer(event){
        const lookupInputContainer = this.template.querySelector(".lookupInputContainer");
        const clsList = lookupInputContainer.classList;
        clsList.remove("slds-is-open");
        this.isSearchLoading = false;
        this.report();
    }

    // method to update selected record from search result 
    handleSelectedRecord(event){
        let objId = event.target.getAttribute("data-recid"); // get selected record Id
        this.selectedRecord = this.lstResult.find(data => data.value === objId);
        this.searchKey = this.selectedRecord.label;
        getPlaceDetails({placeId : objId})
            .then(details => {
                this.street = details.street;
                this.city = details.city;
                this.stateCode = details.stateCode;
                this.postalCode = details.postalCode;
                this.county = details.county;
                this.country = details.country;
                this.valid = true;
                this._commitAddress();
            })
            .catch(error => {
                this._showError(error);
            })
            .finally(onFinal => {
                this.closeResultsContainer(event);
            });
        this.isSearchLoading = false;
    }

    _getSearchResult() {
        const payload = {
            searchTerm : this.searchKey
        };
        this.isSearchLoading = true;
        getAddressesForTerm(payload)
            .then(choices => {
                this.lstResult = []; // reset choices
                this.lstResult = choices;
                this.hasRecords = this.lstResult.length == 0 ? false : true;
                this.isSearchLoading = false;
            })
            .catch(error => {
                this._showError(error);
            });
    };

    _commitAddress(){
        this.valid = true;
        let addressData = {
            street     : this.street,
            city       : this.city,
            stateCode  : this.stateCode,
            country    : this.country,
            postalCode : this.postalCode,
            county     : this.county
        };
        this.dispatchEvent(
            new CustomEvent("addresschanged", { detail: addressData } )
        );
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