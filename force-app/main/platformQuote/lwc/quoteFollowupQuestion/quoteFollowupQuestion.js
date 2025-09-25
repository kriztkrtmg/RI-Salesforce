import { LightningElement, api, track } from 'lwc';
import {configureQuestion}       from "c/quoteQuestionUtils";
import {reduceErrors}            from "c/baseUtils";
import {ShowToastEvent}          from "lightning/platformShowToastEvent";
import getChoicesForDependentQuestion from "@salesforce/apex/RI_QuotingQuestionHelper.getChoicesForQuestionWithAnswers";
import getFollowUpQuestion from "@salesforce/apex/RI_QuotingQuestionHelper.getFollowUpQuestion";

const ERROR_TITLE = "An error has occurred.";
const INVALID_VIN_TITLE = "Invalid VIN entered.";
const INVALID_VIN_MESSAGE = "Invalid VIN entered. Please check input and try again.";

export default class QuoteFollowupQuestion extends LightningElement {
    @api quoteRequestId;
    @api prefillQuestions;
    @track followupQuestions;
    @api selectedAssetId;
    @api selectedFormQuestions;
    selectedQuestion;

    // Dedupe guards for follow-up fetches
    _lastFollowupRequestKey;
    _inFlightFollowupRequestKeys = new Set();

    connectedCallback() {
        console.log('DEBUG connectedCallback - Component connected');
        this._setSelectedQuestion();
    }

    @api 
    set controllingQuestion(value){
        console.log('DEBUG controllingQuestion setter - New value:', value?.questionId, 'followUps count:', value?.followUps?.length || 0);
        if(this._controllingQuestion !== value){
            this._controllingQuestion = Object.assign({}, value);
            console.log('DEBUG controllingQuestion setter - After assign, followUps count:', this._controllingQuestion.followUps?.length || 0);
            if(this._controllingQuestion.followUps && this._controllingQuestion.followUps.length){
                this.prefillQuestions = true;
                console.log('DEBUG controllingQuestion setter - Set prefillQuestions to true');
            } else {
                this.prefillQuestions = false;
                console.log('DEBUG controllingQuestion setter - Set prefillQuestions to false');
            }
        }
    }
    get controllingQuestion(){
        return this._controllingQuestion;
    }
    _controllingQuestion;

    @api
    get response() {
        //return the answered questions in a list
        const questions = [...this.template.querySelectorAll("c-quote-question")];
        console.log('DEBUG response() - Found questions:', questions.length, questions.map(q => q.question?.questionId));
        let answeredQuestions = [];
        for (const question of [...questions]) {
            const response = question.response;
            console.log('DEBUG response() - Processing question:', response.questionId, 'answer:', response.answer);
            if( response.questionId === this._controllingQuestion.questionId ){
                this._controllingQuestion.answer = response.answer;
                console.log('DEBUG response() - Set controlling question answer:', response.answer);
            }else if (response.answer !== null || response.formEntries !== null) {
                answeredQuestions.push(response);
                console.log('DEBUG response() - Added to answeredQuestions:', response.questionId);
            }
        }
        console.log('DEBUG response() - Before setting followUps, current followUps count:', this._controllingQuestion.followUps?.length || 0);
        console.log('DEBUG response() - New answeredQuestions count:', answeredQuestions.length);
        this._controllingQuestion.followUps = answeredQuestions;
        console.log('DEBUG response() - Final controlling question followUps count:', this._controllingQuestion.followUps?.length || 0);
        return this._controllingQuestion; //Keep all questions packaged until `continue` button is pressed then flatten
    }

    @api
    get validity(){
        //return true or false if questions are all valid
        return this._validateQuestions();
    }

    @api
    report(){
        //show errors on screen
        return this._validateQuestions();
    }

    _setSelectedQuestion() {
        if(this.selectedFormQuestions) {
            this.selectedQuestion = this.selectedFormQuestions.find(ques => ques.questionId === this._controllingQuestion.questionId);
        }
    }

