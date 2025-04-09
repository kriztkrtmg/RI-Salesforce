import { api, LightningElement, track, wire } from 'lwc';
import {reduceErrors}            from "c/baseUtils";
import {ShowToastEvent}          from "lightning/platformShowToastEvent";
import getChoicesForDependentQuestion from "@salesforce/apex/RI_QuotingQuestionHelper.getChoicesForQuestionWithAnswers";
import { getRecord } from 'lightning/uiRecordApi';
import getFirstQuestionHeaderApi from '@salesforce/apex/RI_QuotingQuestionHelper.getFirstQuestionHeaderApi';
const ERROR_TITLE = "An error has occurred.";
const INVALID_VIN = "Invalid VIN entered.";
const NOTICE_TITLE = "Notice";
const QUOTE_REQUEST_FIELDS = [
    'Quote_Request__c.Line_of_Business_Type__c',
    'Quote_Request__c.Quick_Quote__c',
    'Quote_Request__c.Source__c',
]
export default class QuoteQuestionsDisplay extends LightningElement {

    @api
    set questionCategory(value){
        this._questionCategory = value;
        this.evaluateQuestionHeader();
    }
    get questionCategory() {
        return this._questionCategory;
    }
    _questionCategory;

    @api
    quoteRequestId;

    @api
    set questionsList(value){
        if(this._questionsList !== value) {
            this._questionsList = Object.assign([], value);
            this._splitQuestionsList();
        }
    }
    get questionsList(){
        return this._questionsList;
    }
    
    _questionsList;
    singleColumnLayout = false;
    firstColumnQuestions;
    secondColumnQuestions;
    prefillFollowUps = true;

    isQuickQuote;
    lineOfBusiness;
    quoteRequestSource;
    
    @track showPreviousButton;

    @wire(getRecord, {recordId : "$quoteRequestId", fields : QUOTE_REQUEST_FIELDS})
    wiredQuoteRequest({error, data}){
        if (data) {
            this.quoteRequestSource = data.fields.Source__c.value;
            this.isQuickQuote = data.fields.Quick_Quote__c.value;
            this.lineOfBusiness = data.fields.Line_of_Business_Type__c.value;
            this.evaluateQuestionHeader();
        } else if (error) {
            console.error('Error loading quote request record.', error);
        }
    }
    
    evaluateQuestionHeader(){
        if (!this._questionCategory || !this.quoteRequestSource || this.isQuickQuote === undefined) {
            // Wait until all values are available
            this.showPreviousButton = true;
            return;
        }
        if (this.quoteRequestSource == "New Business") {
            getFirstQuestionHeaderApi({lob: this.lineOfBusiness, quickQuote: this.isQuickQuote})
            .then(headerApiName => {
                if (headerApiName === this._questionCategory.apiName) {
                    this.showPreviousButton = false;
                } else {
                    this.showPreviousButton = true;
                }
            })
            .catch(error => {
                console.error('Error loading question header info.', error);
            });
        } else {
            this.showPreviousButton = true;
        }
    }

    getChoicesForNextQuestion(event){
        //assign is used to create a copy of the question passed by the event
        let controllingQuestion = Object.assign({}, event.detail);
        if(!controllingQuestion.childQuestionId){
            return;
        }
        const questions = [...this.template.querySelectorAll("c-quote-question")];
        let allQuestions = this._getDependentQuestionMap(questions); // Need a map so we dont have to do recursion
        let moreDependents = false;
        let trackingQuestion = controllingQuestion;
        var answeredDependents = [];
        //Going up the stack and gathering parent questions and their data
        do {
            moreDependents = false;
            if(trackingQuestion.answer){
                answeredDependents.push(trackingQuestion);
                if(trackingQuestion.parentQuestionId){
                    //If it has a parent get their information
                    trackingQuestion = allQuestions.get(trackingQuestion.parentQuestionId);
                    moreDependents = true;
                }
            }
        }
        while (moreDependents)
        
        
        const payload ={
            quoteRequestId: this.quoteRequestId,
            questionToGetChoicesFor: controllingQuestion.childQuestionId,
            answeredQuestions: answeredDependents
        };
        getChoicesForDependentQuestion(payload)
            .then(data => {
                if (data.length == 0 && controllingQuestion.questionId === "SAGE_PLAUTO_00002") {
                    this._showError(null, "Invalid VIN entered. Please check input and try again.");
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
                this._showError(error, null);
            });
    }

    saveForm(event){
        let moveForward = event.target.label === "Continue";

        //extract all shadow DOM
        const questions = [...this.template.querySelectorAll(".quoteQuestion")];
        
        //if we are moving forward validate the questions, if we are moving backward don't and just save them.
        const formValid = moveForward ? this._validateQuestions(questions) : true; 
        if(formValid){
            let responses = []; // this are either question / form entries
            let formEntryMap = {};
            for (const question of [...questions]) {
                const response = question.response;
                if (response.answer !== null || response.formEntries !== null) {

                    if (question.response.hasFormQuestions && question.formEntryMap !== null) {
                        formEntryMap = Object.assign({}, question.formEntryMap);
                        //attaching it in the response itself
                        response.formEntryMap = formEntryMap;
                    }
                
                     //Grab the baseline question
                     responses.push(response);
                }
                if(response.followUps !== null && response.followUps !== undefined){
                    //Follow ups stay stacked with their controlling question
                    response.followUps.forEach(currentFollowUp => {
                        if (currentFollowUp.answer !== null || currentFollowUp.formEntries !== null) {
                            responses.push(currentFollowUp);
                        }
                        if(currentFollowUp.followUps !== null && currentFollowUp.followUps !== undefined){
                            //If there are more than 2 levels of follow ups, we will need a recursive function for this
                            currentFollowUp.followUps.forEach(followUp => {
                                if (followUp.answer !== null || followUp.formEntries !== null) {
                                    responses.push(followUp);
                                }
                            });
                        }
                    });
                }
            }

            let payload = {
                answeredQuestions: [...responses],
                nextCategory: moveForward,
                formEntries: formEntryMap
            };
            this.dispatchEvent(
                new CustomEvent("saveform", {
                    detail: payload
                })
            );
        }else{
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Form Invalid",
                    message: "Please review error messages and required fields below.",
                    variant: "warning",
                    mode: "dismissable",
                    duration: 3000 //3 seconds
                })
            );
            return;
        }
    }

    _splitQuestionsList(){
        const questionsMidPoint = Math.floor(this._questionsList.length / 2);
        if(questionsMidPoint >= 2){ // 5 or more questions split the layout
            this.firstColumnQuestions = this._questionsList.slice(0, questionsMidPoint);
            this.secondColumnQuestions = this._questionsList.slice(questionsMidPoint);
            this.singleColumnLayout = false;
        }else{
            this.firstColumnQuestions = [...this._questionsList];
            this.singleColumnLayout = true;
        }
    }

    _getDependentQuestionMap(questions){
        let allQuestions = new Map();
        questions.forEach(q =>{
            let dependentQuestion = Object.assign({}, q.question); //assign used to create a copy of question
            allQuestions.set(dependentQuestion.questionId, dependentQuestion);
        });
        return allQuestions;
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
    
    _showError(error, message){
        let finalMessage = message;
        let title = INVALID_VIN;
        if(error){
            const reducedError = reduceErrors(error);
            finalMessage = Array.isArray(reducedError) ? reducedError[0] : reducedError;
            title = ERROR_TITLE;
        }
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: finalMessage,
                variant: "error",
                mode: "sticky",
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