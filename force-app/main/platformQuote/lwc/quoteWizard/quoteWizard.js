import {LightningElement, api, wire, track} from "lwc";
import {ShowToastEvent}                     from "lightning/platformShowToastEvent";

import createQuoteRequest              from "@salesforce/apex/RI_QuotingController.createQuoteRequest";
import getOnloadValues                 from "@salesforce/apex/RI_QuotingController.getOnloadValues";
import getCarriersForOpportunityAndLOB from "@salesforce/apex/RI_QuotingPicklistController.getCarriersForOpportunityAndLOB";
import saveAndGetQuestionsForCategory  from "@salesforce/apex/RI_QuotingController.saveAndGetQuestionsForCategory";
import saveQuotes                      from "@salesforce/apex/RI_QuotingController.saveQuotes";
import submitQuote                     from "@salesforce/apex/RI_QuotingController.submitQuote";
import checkQuoteRequestStatus         from "@salesforce/apex/RI_QuotingController.checkQuoteRequestStatus";
import saveCarriersForQuoteRequest     from "@salesforce/apex/RI_QuotingController.saveCarriersForQuoteRequest";
import getCategoryForQuoteRequest     from "@salesforce/apex/RI_QuotingController.getCategoryForQuoteRequest";
import createAssetsOnAccount           from "@salesforce/apex/RI_QuotingController.createAssetsOnAccount";
import saveQuoteRequestStep            from "@salesforce/apex/RI_QuoteRequestHelper.saveQuoteRequestStep";
import getQuoteRequestData             from "@salesforce/apex/RI_QuoteRequestSelector.getRequestById";
import validateAnswers                 from "@salesforce/apex/RI_QuotingController.validateAnswers";

import LOB_ICONS from "@salesforce/resourceUrl/lobIcons";

import {reduceErrors}       from "c/baseUtils";
import {configureQuestion}  from "c/quoteQuestionUtils";
import { RefreshEvent} from 'lightning/refresh';

const ERROR_TITLE = "An error has occurred";
const NOTICE_TITLE = "Notice";
const SUCCESS_TITLE = "Success";
const ACCOUNT_NAME_PLACEHOLDER = "ACCOUNT_NAME";
const NO_PROVIDERS_ERROR = "There are no providers avaiable for the selected state. Please select a new state to proceed.";
const INVALID_QUOTE_NOTICE = "Any failed or pending quotes will not be created for the Opportunity.";
const NO_QUOTES_SELECTED_NOTICE = "No quotes were selected to save. Please make a selection to save quotes to the Opportunity.";

const RETRY_TIMES = [5000, 10000, 15000, 30000, 30000, 30000];

const RATER_AVAILABLE = "RATER_AVAILABLE";
const RENEGADE_APPOINTED = "RENEGADE_APPOINTED";

export default class QuoteWizard extends LightningElement {


    // Constants for asset-creating categories
    ASSET_CREATING_CATEGORIES = ['SAGE_VEHICLE', 'SAGE_DRIVER'];

    @api recordId;
    @api
    set quoteRequestId(value){
        if(this._quoteRequestId !== value) {
            this._quoteRequestId = value;
            this._loadQuoteRequest();
        }
    }
    get quoteRequestId(){
        return this._quoteRequestId;
    }
    _quoteRequestId = "";
    @track providerOptions;
    @track renegadeAppointedProviderOptions=[];
    @track inRetryPattern;
    @track showRetrySpinner;
    
