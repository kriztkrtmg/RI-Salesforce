import {LightningElement, api, track} from "lwc";

const LIGHTNING_INPUT_NODE_NAME = "LIGHTNING-INPUT";
const LIGHTNING_COMBOBOX_NODE_NAME = "LIGHTNING-COMBOBOX";
const LIGHTNING_LIST_BOX_NODE_NAME = "LIGHTNING-DUAL-LISTBOX";
const NUMBER_INPUT_TYPES = ["currency", "integer"];
const BOOLEAN_INPUT_TYPE = "boolean";
const PHONE_INPUT_TYPE = "phone";
const YEAR_INPUT_TYPE = "year";
const DATE_INPUT_TYPE = "date";

const COMMIT_ONCHANGE = new Map([
    [LIGHTNING_INPUT_NODE_NAME, [DATE_INPUT_TYPE]],
    [LIGHTNING_COMBOBOX_NODE_NAME, []],
    [LIGHTNING_LIST_BOX_NODE_NAME, []]
]);

export default class QuoteQuestion extends LightningElement {
    @api quoteRequestId;
    @api selectedAssetId;
    @api selectedQuestion;
    @api questionCategory;
    @api isFollowup;
    @api
    set passedInChoices(value){
        if(this._passedInChoices !== value){
            this._passedInChoices = Object.assign([], value);
            
            // Check if current answer matches one of the new dynamic choices
            if(this._question.answer && this._passedInChoices && this._passedInChoices.length > 0){
                const currentAnswer = this._question.answer;
                const matchingChoice = this._passedInChoices.find(choice => 
                    choice.value === currentAnswer || choice.label === currentAnswer
                );
                
                if(!matchingChoice){
                    // Current answer is not valid with new choices, clear it
                    this._question.answer = null;
                    this._question.value = null;
                }
            }
            
            if(this._question.answer !== null && this._question.answer !== undefined){
                this._fireEvents();
            }
        }
    }
    get passedInChoices(){
        return this._passedInChoices;
    }

    @track currentAnswerHasValidationMessageMap = new Map();

    @api
    set question(value){
        if(this._question !== value) {
            this._question = Object.assign({},value);
            if(
                this._question.answer !== null && 
                this._question.answer !== undefined && 
                !this._question.hasDependentQuestion
            ){
             /**
             * Checks if the current question has follow-up questions with validation failures
             * If validation failures exist in any follow-up questions:
             * - Gets the current question's answer
             * - Maps that answer to true in currentAnswerHasValidationMessageMap to track validation state
             */
            if(
                this._question.hasFollowUp &&
                !!this._question.followUps &&
                this._question.followUps.some(followup =>  !!followup.validationFailedMessage)
            ){
                let answer = this._question.answer;
                this.currentAnswerHasValidationMessageMap.set(answer, true);
            }
                this._fireEvents({isInitial: true});
            }
        }
    }
    get question(){
        return this._question;
    }


    @api
    get validity(){
        let questionInput = this.template.querySelector(".questionInput");
        return questionInput.checkValidity();
    }

    @api
    get response() {
        if(this._question.hasFormQuestions){
            //handle form question specially as they hold the data till time of save.
            let questionInput = this.template.querySelector(".questionInput");
            return questionInput.response;
        }
        return this._question;
    }

    //Once choices get too big the locker service bogs down in callbacks
    //Copying our choices array into normal js objects allows the LWC to render much quicker
    //The other option is to leave everything as a json string and parse in LWC.
    get options(){
        // Prioritize passedInChoices (dynamically loaded) over _question.choices (static)
        if(this.passedInChoices && this.passedInChoices.length > 0){
            return [...this.passedInChoices];
        } else if(this._question.choices && this._question.choices.length){
            return [...this._question.choices]; 
        } else {
            return [];
        }
    }

