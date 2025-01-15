import {LightningElement, api, track} from "lwc";
import {ShowToastEvent}               from "lightning/platformShowToastEvent";
//Custom events
import getChoicesForDependentQuestion from "@salesforce/apex/RI_QuotingQuestionHelper.getChoicesForQuestionWithAnswers";
import populateQuestionsWithAsset     from "@salesforce/apex/RI_QuotingQuestionHelper.populateQuestionsWithAsset";
import fetchSavedAssetQuestions       from "@salesforce/apex/RI_QuotingQuestionHelper.fetchSavedAssetQuestions";
import clearActiveAsset               from "@salesforce/apex/RI_QuoteRequestHelper.clearActiveAsset";
import getAssetsByType                from "@salesforce/apex/RI_QuotingPicklistController.getAssetsByType";
import {reduceErrors}                 from "c/baseUtils";
import {configureQuestion}            from "c/quoteQuestionUtils";

const ERROR_TITLE = "An error has occurred.";
const OVERWRITE_TITLE = "Warning: Possible data loss.";
const INVALID_VIN_TITLE = "Invalid VIN entered.";
const INVALID_VIN_MESSAGE = "Invalid VIN entered. Please check input and try again.";
const NOTICE_TITLE = "Notice";
const DRIVER_ASSET_TYPE = {
    ddPlaceholder : "Select Driver",
    addButtonLabel : "Add Driver",
    ddLabel : "Account Drivers",
    iconName : "custom:custom31",
    assetType : "Driver"
}
const VEHICLE_ASSET_TYPE = {
    ddPlaceholder : "Select Vehicle",
    addButtonLabel : "Add Vehicle",
    ddLabel : "Account Vehicles",
    iconName : "custom:custom15",
    assetType : "Vehicle"
}
const ACCIDENT_VIOLATION_ASSET_TYPE = {
    addButtonLabel : "Add Violation",
    assetType : "Accident_Violation"
}
export default class QuoteQuestionForm extends LightningElement {
    
    @track 
    pillItems = [];
    @track 
    showPillContainer = false;
    @track
    useCards = false;
    @api
    questionCategory;
    @api
    quoteRequestId;
    @api
    isFollowup;
    showDropDown = false;
    selectedAssetType = {};
    modalQuestionList = [];
    _formEntries = new Map();
    _question; // is the question that has the form questions set as true.
    _initialQuestionList;
    _assetSelected;
    @track options;
    selectedNickname = "";
    selectedDisplayName = "";
    formButtonLabel = "Create Entry";
    isEditing = false;
    selectedFormQuestions = [];
    prefillFollowUps = true;
    @api
    selectedQuestion;

    /**
     * @param {string} value
     */
    @api
    set selectedAssetId(value) {
        if(value) {
            this._assetSelected = value;
        }
    }

    get selectedAssetId() {
        return this._assetSelected;
    }

    @api
    set question(value) {
        if (this._question !== value) { // checking if question is not already available.
            this._question = Object.assign({}, value); //assigning the question to our local variable.
            
            //Have to do this because there is no indicator when the questions come back what is supposed to be the base line set of questions
            //What??This is always true...
            this._initialQuestionList = Object.assign([], this._question.formQuestions.filter(qq => qq.controllingQuestions !== null || qq.controllingQuestions !== undefined));
            this.modalQuestionList = this._initialQuestionList; // if there are questions this should already have the validation failed message.

            if(this._question.questionId === "SAGE_PLAUTO_00007" || this._question.questionId === "SAGE_PLAUTO_00001"){
                this.showDropDown = true;
                this.useCards = true;
                this.selectedAssetType = this._question.questionId === "SAGE_PLAUTO_00001" ? VEHICLE_ASSET_TYPE : DRIVER_ASSET_TYPE;
                this._getAssetOptions();
            } else if(this._question.questionId === "SAGE_PLAUTO_00018") {
                this.selectedAssetType = ACCIDENT_VIOLATION_ASSET_TYPE;
            }
            this._initEntries(this._question);
        }
    }
    
    get question() {
        return this._question;
    }

    @api
    get response() {
        //Only grab the form entries when we are ready to save.
        this._question.formEntries = [...this._formEntries.values()];
        return this._question;
    }

    @api
    get formEntryMap() {
        let entries = Object.fromEntries(this._formEntries);
        return entries;
    }

    @api
    checkValidity(){
        return this._formEntries.size > 0;
    }