    lineOfBusiness;
    selectedQuoteCodes;
    quickQuote = true;
    image;
    subtitle;
    stepHeader;
    currentStep;
    bufferLoading;
    initialLoading;
    lobTypeToQuestionCategories;
    categoriesQuestions = [];
    showQuestions = false;
    currentQuestionCategory;
    retryTimer;
    retryCount;
    countDownTimer;
    fetchQuoteResults = false;
    providersAvailable;
    //Error Messages
    noProvidersErrorMessage;
    retryMessage;
    //Step Names
    lob_step = "lobSelectionStep";
    address_step = "addressConfirmationStep";
    effective_date_step = "effectiveDateConfirmationStep";
    carrier_step = "carrierSelectionStep";
    question_step = "questionSelectionStep";
    quote_submission_step = "quoteSubmissionStep";
    quote_review_step = "quoteReviewStep";
    quote_save_step = "quoteSaveStep";
    quote_success_step = "quoteSuccessStep";

    _oppAccName;
    _stepHeaderOptions;
    _selectedProviderCodes;

    //only fires when native "next" button is used on c-wizard
    updateHeader(event) {
        const currentStep = event.detail.currentStep;
        this.currentStep = currentStep;
        const stepHeaderOption = this._stepHeaderOptions.get(currentStep);
        if (currentStep === this.lob_step) {
            this.stepHeader = stepHeaderOption.title.replace(ACCOUNT_NAME_PLACEHOLDER, this._oppAccName);
        } else {
            this.stepHeader = stepHeaderOption.title;
        }
        this.subtitle = stepHeaderOption.subtitle;
    }

    /**
     * Step : Select LOB
     */
    handleLobSelection(event) {
        const lob = event.detail.item;
        this.lineOfBusiness = lob;
        this.bufferLoading = true;
        createQuoteRequest({lobType: lob, opportunityId: this.recordId})
            .then(quoteRequestId =>{
                this._quoteRequestId = quoteRequestId;
                this._jumpToWizardStep(this.effective_date_step);
                this.bufferLoading = false;
            })
            .catch(error => {
                this._showError(error);
                this.bufferLoading = false;
            });
    }