    get inputClass(){
        let classType = "questionInput";
        if(this._question.hasDependentQuestion){
            classType += " dependent-question";
        }
        if(this.isFollowup){
            classType += " follow-up-question";
        }
        if (this._question.lwcInputType === "date") {
            classType += " date-picker-ui";
        }
        return classType;
    }

    booleanOptions = [
        {label: "Yes", value: "true"},
        {label: "No", value: "false"}
    ];

    _question;
    _passedInChoices;

    @api
    get formEntryMap() {
        if(this._question.hasFormQuestions) {
           //handle form question specially as they hold the data till time of save.
           let questionInput = this.template.querySelector(".questionInput");
           return questionInput.formEntryMap;
        }
        return this._question;
    }

    @api
    report(){
        //This is duplicated in the _inputIsValid function, but a double template query feels worse than 2 checks.
        let questionInput = this.template.querySelector(".questionInput");
        let valid = questionInput.checkValidity();
        if(!valid){
            questionInput.reportValidity();
            questionInput.classList.add("missing-required-input");
        }else{
            if(questionInput.classList.contains("missing-required-input")){
                questionInput.classList.remove("missing-required-input");
            }
        }
    }

    /* Standard input handlers */
    handleOnChange(event){
        event.stopPropagation();
        this.resetValidationMessage();
        let input = event.target;
        const {nodeName, type:inputType, value} = input;
        if(this._question.inputType === YEAR_INPUT_TYPE){
            if(!isFinite(value)) {
                //If the value is not a number remove the alpha character just entered
                event.target.value = value.toString().slice(0,-1);
                return;
            }
        }
        if(this._question.inputType === PHONE_INPUT_TYPE){
            event.target.value = this._formatPhoneNumber(event.target.value);
        }
        let valid = this._inputIsValid();
        if (COMMIT_ONCHANGE.has(nodeName)) {
            switch (nodeName) {
                case LIGHTNING_INPUT_NODE_NAME:
                    if(COMMIT_ONCHANGE.get(nodeName).includes(inputType)){
                        if (valid) {
                            this._commitAnswer(value);
                        }
                    }
                    break;
                case LIGHTNING_COMBOBOX_NODE_NAME:
                    this._commitAnswer(value);
                    break;
                case LIGHTNING_LIST_BOX_NODE_NAME:
                    this._commitAnswer(JSON.parse(JSON.stringify(value)));
                    break;
            }
        }
    }

    resetValidationMessage(){
        console.log("resetValidationMessage");
        this._question.validationFailedMessage = "";
    }
    
    handleOnBlur(event) {
        event.stopPropagation();
        let input = event.target;
        let valid = this._inputIsValid();
        const commitOnBlur = (!COMMIT_ONCHANGE.has(input.nodeName) || !COMMIT_ONCHANGE.get(input.nodeName).includes(input.type));
        if (commitOnBlur) {
            if (valid) {
                this._commitAnswer(input.value);
            }
        }
    }
    
    handleBooleanChanged(event){
        event.stopPropagation();
        this._inputIsValid();
        let selectedValue = event.detail.value;
        this._commitAnswer(selectedValue);
    }

    /* 
        Special question type handlers 
        child LWC should not send data until input is valid so don't check
     */
    handleTypeaheadSelected(event){
        event.stopPropagation();
        let selectedRecord = event.detail.selectedRecord;
        this._commitAnswer(selectedRecord.value);
    }
    
    addressCompleteHandler(event) {
        event.stopPropagation();
        this._commitAnswer(JSON.parse(JSON.stringify(event.detail)));
    }