    @api
    reportValidity(){
        if(!this.checkValidity()){
            let entryFormButton = this.template.querySelector('[data-id="showEntryFormButton"]');
            if (entryFormButton !== null) {
                entryFormButton.classList.add("required_button");
            }
        }
    }

    get _modal() {
        return this.template.querySelector("c-modal");
    }

    @api
    launchForm() {
        //reset the question back to its initial state
        this.prefillFollowUps = false;
        this.modalQuestionList = JSON.parse(JSON.stringify(this._initialQuestionList));
        this._modal.show();
    }

    closeForm() {
        // reset to initial value
        this.formButtonLabel = "Create Entry";
        this.isEditing = false;
        this.selectedDisplayName = "";
        this.selectedFormQuestions = [];
        this._assetSelected = undefined;
        clearActiveAsset({quoteRequestId: this.quoteRequestId})
            .then(() => {
                this._modal.hide();
                this.selectedNickname = "";
                this.prefillFollowUps = false;
            })
            .catch(error => {
                this._showError(error);
            });
    }

    initializeSubForm(event) {
        this.launchForm();
    }

    handleCreateEntry(event){
        const questions = [...this.template.querySelectorAll(".quoteQuestion")];
        let validForm = true;
        let nicknamePopulated = true;
        let overwritting = false;
        let answeredFormQuestions = []; //reset the answered questions for each new entry
        
        //Handled seperately from the quote questions since it is a default input not a quoteQuestion LWC
        let nicknameInput = this.template.querySelector(".nicknameInput");
        if(nicknameInput){
            nicknamePopulated = nicknameInput.checkValidity();
            nicknameInput.reportValidity();
            if(this._formEntries.has(nicknameInput.value)){
                if(!this.isEditing){
                    this._showOverwriteAlert(nicknameInput.value);
                }
                overwritting = true;
            }
        }
        validForm = this._validateQuestions(questions);
        if (validForm && nicknamePopulated) {
            for (const question of [...questions]) {
                const response = question.response;
                // if (response.answer !== null || response.formEntries !== null) {
                    //Grab the baseline question
                    answeredFormQuestions.push(response);
                // }
                if(response.followUps !== null && response.followUps !== undefined){
                    // Follow ups stay stacked with their controlling question
                    response.followUps.forEach(currentFollowUp => {
                        // if (currentFollowUp.answer !== null || currentFollowUp.formEntries !== null) {
                            answeredFormQuestions.push(currentFollowUp);
                        // }
                        if(currentFollowUp.followUps !== null && currentFollowUp.followUps !== undefined){
                            //If there are more than 2 levels of follow ups, we will need a recursive function for this
                            currentFollowUp.forEach(followUp => {
                                // if (followUp.answer !== null || followUp.formEntries !== null) {
                                    answeredFormQuestions.push(followUp);
                                // }
                            });
                        }
                    });
                }
            }
        } else {
            this._showInvalidFormError();
            return;
        }
        this._formEntries.set(nicknameInput.value, JSON.parse(JSON.stringify(answeredFormQuestions)));
        if(!overwritting){
            let name = !!this.selectedDisplayName ? this.selectedDisplayName : nicknameInput.value;
            this._makePill(nicknameInput.value, name);
            this._showEntryAddedToast(name);
        }
        this.closeForm();
    }