    /**
     * Step : Effective Date Confirmed
     */
    proceedToAddressConfirmation(event){
        //Have to do this here since confirmation LWC lifecycle hooks are called before we have lob
        this._jumpToWizardStep(this.address_step);
    }
    /**
     * Step : Address Confirmed
     */
    proceedToCarrierSelect(event){
        getCarriersForOpportunityAndLOB({ lobType:this.lineOfBusiness, quoteRequestId: this._quoteRequestId })
            .then(carrierWrappersMap => {
                let carrierMap = new Map(Object.entries(carrierWrappersMap));
                
                if(carrierMap.has(RATER_AVAILABLE) && carrierMap.get(RATER_AVAILABLE).length > 0){
                    this.providerOptions = carrierMap.get(RATER_AVAILABLE);
                    this.providersAvailable = true;

                    //When previous button is clicked or when continue button is clicked
                    if(this._selectedProviderCodes.length > 0){
                                this.providerOptions.forEach(option => {
                                    let optionCarrierCode = option.carrierCode;
                                    if(this._selectedProviderCodes.includes(optionCarrierCode)){
                                        option.selected = true;
                                    }
                                });
                        }else{
                            //This signifies a new quote flow or a cloned request flow ie. when _selectedProviderCodes is not set.
                            this.providerOptions.forEach(option => {
                                let optionCarrierCode = option.carrierCode;
                                option.selected = true;
                                this._selectedProviderCodes.push(optionCarrierCode);
                            });
                        }
                    //Removed until pickable html works
                    // if(this._selectedProviderCodes.length > 0){
                    //     this.providerOptions.forEach(option => {
                    //         let optionCarrierCode = option.carrierCode;
                    //         if(this._selectedProviderCodes.includes(optionCarrierCode)){
                    //             option.selected = true;
                    //         }else{
                    //             option.selected = false;
                    //         }
                    //     });
                    // }
                }

                if(carrierMap.has(RENEGADE_APPOINTED) && carrierMap.get(RENEGADE_APPOINTED).length>0){
                    this.renegadeAppointedProviderOptions = carrierMap.get(RENEGADE_APPOINTED);
                }

                this._jumpToWizardStep(this.carrier_step);
                const carrierSelector = this.template.querySelector('.carrierSelector');
                if(carrierSelector !== undefined && carrierSelector !== null){
                    carrierSelector.loadCarrierData();
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    /**
     * Step : Select Carriers
     */

    handleProviderSelection(event){
        this._selectedProviderCodes = [];
        const selectedCarriers = event.detail;
        selectedCarriers.forEach(selectedCarrier => {
            this._selectedProviderCodes.push(selectedCarrier.carrierCode);
        });
        this.providerOptions.forEach(option => {
            if(this._selectedProviderCodes.includes(option.carrierCode)){
                option.selected = true;
            }
            else{
                option.selected = false;
            }
        });
    }

    selectCarriers(){
        if(!this.validateSelectedCarriers()){
            return;
        }
        saveCarriersForQuoteRequest({ 
            quoteRequestId : this._quoteRequestId, 
            carriers : this._selectedProviderCodes,
            quickQuote: this.quickQuote
        })
            .then(data => {
                this.lobTypeToQuestionCategories = {};
                this.lobTypeToQuestionCategories["AUTO"] = [...data.autoCategories].sort((a, b) => a.priority - b.priority);
                this.lobTypeToQuestionCategories["HOME"] = [...data.homeCategories].sort((a, b) => a.priority - b.priority);
                this.lobTypeToQuestionCategories["FLOOD"] = [...data.floodCategories].sort((a, b) => a.priority - b.priority);
                this.bufferLoading = true;
                this.currentQuestionCategory = this.lobTypeToQuestionCategories[this.lineOfBusiness][0];
                this._jumpToWizardStep(this.question_step);
                this._saveAndGetCategoryQuestions([]);
            })
            .catch(error => {
                this._showError(error);
            });
    }

    validateSelectedCarriers(){
        if(this._selectedProviderCodes.length == 0) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Carrier(s) Selection Required",
                    message: "Please select one or more Carriers to continue",
                    variant: "warning",
                    mode: "dismissable"
                })
            );
            return false;
        }
        const providerOptions = this.template.querySelector('.carrierSelector').providerOptions;
        let credentialsSet = true;
        providerOptions.forEach(provider => {
            if(this._selectedProviderCodes.includes(provider.carrierCode) && provider.setlogin){
                credentialsSet = false;
            }
        });
        if(!credentialsSet){
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Set Credentials",
                    message: "Please set login credentials for all the Selected Carriers",
                    variant: "warning",
                    mode: "dismissable"
                })
            );
            return false;
        }
        return true;
    }
    
    toggleQuickQuote(event){
        this.quickQuote = event.target.checked;
    }

    /**
     * Step : Answer Questions
     */
    async saveFormSubmission(event) {
        let questionCategories = this.lobTypeToQuestionCategories[this.lineOfBusiness];
        const eventPayload = event.detail;
        //move forward = 1, move backward = -1. This is used to move forward or backward in the categories.
        const categoryModifier = eventPayload.nextCategory === true ? 1 : -1 ; 
        //nextQuestionCategoryIndex is subtracted by 1 if previous is clicked otherwise added by 1 
        const nextQuestionCategoryIndex = questionCategories.findIndex(
            questionCategory => questionCategory.apiName === this.currentQuestionCategory.apiName) + categoryModifier;
    
        this.bufferLoading = true;

        //signifies end of categories/headers.
        if(nextQuestionCategoryIndex === questionCategories.length) {
            this._submitQuote(eventPayload.answeredQuestions);
            return;
        }else if(nextQuestionCategoryIndex === -1) {//Signifying start of categories/headers
            //Go back to carrier Select
            this.proceedToCarrierSelect(event);
            return;
        }

        // If no answers or not moving to next category, proceed to next category
        if (!eventPayload.nextCategory || eventPayload.answeredQuestions.length === 0) {
            this._saveAndFetchQuestionForCategory(questionCategories, nextQuestionCategoryIndex, eventPayload);
            return;
        }

        // validate and process answers
        await this.validateAndProcessAnswers(
            eventPayload, 
            nextQuestionCategoryIndex, 
            categoryModifier, 
            questionCategories);

        
        //             console.log("validating questionAnswers.length : " + questionAnswers.length);
        //             validateAnswers({
        //                 quoteRequestId: this._quoteRequestId,
        //                 category: this.currentQuestionCategory.apiName,
        //                 questionsWithAnswer: questionAnswers,
        //                 multiFormEntries: multiFormEntries
        //             }).then(data => {
        //                 console.log("validation failed Messages : " + JSON.stringify(data));
        //                 if(data && data.length > 0){
                            
        //                     console.log("Before Validation this.categoriesQuestions : "+ JSON.stringify(this.categoriesQuestions));

        //                     if (data != null && Array.isArray(data)) {
        //                         console.log("After Validation and error message is appended QuestionWrapper list is : "+ JSON.stringify(data));

        //                         let questions = [];
        //                         for (let questionWrapper of [...data]) {
        //                             configureQuestion(questionWrapper);
        //                             questions.push(questionWrapper);
        //                         }
        //                         questions.sort((a, b) => a.questionDisplayOrder - b.questionDisplayOrder);
                                                                
        //                         this.categoriesQuestions = [...questions];
                                    
        //                         console.log("After Validation this.categoriesQuestions : "+ JSON.stringify(this.categoriesQuestions));

        //                         this.bufferLoading = false;
        //                         this.showQuestions = true;
                            
        //                         // Stop the flow - do not proceed to next category
        //                         return;
        //                     } else {
        //                         console.error('this.data is not an array:', this.data);
        //                     }
                            
        //                 }else{
        //                     const assetCreatingCategories = ['SAGE_VEHICLE', 'SAGE_DRIVER'];
        //                     const currentQuestionCategoryIndex = nextQuestionCategoryIndex - categoryModifier;
        //                     const currentCategory = questionCategories[currentQuestionCategoryIndex];

        //                     if (eventPayload.nextCategory === true && assetCreatingCategories.includes(currentCategory.apiName)) {
        //                         //@TODO: SAL-2763 create Asset creator for other categories eg, property, home info etc.
        //                         this._createAssetsOnAccount(this.currentQuestionCategory.apiName.toString(), eventPayload.formEntries)
        //                             .then(() => this._saveAndFetchQuestionForCategory(questionCategories,nextQuestionCategoryIndex,eventPayload))
        //                             .catch(error => {
        //                                 this._showError(error);
        //                             })
        //                             .finally(() => {
        //                                 this.bufferLoading = false;
        //                             });
        //                         return;
        //                     } else {
        //                         this._saveAndFetchQuestionForCategory(questionCategories, nextQuestionCategoryIndex, eventPayload);
        //                     }
        //                 }
        //             }).catch(error => {
        //                 console.log("Exception while validating Answers : " + error.message);
        //                 this._showError(error);
        //             })
    }

    /**
     * Validates the answers given by the user for the current category.
     * If the answers are valid, it proceeds to the next category or creates assets based on the category type.
     * If the answers are invalid, it displays the validation errors to the user.
     * 
     * @param {Object} eventPayload - The event payload from the question component.
     * @param {Number} nextQuestionCategoryIndex - The index of the next question category.
     * @param {Number} categoryModifier - A modifier to move to the next category or previous category.
     * @param {Array} questionCategories - The list of question categories.
     */
    async validateAndProcessAnswers(eventPayload, nextQuestionCategoryIndex, categoryModifier, questionCategories) {
        const questionAnswers = eventPayload.answeredQuestions;
        const multiFormEntries = eventPayload.formEntries; // this is only available for multi form question type.

        this.bufferLoading = true;

        try {
            console.log('Validating questionAnswers.length:', questionAnswers.length);

            // Validate answers using Apex
            const validationData = await validateAnswers({
                quoteRequestId: this.quoteRequestId,
                category: this.currentQuestionCategory.apiName,
                questionsWithAnswer: questionAnswers,
                multiFormEntries: multiFormEntries
            });

            if (validationData?.length > 0) {
                // Handle validation errors
                this.handleValidationErrors(validationData);
            } else {
                // Proceed to the next category or create assets
                await this.handleNextCategoryOrCreateAssets(
                    eventPayload,
                    nextQuestionCategoryIndex, 
                    categoryModifier, 
                    questionCategories);
            }
        } catch (error) {
            console.error('Exception while validating answers:', error.message);
            this._showError('Validation Error', error.message, 'error');
        } finally {
            this.bufferLoading = false;
        }
    }

    /**
     * Handles validation errors by updating the questions list.
     * @param {Array} validationData - The validation data containing error messages.
     */
    handleValidationErrors(validationData) {
        if (Array.isArray(validationData) && validationData.length > 0) {
            // Process and sort questions
            const questions = validationData.map(questionWrapper => {
                configureQuestion(questionWrapper);
                return questionWrapper;
            }).sort((a, b) => a.questionDisplayOrder - b.questionDisplayOrder);

            this.categoriesQuestions = [...questions];
            this.showQuestions = true;
            return;

        } else {
            console.error('Validation data is not an array:', validationData);
        }
    }


    /**
     * Handles the next category by creating assets for specific categories 
     * and then saving the current answers and fetching the questions for the next category.
     * @param {Object} eventPayload - The event payload from the quoteQuestionDisplay component.
     * @param {Number} nextQuestionCategoryIndex - The index of the next question category.
     * @param {Number} categoryModifier - A modifier to move to the next category or previous category.
     * @param {Array} questionCategories - The list of question categories.
     */
    async handleNextCategoryOrCreateAssets(eventPayload, nextQuestionCategoryIndex, categoryModifier, questionCategories) {
        const currentQuestionCategoryIndex = nextQuestionCategoryIndex - categoryModifier;
        const currentCategory = questionCategories[currentQuestionCategoryIndex];

        if (eventPayload.nextCategory === true && this.ASSET_CREATING_CATEGORIES.includes(currentCategory.apiName)) {
            // Create assets for specific categories
            try {
                await this._createAssetsOnAccount({
                    questionCategory: currentCategory.apiName.toString(),
                    formEntryMap: eventPayload.formEntries
                });
            } catch (error) {
                console.error('Exception while creating assets:', error);
                this._showError('Asset Creation Error', error.message, 'error');
            }
        }

        await this._saveAndFetchQuestionForCategory(
            questionCategories,
            nextQuestionCategoryIndex,
            eventPayload);
    }

    _saveAndFetchQuestionForCategory(questionCategories,nextQuestionCategoryIndex,eventPayload) {
        this.currentQuestionCategory = questionCategories[nextQuestionCategoryIndex];
        this._saveAndGetCategoryQuestions(eventPayload.answeredQuestions);
    }

    async _createAssetsOnAccount(questionCategory, formEntryMap){
        try{
            const formEntries = Object.assign({}, formEntryMap);
            return await createAssetsOnAccount({
                quoteRequestId: this._quoteRequestId,
                questionCategory: questionCategory.toString(),
                formEntries: formEntries,
            });
        }catch(error){
            console.error('Exception while creating assets:', error);
        }
    }
    /**
     * Step : Present Quotes
     */
    handleQuotesSelected(event){
        this.selectedQuoteCodes = event.detail;
    }

    handleFailedQuoteSelected(event){
        this._showWarningNotice(INVALID_QUOTE_NOTICE);
    }

    handleShowError(event){
        this._showError(event.detail);
    }

    /**
     * Step : Save Quotes
     */
    handleSavePresentedQuotes(event){
        if (this.selectedQuoteCodes.length > 0) {
            this._savePresentedQuotes();
        } else {
            this._showWarningNotice(NO_QUOTES_SELECTED_NOTICE);
        }
    }

    /**
     * Private Helpers
     */
    _initComponent(){
        this.providerOptions = [];
        this.initialLoading = true;
        this.bufferLoading = false;
        this.lineOfBusiness = '';
        this._selectedProviderCodes = [];
        this.selectedQuoteCodes = [];
        this.noProvidersErrorMessage = NO_PROVIDERS_ERROR;
        this.retryCount = 0;
        this.inRetryPattern = false;
        this.providersAvailable = false;
        this.image = {
            "Auto": LOB_ICONS + "/Auto.png",
            "Auto_Filled": LOB_ICONS + "/Auto_Filled.png",
            "Home": LOB_ICONS + "/Home.png",
            "Home_Filled": LOB_ICONS + "/Home_Filled.png",
            "Flood": LOB_ICONS + "/Flood.png",
            "Flood_Filled": LOB_ICONS + "/Flood_Filled.png",
        };
        this._stepHeaderOptions = this._buildStepHeaders();
    }

    _loadQuoteRequest() {
        this._initComponent();
        const payload = {policyId: this.recordId};
        getOnloadValues(payload)
            .then(data => {
                this._oppAccName = data.accName;
            })
            .catch(error => {
                this._showError(error);
            })
            .finally(onFinal => {
                this.lobTypeToQuestionCategories = {};
                //For Existing QR flow
                if (this._quoteRequestId !== undefined && this._quoteRequestId !== null) { //For new QRs the id will be null
                    getCategoryForQuoteRequest({quoteRequestId: this._quoteRequestId})
                    .then(data =>{
                        this.lobTypeToQuestionCategories["AUTO"] = [...data.autoCategories].sort((a, b) => a.priority - b.priority);
                        this.lobTypeToQuestionCategories["HOME"] = [...data.homeCategories].sort((a, b) => a.priority - b.priority);
                        this.lobTypeToQuestionCategories["FLOOD"] = [...data.floodCategories].sort((a, b) => a.priority - b.priority);
                        getQuoteRequestData({ quoteRequestId: this._quoteRequestId })
                        .then(data => {
                            if(data && data[0] != null){
                                const quoteRequest = data[0];
                                //This handles while continue button is clicked to maintain the selected carrier codes.
                                //Somehow the cloned quote request does not have the Carrier_Codes__c from the original quote request.
                                if(quoteRequest.Carrier_Codes__c !== undefined){
                                this._selectedProviderCodes = quoteRequest.Carrier_Codes__c.split(",");
                                }
                                this.lineOfBusiness = quoteRequest.Line_of_Business_Type__c;
                                this._setStepFromQR(quoteRequest);
                            }
                        });
                    });
                } else {
                    //This is new QR flow.
                    let wizard = this.template.querySelector("c-wizard");
                    wizard.currentStep = this.lob_step;
                    const stepHeaderOption = this._stepHeaderOptions.get(this.lob_step);
                    this.stepHeader = stepHeaderOption.title.replace(ACCOUNT_NAME_PLACEHOLDER, this._oppAccName);
                    this.subtitle = stepHeaderOption.subtitle;
                    this.initialLoading = false;
                }
            });
    }

    _jumpToWizardStep(stepName) {
        let wizard = this.template.querySelector("c-wizard");
        wizard.currentStep = stepName;
        const stepHeaderOption = this._stepHeaderOptions.get(stepName);
        this.stepHeader = stepHeaderOption.title;
        this.subtitle = stepHeaderOption.subtitle;
        saveQuoteRequestStep({quoteRequestId: this._quoteRequestId, step: stepHeaderOption.label});
        this.bufferLoading = false;
    }

    _saveAndGetCategoryQuestions(questionAnswers){
        //Scroll up first
        const topDiv = this.template.querySelector(".header-tag");
        topDiv.scrollIntoView({behavior: "smooth", block: "center", inline: "nearest"});
        saveAndGetQuestionsForCategory({
            quoteRequestId: this._quoteRequestId,
            category: this.currentQuestionCategory.apiName,
            questions: questionAnswers,
        })
            .then(questionWrappers => {
                let questions = [];
                for (let questionWrapper of [...questionWrappers]) {
                    configureQuestion(questionWrapper);
                    questions.push(questionWrapper);
                }
                questions.sort((a, b) => a.questionDisplayOrder - b.questionDisplayOrder);
                this.categoriesQuestions = [...questions];
                this.bufferLoading = false;
                this.showQuestions = true;
            })
            .catch(error => {
                this._showError(error);
            })
            .finally(onFinal => {
                const qStep = "Q&A: " + this.currentQuestionCategory.label;
                saveQuoteRequestStep({quoteRequestId: this._quoteRequestId, step: qStep});
            });
    }

    _submitQuote(answeredQuestions){
        const payload = { quoteRequestId:this._quoteRequestId, questions:answeredQuestions };
        submitQuote(payload)
            .then(() => {
                this.bufferLoading = false;
                this._jumpToWizardStep(this.quote_submission_step);
                this._checkQuoteRequestStatus();
            })
            .catch(error => {
                console.log("Error in submitQuote: " + error);
                this._showError(error);
            });
    }

    _checkQuoteRequestStatus() {
        checkQuoteRequestStatus({ quoteRequestId:this._quoteRequestId })
            .then(quoteStatuses => {
                let hasPendingQuoteStatus = false;
                //Check if we've gotten any QuoteStatusResponses back first.
                if (quoteStatuses.length > 0) {
                    //Cycle through the QuoteStatusResponses to check if any are still pending.
                    for (let quoteStatus of [...quoteStatuses]) {
                        if (quoteStatus.quoteResultStatus == "PENDING"){
                            hasPendingQuoteStatus = true;
                            break;
                        }
                    }
                } else {
                    //Since we didn't get any results back yet, making hasPendingQuoteStatus to true so we try again.
                    hasPendingQuoteStatus = true;
                }

                // reset count down timer every pass no matter what
                window.clearInterval(this.countDownTimer);
                if (hasPendingQuoteStatus == false) {
                    //Set display flags
                    this.inRetryPattern = false;
                    this.showRetrySpinner = false;
                    //Clear timers
                    window.clearTimeout(this.retryTimer);
                    //Move us to the next step and get the final quote results
                    this.fetchQuoteResults = true;
                    this._jumpToWizardStep(this.quote_review_step);
                }else{
                    this.inRetryPattern = true;
                    this.showRetrySpinner = true;
                    this.retryTimer = setTimeout(() =>{
                        if(this.retryCount < RETRY_TIMES.length){
                            this._checkQuoteRequestStatus();
                        }else{
                            this.showRetrySpinner = false;
                            //Clear timers
                            window.clearTimeout(this.retryTimer);
                            //Move us to the next step and get the final quote results
                            this.fetchQuoteResults = true;
                            this._jumpToWizardStep(this.quote_review_step);
                        }
                    }, RETRY_TIMES[this.retryCount]);
                    let timerSeconds = RETRY_TIMES[this.retryCount] / 1000;
                    this.countDownTimer = setInterval(() => {
                        timerSeconds--;
                        if(timerSeconds < 0){
                            timerSeconds = 0;
                        }
                        this.retryMessage = `Pending quote found. Retrying in... ${timerSeconds} seconds`;
                    }, 1000);
                    this.retryCount++;
                }
            })
            .catch(error => {
                this._showError(error);
            });
    }

    _savePresentedQuotes() {
        this._jumpToWizardStep(this.quote_save_step);
        saveQuotes({ quoteRequestId:this._quoteRequestId, selectedCarriers:this.selectedQuoteCodes })
            .then(data => {
                this._jumpToWizardStep(this.quote_success_step);
                this._showSuccessNotice();
                //window.location.reload();
                this.dispatchEvent(new CustomEvent('resettool'));
                this.dispatchEvent(new RefreshEvent());
            })
            .catch(error => {
                this._showError(error);
            });
    }

    _setStepFromQR(quoteRequest){
        const lastStep = quoteRequest.Last_Stage__c;
        if(lastStep.includes(":")){
            //They were on Q&A
            this.bufferLoading = true;
            let lastStepCategory = lastStep.split(":")[1].trim();
            let categoryList = [...this.lobTypeToQuestionCategories[this.lineOfBusiness]];
            let categoryIdx = categoryList.findIndex(element =>
                element.label === lastStepCategory
            );
            this.currentQuestionCategory = this.lobTypeToQuestionCategories[this.lineOfBusiness][categoryIdx];
            this._jumpToWizardStep(this.question_step);
            this._saveAndGetCategoryQuestions([]);
        }else{
            let stepName = this._getMapKeyFromLabelValue(lastStep);
            if(stepName === null || stepName === undefined || stepName === ""){
                //Old quote request with no current step set default to lob selection
                stepName = this.lob_step;
            }
            switch (stepName) {
                case this.carrier_step:
                    this.quickQuote = quoteRequest.Quick_Quote__c;
                    this.proceedToCarrierSelect();
                    break;
                default:
                    this._jumpToWizardStep(stepName);
                    break;
            };
        }
    }

    _getMapKeyFromLabelValue(val){
        return [...this._stepHeaderOptions.entries()]
            .filter(({ 1: v }) => v.label === val)
            .map(([k]) => k)[0];
    }

    _buildStepHeaders(){
        let res = new Map();
        res.set(this.lob_step, {
            title: `What lines are we adding today for ${ACCOUNT_NAME_PLACEHOLDER}?`,
            subtitle: "Please select all that apply.",
            label: "Line Of Business Selection"
        });
        res.set(this.effective_date_step, {
            title: "Effective Date Confirmation",
            subtitle: "Please confirm the effective date you would like to use for this quote.",
            label: "Effective Date Confirmation"
        });
        res.set(this.address_step, {
            title: "Address Confirmation",
            subtitle: "Please confirm the address you would like to use for this quote.",
            label: "Address Confirmation"
        });
        res.set(this.carrier_step, {
            title: "What Carriers would you like to quote with?",
            subtitle: "Please select the quotes you want included.",
            label: "Carrier Selection"
        });
        res.set(this.question_step, {
            title: "Let's gather some additional information.",
            subtitle: "Please answer screening questions.",
            label: "Q&A"
        });
        res.set(this.quote_submission_step, {
            title: "Finding the best quotes now!",
            subtitle: "Please wait while we prepare quotes for your review.",
            label: "Quote Submitted"
        });
        res.set(this.quote_review_step, {
            title: "Let's review what we found.",
            subtitle: "Please select the quotes you want to present.",
            label: "Quote Submitted"
        });
        res.set(this.quote_save_step, {
            title: "Saving selected quotes now!",
            subtitle: "Please wait while these are saving.",
            label: "Quote Submitted"
        });
        res.set(this.quote_success_step, {
            title: "Success! Quotes are saved to this Opportunity.",
            subtitle: "You can now close the quoting tool.",
            label: "Quote Submitted"
        });
        return res;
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

    _showWarningNotice(message){    
        this.dispatchEvent(
            new ShowToastEvent({
                title: NOTICE_TITLE,
                message: message,
                variant: "warning",
                mode: "dismissable",
                duration: 3000 //3 seconds
            }),
        );
    }

    _showSuccessNotice(){
        this.dispatchEvent(
            new ShowToastEvent({
                title: SUCCESS_TITLE,
                message: "Quotes have been successfully saved.",
                variant: "success",
                mode: "dismissable",
                duration: 3000 //3 seconds
            }),
        );
    }
}