    getFollowupQuestions(event) {
        let triggeringQuestion = event.detail.question;
        let associatedAnswerHasValidationMessage = event.detail.hasValidationMessage;
        const isInitial = event.detail.isInitial === true;
        console.log('DEBUG getFollowupQuestions - Triggering question:', triggeringQuestion.questionId, 'hasValidationMessage:', associatedAnswerHasValidationMessage, 'isInitial:', isInitial);

        const isBoolean = triggeringQuestion.inputType === 'boolean';
        const isTruthyBoolean = isBoolean && triggeringQuestion.answer === true;
        const isAnswered = triggeringQuestion.answer !== null && triggeringQuestion.answer !== undefined;

        // Skip on initial render when prefill is false and there's no meaningful trigger (including boolean false)
        if(isInitial && !this.prefillQuestions && (!isAnswered || (isBoolean && !isTruthyBoolean))){
            console.log('DEBUG getFollowupQuestions - Skipping initial fetch for unanswered/non-triggering boolean');
            this.followupQuestions = [];
            return;
        }

        // For boolean parents, only show follow-ups when answer is true
        if(isBoolean && !isTruthyBoolean){
            console.log('DEBUG getFollowupQuestions - Boolean answer is not true; clearing followups and skipping fetch');
            this.followupQuestions = [];
            // Update last key so stale in-flight responses don't overwrite cleared state
            this._lastFollowupRequestKey = `${triggeringQuestion.questionId}|${JSON.stringify(triggeringQuestion.answer)}`;
            return;
        }

        const requestKey = `${triggeringQuestion.questionId}|${JSON.stringify(triggeringQuestion.answer)}`;

        // If we already loaded followups for this answer, avoid re-fetching
        if(this._lastFollowupRequestKey === requestKey && (this.followupQuestions?.length || 0) > 0){
            console.log('DEBUG getFollowupQuestions - Skipping fetch, same requestKey and have followups:', requestKey);
            return;
        }

        // If request already in-flight, skip
        if(this._inFlightFollowupRequestKeys.has(requestKey)){
            console.log('DEBUG getFollowupQuestions - Skipping fetch, request in-flight for key:', requestKey);
            return;
        }

        if(associatedAnswerHasValidationMessage){
            console.log('DEBUG getFollowupQuestions - Using existing followUps, count:', triggeringQuestion.followUps?.length || 0);
            this.followupQuestions = [... triggeringQuestion.followUps];
            this._lastFollowupRequestKey = requestKey;
            return;
        }

        const payload = {
            quoteRequestId:this.quoteRequestId,
            category:triggeringQuestion.category,
            answeredQuestions:[triggeringQuestion],
            selectedAssetId: this.selectedAssetId,
            selectedFormQuestions: this.selectedFormQuestions,
            prefill: this.prefillQuestions
        };
        console.log('DEBUG getFollowupQuestions - Calling API with prefill:', this.prefillQuestions, 'key:', requestKey);

        this._inFlightFollowupRequestKeys.add(requestKey);

        getFollowUpQuestion(payload)
            .then(async newFollowUpQuestions => {
                console.log('DEBUG getFollowupQuestions - API returned questions count:', newFollowUpQuestions?.length || 0, 'for key:', requestKey);

                // Ignore stale responses if answer changed since request started
                if(this._lastFollowupRequestKey && this._lastFollowupRequestKey !== requestKey){
                    console.log('DEBUG getFollowupQuestions - Ignoring stale response for key:', requestKey, 'lastKey:', this._lastFollowupRequestKey);
                    return;
                }

                //No matter what remove old questions
                this.followupQuestions = []; // Reset the follow up questions
                if (newFollowUpQuestions && Array.isArray(newFollowUpQuestions) && newFollowUpQuestions.length) {
                    let configuredFollowups = [];
                    for (let newQuestion of [...newFollowUpQuestions]) {
                        configureQuestion(newQuestion);
                        configuredFollowups.push(newQuestion);
                    }
                    
                    // Pre-load dependent choices for follow-up questions
                    await this._preloadFollowupChoices(configuredFollowups);
                    
                    //Add latest followups
                    this.followupQuestions = configuredFollowups.sort((a, b) => a.questionDisplayOrder - b.questionDisplayOrder);
                    this._lastFollowupRequestKey = requestKey;
                    console.log('DEBUG getFollowupQuestions - Set followupQuestions count:', this.followupQuestions.length, 'for key:', requestKey);
                }
            })
            .catch(error => {
                this._showError(error);
            })
            .finally(() => {
                this._inFlightFollowupRequestKeys.delete(requestKey);
            });
    }

