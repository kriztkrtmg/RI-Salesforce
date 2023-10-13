import { LightningElement,api} from "lwc";
import {ShowToastEvent}        from "lightning/platformShowToastEvent";

import getChoicesForTypeahead from "@salesforce/apex/RI_ QuotingQuestionHelper.getChoicesForTypeahead";
import {reduceErrors}         from "c/baseUtils";
const DELAY = 500; // dealy apex callout timing in miliseconds  
const ERROR_TITLE = "An error has occurred";
export default class QuoteTypeaheadQuestion extends LightningElement {
    @api label;
    @api quoteRequestId;
    @api questionId;
    @api required;
    @api searchKey; // to store input field value

    // private properties 
    lstResult = []; // to store list of returned records
    hasRecords = false; 
    isSearchLoading = false; // to control loading spinner
    delayTimeout;
    selectedRecord = {}; // to store selected lookup record in object format
    valid = false;
    userEnterInput = false;

    connectedCallback(){
        //If the searchKey is pre-loaded (already answered)
        //the user has entered data already
        if(this.searchKey !== null && this.searchKey !== undefined && this.searchKey !== ""){
            this.userEnterInput = true;
            this.valid = true;
            this._getPrefillData();
        }

    }

    @api
    checkValidity(){
        if((this.required || this.userEnterInput) && !this.valid){
            return false;
        }
        return true; 
    }
    @api
    reportValidity(){
        this._isInputValid();
    }

    getSearchResult() {
        const payload = {
            quoteRequestId: this.quoteRequestId,
            questionId: this.questionId,
            valueTyped: this.searchKey,
            useCode: false
        };
        getChoicesForTypeahead(payload)
            .then(data => {
                let choices = [];
                for (let datum of [...data]) {
                    let choice = {};
                    choice.value = datum.code;
                    choice.label = datum.name;
                    choices.push(choice);
                }
                this.hasRecords = choices.length == 0 ? false : true;
                this.lstResult = choices;
            })
            .catch(error => {
                this._showError(error);
            });
        this.isSearchLoading = false;
    };

    handleKeyChange(event) {
        window.clearTimeout(this.delayTimeout);
        this.valid = false; //reset valid flag as the user has started typing again
        const searchKey = event.target.value;
        this.userEnterInput = searchKey.length !== 0;
        if(searchKey.length >= 3){
            this.isSearchLoading = true;
            this.delayTimeout = setTimeout(() => {
                this.searchKey = searchKey;
                this.getSearchResult();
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
        //Crazy long check here since mouse out causes this to fire.
        if(this.searchKey !== undefined && this.searchKey !== null && this.searchKey.length != 0){
            this._isInputValid();
        }
    }

    // method to update selected record from search result 
    handleSelectedRecord(event){
        var objId = event.target.getAttribute("data-recid"); // get selected record Id
        this.isSearchLoading = false;
        this.selectedRecord = this.lstResult.find(data => data.value === objId); 
        this.searchKey = this.selectedRecord.label;
        this.valid = true; //this should be the only way to get a valid answer
        this.lookupUpdateHandler(this.selectedRecord); // update value on parent component as well from helper function 
        this.closeResultsContainer(event);
    }

    // send selected lookup record to parent component using custom event
    lookupUpdateHandler(value){
        this.dispatchEvent(
            new CustomEvent("valueselected", {
                detail: {
                    selectedRecord: value
                }
            })
        );
    }

    _getPrefillData(){
        const payload = {
            quoteRequestId: this.quoteRequestId,
            questionId: this.questionId,
            valueTyped: this.searchKey,
            useCode : true
        };
        getChoicesForTypeahead(payload)
            .then(data => {
                if(data && Array.isArray(data) && data.length == 1){
                    let choice = {};
                    choice.value = data[0].code;
                    choice.label = data[0].name;
                    this.selectedRecord = choice;
                    this.searchKey = choice.label;
                    this.hasRecords = true;
                    this.lstResult = new Array(choice);
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    _isInputValid(){ 
        let questionInput = this.template.querySelector(".questionInput");
        //We have to make sure the field was populated from the drop down list.
        //Salesforce OOTB validity only checks for input population, not the source of that population.
        if((this.required || this.userEnterInput) && !this.valid){
            questionInput.setCustomValidity("Please search and select a valid input from the list.");
        }else{
            questionInput.setCustomValidity("");
        }
        questionInput.reportValidity();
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