    _inputIsValid(){
        let questionInput = this.template.querySelector(".questionInput");
        let valid = questionInput.checkValidity();
        let customMessage = "";
        if(this._question.inputType === YEAR_INPUT_TYPE){
            //Since year is a text field we have to do any special validation here
            //We can't set a min max on text
            let yearValue = parseInt(questionInput.value);
            if(yearValue < 1800 || yearValue > 3000){
                customMessage = "Please enter a year betweeen 1800 and 3000 to continue.";
                valid = false;
            }
        }else if(this._question.inputType === PHONE_INPUT_TYPE){
            console.log('DEBUG: Phone validation - questionInput.value:', questionInput.value, 'type:', typeof questionInput.value);
            if (!questionInput.value || typeof questionInput.value !== 'string') {
                console.error('ERROR: questionInput.value is undefined or not a string for phone validation');
                customMessage = "Please enter a valid 10 digit phone number.";
                valid = false;
            } else {
                var cleaned = questionInput.value.replace(/\D/g, '');
                if(cleaned.length !== 10){
                    customMessage = "Please enter a valid 10 digit phone number.";
                    valid = false;
                }
            }
        }
        if(valid){
            //Remove this class here incase they have clicked the button and input is valid
            if(questionInput.classList.contains("missing-required-input")){
                questionInput.classList.remove("missing-required-input");
            }
            //Remove custom validity messages
            questionInput.setCustomValidity("")
        }else{
            questionInput.setCustomValidity(customMessage);
        }
        questionInput.reportValidity();
        return valid;
    }

    /* private helpers */
    _commitAnswer(answer){
        let isAnswerStringTypeAndHasValue = answer !== null &&
            answer !== undefined &&
            typeof answer === 'string' &&
            answer.trim() !== '';
        let isAnswerOtherTypeAndHasValue = answer !== null &&
            answer !== undefined &&
            typeof answer !== 'string';

        if(isAnswerStringTypeAndHasValue || isAnswerOtherTypeAndHasValue){
            this._question.value = answer; // Needed to edit the questions again
            if(NUMBER_INPUT_TYPES.includes(this._question.inputType)){
                answer = parseFloat(answer);
            } else if (this._question.inputType === BOOLEAN_INPUT_TYPE){
                //Q.Value should stay the string
                this._question.value = answer;
                //Q.Answer should be the boolean
                answer = (answer === "true");
            }
            this._question.answer = answer;
            this._fireEvents();
        }
    }

    _fireEvents(opts){
        const isInitial = opts && opts.isInitial === true;
        if (this._question.hasFollowUp) {
            //This is pretty hacky, but if a question has a ton of choices
            //locker service has to bundle all of that up, so just remove them.
            //This keeps the UI responsive
            let followUpsForAssociatedAnswerHasValidationMessage = this.currentAnswerHasValidationMessageMap.has(this._question.answer)
            if(this._question.choices && this._question.choices.length > 100){
                this._question.choices = [];
            }
            this.dispatchEvent(
                new CustomEvent("followup", {
                    detail: {
                        question: this._question,
                        hasValidationMessage: followUpsForAssociatedAnswerHasValidationMessage,
                        isInitial: isInitial
                    }
                })
            );
        }
        if (this._question.hasDependentQuestion) {
            this.dispatchEvent(
                new CustomEvent("journey", {detail: this._question})
            );
        }
    }

    _questionAnswered(){
        return this._question.answer !== null &&
                this._question.answer !== undefined;
    }

    _formatPhoneNumber(phoneNumberString) {
        console.log('DEBUG: _formatPhoneNumber called with phoneNumberString:', phoneNumberString, 'type:', typeof phoneNumberString);
        
        if (!phoneNumberString || typeof phoneNumberString !== 'string') {
            console.error('ERROR: phoneNumberString is undefined or not a string in _formatPhoneNumber');
            return phoneNumberString || '';
        }
        
        //found at https://www.mhamzas.com/blog/2020/05/21/adding-an-input-mask-to-a-lightning-web-component/
        const x = phoneNumberString
                    .replace(/\D+/g, '')
                    .match(/(\d{0,3})(\d{0,3})(\d{0,4})/);

        return !x[2] ? x[1] : `(${x[1]}) ${x[2]}` + (x[3] ? `-${x[3]}` : ``);
    }
}