    getChoicesForNextQuestion(event){
        //assign is used to creat a copy of the question passed by the event
        let triggeringQuestion = Object.assign({}, event.detail);
        if(!triggeringQuestion.childQuestionId){
            return;
        }
        const questions = [...this.template.querySelectorAll("c-quote-question")];
        let allQuestions = this._getDependentQuestionMap(questions); // Need a map so we dont have to do recursion
        let moreDependents = false;
        let trackingQuestion = triggeringQuestion;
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
            questionToGetChoicesFor: triggeringQuestion.childQuestionId,
            answeredQuestions: answeredDependents
        };
        
        getChoicesForDependentQuestion(payload)
            .then(data => {
                if (data.length == 0 && triggeringQuestion.questionId === "SAGE_PLAUTO_00002") {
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
                    if(inputQuestion.questionId === triggeringQuestion.childQuestionId){
                        input.passedInChoices = choices;
                        break;
                    }
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    // Pre-load dependent choices for follow-up questions
    async _preloadFollowupChoices(configuredFollowups) {
        const dependentChoicePromises = [];
        
        // Find all follow-up questions that have dependencies and need choice loading
        for (let question of configuredFollowups) {
            if (question.hasDependentQuestion && question.answer) {
                // Create a map of all questions for dependency resolution
                const allQuestions = new Map();
                configuredFollowups.forEach(q => allQuestions.set(q.questionId, q));
                
                // Build the dependency chain
                let answeredDependents = [];
                let trackingQuestion = question;
                let moreDependents = false;
                
                do {
                    if (trackingQuestion.answer) {
                        answeredDependents.push(trackingQuestion);
                        if (trackingQuestion.parentQuestionId) {
                            trackingQuestion = allQuestions.get(trackingQuestion.parentQuestionId);
                            moreDependents = true;
                        } else {
                            moreDependents = false;
                        }
                    } else {
                        moreDependents = false;
                    }
                } while (moreDependents);
                
                // Create promise to load choices for this dependent question
                const choicePromise = this._loadChoicesForFollowupQuestion(question, answeredDependents, configuredFollowups);
                dependentChoicePromises.push(choicePromise);
            }
        }
        
        // Wait for all choice loading to complete
        if (dependentChoicePromises.length > 0) {
            await Promise.all(dependentChoicePromises);
        }
    }
    
    // Load choices for a specific dependent follow-up question
    async _loadChoicesForFollowupQuestion(controllingQuestion, answeredDependents, configuredFollowups) {
        try {
            const payload = {
                quoteRequestId: this.quoteRequestId,
                questionToGetChoicesFor: controllingQuestion.childQuestionId,
                answeredQuestions: answeredDependents,
            };
            
            const data = await getChoicesForDependentQuestion(payload);
            
            if (data && data.length > 0) {
                // Find the dependent question in the configuredFollowups array and set its choices
                const dependentQuestion = configuredFollowups.find(
                    q => q.questionId === controllingQuestion.childQuestionId
                );
                
                if (dependentQuestion) {
                    const choices = data.map(datum => ({
                        value: datum.code,
                        label: datum.name
                    }));
                    dependentQuestion.choices = choices;
                    
                    // Check if current answer matches one of the new choices
                    if(dependentQuestion.answer && choices && choices.length > 0){
                        const currentAnswer = dependentQuestion.answer;
                        const matchingChoice = choices.find(choice => 
                            choice.value === currentAnswer || choice.label === currentAnswer
                        );
                        
                        if(matchingChoice){
                            // Answer is still valid with new choices, keep it selected
                        } else {
                            // Current answer is not valid with new choices, clear it
                            dependentQuestion.answer = null;
                            dependentQuestion.value = null;
                        }
                    }
                }
            }
        } catch (error) {
            console.error('Error loading choices for dependent follow-up question:', error);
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

    _validateQuestions(){
        const questions = [...this.template.querySelectorAll("c-quote-question")];
        let validForm = true;
        if (questions.length) {
            validForm = questions.reduce((allValid, question) => {return allValid && question.validity;}, true);
            if (!validForm) {
                for (const question of [...questions]) {
                    question.report();
                }
                return false;
            }
        }
        return true;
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