    getChoicesForNextQuestion(event){
        //assign is used to creat a copy of the question passed by the event
        let controllingQuestion = Object.assign({}, event.detail);
        if(!controllingQuestion.childQuestionId){
            return;
        }
        const questions = [...this.template.querySelectorAll(".quoteQuestion")];
        let allQuestions = this._getDependentQuestionMap(questions); // Need a map so we dont have to do recursion
        let moreDependents = false;
        let trackingQuestion = controllingQuestion;
        var answeredDependents = [];
        //Going up the stack and gathering parent questions and their data
        do {
            if(trackingQuestion.answer){
                answeredDependents.push(trackingQuestion);
                if(trackingQuestion.parentQuestionId){
                    //If it has a parent get their information
                    trackingQuestion = allQuestions.get(trackingQuestion.parentQuestionId);
                    moreDependents = true;
                }else{
                    moreDependents = false;
                }
            }else{
                moreDependents = false;
            }
        }
        while (moreDependents)
        const payload = {
            quoteRequestId: this.quoteRequestId,
            questionToGetChoicesFor: controllingQuestion.childQuestionId,
            answeredQuestions: answeredDependents
        };
        getChoicesForDependentQuestion(payload)
            .then(data => {
                if (data.length == 0 && controllingQuestion.questionId === "SAGE_PLAUTO_00002") {
                    this._showInvalidVINMessage();
                }
                let choices = [];
                //Build choices
                for (let datum of [...data]) {
                    let choice = {};
                    choice.value = datum.code;
                    choice.label = datum.name;
                    choices.push(choice);
                }
                //loop through inputs to set the choices for the child question
                for(let input of [...questions]){
                    let inputQuestion = Object.assign({}, input.question);
                    if(inputQuestion.questionId === controllingQuestion.childQuestionId){
                        input.passedInChoices = choices;
                        break;
                    }
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    handleItemRemove(event){
        const removedPillName = this.useCards ? event.target.getAttribute("data-id") : event.detail.item.id;
        const index = this.pillItems.findIndex((obj) => obj.id === removedPillName);
        if (index > -1) {
            this.pillItems.splice(index, 1);
        }
        if(this.pillItems.length == 0){
            this.showPillContainer = false;
        }
        this._formEntries.delete(removedPillName);
    }

    /**
     * Handle the event fired when the user clicks the edit button on a quote form entry pill.
     * Retrieves the selected form questions from the _formEntries Map and configures them using configureQuestion.
     * Sets the modalQuestionList to the configured questions and shows the modal with the prefillFollowUps flag set to true.
     * @param {Event} event - The event fired when the user clicks the edit button.
     */
    handleEditEntry(event){
        try{
            const entryToEdit = event.target.getAttribute("data-id");
            if(this._formEntries.has(entryToEdit)){
                this.selectedNickname = entryToEdit;
                this._assetSelected = entryToEdit;
                let configuredList = [];
                this.selectedFormQuestions = this._formEntries.get(entryToEdit);
                this._resetHasErrorToFalseForPillItem(entryToEdit);

                console.log("before this.modalQuestionList: " + JSON.stringify(this.modalQuestionList));
                console.log("selectedFormQuestions: " + JSON.stringify(this.selectedFormQuestions));
                for(let q of [...this.selectedFormQuestions]){
                    if(this._initialQuestionList.some(obj => obj.questionId === q.questionId)){
                        configureQuestion(q);
                        configuredList.push(q);
                    }
                }

                this.modalQuestionList = configuredList.sort((a, b) => a.questionDisplayOrder - b.questionDisplayOrder);
                console.log("After this.modalQuestionList: " + JSON.stringify(this.modalQuestionList));
                this.prefillFollowUps = true;
                this.formButtonLabel = "Edit Entry";
                this.isEditing = true;
                this._modal.show();
            }
        
        }catch(error){
            this._showError(error);
        }
    }

    handleAddAssetClicked(event){
        if(this._assetSelected !== null && this._assetSelected !== undefined){
            populateQuestionsWithAsset({quoteRequestId: this.quoteRequestId, assetId: this._assetSelected, questions: [...this._initialQuestionList]})
                .then(data => {
                    if(data){
                        this.selectedNickname = data.nickname;
                        this.selectedDisplayName = data.displayName;
                        for (let populatedQuestion of data.questions) {
                            configureQuestion(populatedQuestion); //Always configure questions before displaying them
                        }
                        this.modalQuestionList = data.questions;
                        this.prefillFollowUps = true;
                    }
                })
                .catch(error => {
                    this._showError(error);
                })
                .finally(() => {
                    this._modal.show();
                });
        }
    }

    handleAssetChanged(event){
        this._assetSelected = event.target.value;
    }

    _validateQuestions(questionInputs){
        let validForm = true;
        if (questionInputs.length) {
            validForm = questionInputs.reduce((allValid, question) => {return allValid && question.validity;}, true);
            if (!validForm) {
                for (const question of [...questionInputs]) {
                    question.report();
                }
                return false;
            }
        }
        return true;
    }

    _getDependentQuestionMap(questions){
        let allQuestions = new Map();
        questions.forEach(q =>{
            let dependentQuestion = Object.assign({}, q.question); //assign used to create a copy of question
            allQuestions.set(dependentQuestion.questionId, dependentQuestion);
        });
        return allQuestions;
    }

    _initEntries(question){
        this.pillItems = []; //init the pill items to combat page caching.
        let entriesQuestion;
        console.log("selectedQuestion: " + JSON.stringify(this.selectedQuestion));
        //selected question is not set from anywhere so I think this will always be true false.
        if(!!this.selectedQuestion && !!this.selectedQuestion.followUps) {
            entriesQuestion = this.selectedQuestion.followUps.find(followupQuestion => followupQuestion.questionId === question.questionId);
            console.log("entriesQuestion: " + JSON.stringify(entriesQuestion));
        }


        // update the form entries with my the form entries that is populated...
        // return the updated formQuestions..

        console.log("question.formEntryMap: " + JSON.stringify(question.formEntryMap));
        if (question.formEntryMap != null) {
            this._formEntries = new Map(
                Object.entries(question.formEntryMap).map(([key, value]) => {
                    // Check if any item in the list has a validation error
                    const hasError = value.some(item => 
                        item.validationFailedMessage && 
                        item.validationFailedMessage.trim() !== ''
                    );
                    // Create pill with error state based on validation
                    this._makePill(key, key, hasError);
                    
                    // Deep clone the entire value list
                    return [key, JSON.parse(JSON.stringify(value))];
                })
            );
            return;
        }

        fetchSavedAssetQuestions({questionRequestWrapper: {
            quoteRequestId: this.quoteRequestId, 
            assetType: this.selectedAssetType.assetType, 
            questionCategory: question.category,
            selectedAssetId: this._assetSelected, 
            questions: [...this._initialQuestionList],
            formEntries: !!entriesQuestion ? entriesQuestion.formEntries : undefined
        }}).then(data => {
            if(data){
                for (let questionWrapper of data) {
                    this._makePill(questionWrapper.nickname, questionWrapper.displayName);
                    this._formEntries.set(questionWrapper.nickname, questionWrapper.questions); // here this form entries should also be prefilled.
                }
            }
        });
    }

    _getAssetOptions(){
        getAssetsByType({quoteRequestId: this.quoteRequestId, assetType: this.selectedAssetType.assetType})
            .then(choices => {
                for (let choice of choices) {
                    choice.value = choice.code;
                    choice.label = choice.name;
                }
                this.options = [...choices];
            })
            .catch(error => {
                this._showError(error);
            });
    }

    _makePill(assetId, nickname, hasError = false){
        let pill = {
            label: nickname,
            name: nickname,
            id : nickname,
            iconName: "utility:success",
            type: "icon",
            hasError: hasError
        };
        if(assetId !== null && assetId !== undefined){
            pill.id = assetId;
        }
        this.pillItems.push(pill);
        this.showPillContainer = true;
    }

    _resetHasErrorToFalseForPillItem(pillId){
        const index = this.pillItems.findIndex((obj) => obj.id === pillId);
        
        let pillItem = this.pillItems[index];
        pillItem.hasError = false;

        let newValue = {...pillItem};
        this.pillItems[index] = newValue;
    }

    _answerPopulated(question){
        return question.answer !== null && question.answer !== undefined;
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

    _showInvalidVINMessage(){
        this.dispatchEvent(
            new ShowToastEvent({
                title: INVALID_VIN_TITLE,
                message: INVALID_VIN_MESSAGE,
                variant: "warning",
                mode: "dismissable",
                duration: 3000 //3 seconds
            })
        );
    }

    _showInvalidFormError(){
        this.dispatchEvent(
            new ShowToastEvent({
                title: "Form Invalid",
                message: "Please review error messages and required fields below.",
                variant: "warning",
                mode: "dismissable",
                duration: 3000 //3 seconds
            })
        );
    }

    _showOverwriteAlert(nickname){
        this.dispatchEvent(
            new ShowToastEvent({
                title: OVERWRITE_TITLE,
                message: `Warning, this nickname is already in use. The data for ${nickname} will be overwriten.`,
                variant: "warning",
                mode: "dismissable",
                duration: 3000 //3 seconds
            })
        );
    }

    _showEntryAddedToast(nickname){
        this.dispatchEvent(
            new ShowToastEvent({
                title: "Success",
                message: `\"${nickname}\" entry added.`,
                variant: "success",
                mode: "dismissable",
                duration: 3000 //3 seconds
            })
        );
    }

    _showSubformNotice(){
        this.dispatchEvent(
            new ShowToastEvent({
                title: NOTICE_TITLE,
                message: "Launching sub-forms may take a few seconds to load.",
                variant: "info",
                mode: "dismissable",
                duration: 3000 //3 seconds
            })
        );
    }
}