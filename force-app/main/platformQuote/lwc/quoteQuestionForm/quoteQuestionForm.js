import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
//Custom events
import getChoicesForDependentQuestion from '@salesforce/apex/RI_QuotingQuestionHelper.getChoicesForQuestionWithAnswers';
import populateQuestionsWithAsset from '@salesforce/apex/RI_QuotingQuestionHelper.populateQuestionsWithAsset';
import fetchSavedAssetQuestions from '@salesforce/apex/RI_QuotingQuestionHelper.fetchSavedAssetQuestions';
import clearActiveAsset from '@salesforce/apex/RI_QuoteRequestHelper.clearActiveAsset';
import { reduceErrors } from 'c/baseUtils';
import { configureQuestion } from 'c/quoteQuestionUtils';
import getAllAssetsByType from '@salesforce/apex/RI_QuotingPicklistControllerHelper.getAllAssetsByType';
import getPolicyIdByQuoteRequestId from '@salesforce/apex/RI_QuotingPicklistControllerHelper.getPolicyIdByQuoteRequestId';
import lookupDetails from '@salesforce/apex/RI_Lookup_Service.lookupDetails';

const ERROR_TITLE = 'An error has occurred.';
const OVERWRITE_TITLE = 'Warning: Possible data loss.';
const INVALID_VIN_TITLE = 'Invalid VIN entered.';
const INVALID_VIN_MESSAGE =
    'Invalid VIN entered. Please check input and try again.';
const NOTICE_TITLE = 'Notice';
const DRIVER_ASSET_TYPE = {
    ddPlaceholder: 'Select Driver',
    addButtonLabel: '+ Add Driver',
    ddLabel: 'Account Drivers',
    iconName: 'custom:custom15',
    assetType: 'Driver',
    selectionHeader:
        "Please select or add the drivers you'd like to include in your quote.",
    lookupButtonLabel: 'Lookup Driver',
    noDataHeader: 'No drivers found. Please add a driver to proceed with your quote'
};
const VEHICLE_ASSET_TYPE = {
    ddPlaceholder: 'Select Vehicle',
    addButtonLabel: '+ Add Vehicle',
    ddLabel: 'Account Vehicles',
    iconName: 'custom:custom31',
    assetType: 'Vehicle',
    selectionHeader:
        "Please select or add the vehicles you'd like to include in your quote.",
    lookupButtonLabel: 'Lookup Vehicle',
    noDataHeader: 'No vehicles found. Please add a vehicle to proceed with your quote.'
};
const ACCIDENT_VIOLATION_ASSET_TYPE = {
    addButtonLabel: 'Add Violation',
    assetType: 'Accident_Violation',
};
export default class QuoteQuestionForm extends LightningElement {
    @track
    cardItems = []; // list of assets to display in the card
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
    selectedAssetType = {};
    modalQuestionList = [];
    _formEntries = new Map(); // Only contains data for truly selected assets (for quote)
    _manuallyAddedData = new Map(); // Stores data for manually added assets (for persistence)
    _question; // is the question that has the form questions set as true.
    _initialQuestionList;
    _assetSelected;
    @track options;
    selectedNickname = '';
    selectedDisplayName = '';
    formButtonLabel = 'Create Entry';
    isEditing = false;
    selectedFormQuestions = [];
    prefillFollowUps = true;
    @api
    selectedQuestion;
    showAssetCards = false;
    _policyId; // policyId of the quote request
    @track
    lookupEnabled = true; // flag to check if lookup button is enabled

    @track
    fetchedAssets; // list of assets fetched
    @track
    isLoading = false;

    /**
     * @param {string} value
     */
    @api
    set selectedAssetId(value) {
        if (value) {
            this._assetSelected = value;
        }
    }

    get selectedAssetId() {
        return this._assetSelected;
    }

    get hasCardItems() {
        return this.cardItems.length > 0;
    }

    @api
    set question(value) {
        if (this._question !== value) {
            // checking if question is not already available.
            this._question = Object.assign({}, value);

            //Have to do this because there is no indicator when the questions come back what is supposed to be the base line set of questions
            this._initialQuestionList = Object.assign(
                [],
                this._question.formQuestions.filter(
                    (qq) =>
                        qq.controllingQuestions !== null ||
                        qq.controllingQuestions !== undefined
                )
            );
            this.modalQuestionList = this._initialQuestionList; // if there are questions this should already have the validation failed message.

            if (
                this._question.questionId === 'SAGE_PLAUTO_00007' ||
                this._question.questionId === 'SAGE_PLAUTO_00001'
            ) {
                this.showAssetCards = true;
                this.useCards = true;
                this.selectedAssetType =
                    this._question.questionId === 'SAGE_PLAUTO_00001'
                        ? VEHICLE_ASSET_TYPE
                        : DRIVER_ASSET_TYPE;
                this.question.label = this.selectedAssetType.addButtonLabel;
            } else if (this._question.questionId === 'SAGE_PLAUTO_00018') {
                this.selectedAssetType = ACCIDENT_VIOLATION_ASSET_TYPE;
            }
            this._initEntries(this._question);

            // get policy id and if policy already looked up earlier to enable/disable lookup button
            getPolicyIdByQuoteRequestId({ quoteRequestId: this.quoteRequestId })
                .then((data) => {
                    if (data) {
                        if (data.policyId) {
                            this._policyId = data.policyId;
                        }
                        if (data.lookupStatus === 'YES') {
                            this.lookupEnabled = false;
                        }
                    }
                })
                .catch((error) => {
                    // Handle any errors that may occur in the async operation
                    console.error('Error fetching policy data: ', error);
                });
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
    checkValidity() {
        return this._formEntries.size > 0;
    }

    @api
    reportValidity() {
        if (!this.checkValidity()) {
            let entryFormButton = this.template.querySelector(
                '[data-id="showEntryFormButton"]'
            );
            if (entryFormButton !== null) {
                entryFormButton.classList.add('required_button');
            }
        }
    }

    get _modal() {
        return this.template.querySelector('c-modal');
    }

    @api
    launchForm() {
        //reset the question back to its initial state
        this.prefillFollowUps = false;
        this.modalQuestionList = JSON.parse(
            JSON.stringify(this._initialQuestionList)
        );
        this._modal.show();
    }

    closeForm() {
        // Reset form state
        this.formButtonLabel = 'Create Entry';
        this.isEditing = false;
        this.selectedDisplayName = '';
        this.selectedFormQuestions = [];
        this._assetSelected = undefined;
        
        clearActiveAsset({ quoteRequestId: this.quoteRequestId })
            .then(() => {
                this._modal.hide();
                this.selectedNickname = '';
                this.prefillFollowUps = false;
            })
            .catch((error) => {
                this._showError(error);
            });
    }

    initializeSubForm(event) {
        this.launchForm();
        if (event && event.target) {
            event.target;
        }
    }

    handleCreateEntry(event) {
        const questions = [...this.template.querySelectorAll('.quoteQuestion')];
        let validForm = true;
        let nicknamePopulated = true;
        let overwritting = false;
        let answeredFormQuestions = []; //reset the answered questions for each new entry

        //Handled seperately from the quote questions since it is a default input not a quoteQuestion LWC
        let nicknameInput = this.template.querySelector('.nicknameInput');
        if (nicknameInput) {
            nicknamePopulated = nicknameInput.checkValidity();
            nicknameInput.reportValidity();
            if (this._formEntries.has(nicknameInput.value)) {
                if (!this.isEditing) {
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
                if (
                    response.followUps !== null &&
                    response.followUps !== undefined
                ) {
                    // Follow ups stay stacked with their controlling question
                    response.followUps.forEach((currentFollowUp) => {
                        // if (currentFollowUp.answer !== null || currentFollowUp.formEntries !== null) {
                        answeredFormQuestions.push(currentFollowUp);
                        // }
                        if (
                            currentFollowUp.followUps !== null &&
                            currentFollowUp.followUps !== undefined
                        ) {
                            //If there are more than 2 levels of follow ups, we will need a recursive function for this
                            currentFollowUp.forEach((followUp) => {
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
        // Store in both form entries (for quote) and manually added data (for persistence)
        const formData = JSON.parse(JSON.stringify(answeredFormQuestions));
        this._formEntries.set(nicknameInput.value, formData);
        this._manuallyAddedData.set(nicknameInput.value, formData);
        if (!overwritting) {
            let name = this.selectedDisplayName
                ? this.selectedDisplayName
                : nicknameInput.value;
            if (answeredFormQuestions[0]?.category === 'SAGE_DRIVER') {
                const firstName = answeredFormQuestions.find(
                    (qn) => qn.label === 'First Name'
                )?.answer;
                const lastName = answeredFormQuestions.find(
                    (qn) => qn.label === 'Last Name'
                )?.answer;

                if (firstName && lastName) {
                    name = `${lastName}, ${firstName}`;
                }
                this._makeCard(nicknameInput.value, name, name, '', false, true);
            } else {
                let vin = '';
                const make = answeredFormQuestions.find(
                    (qn) => qn.label === 'Make'
                )?.answer;
                const model = answeredFormQuestions.find(
                    (qn) => qn.label === 'Model'
                )?.answer;
                const foundVin = answeredFormQuestions.find(
                    (qn) => qn.label === 'Vehicle Identification Number (VIN)'
                )?.answer;

                if (make && model) {
                    name = `${make} ${model}`;
                } else if (foundVin) {
                    name = foundVin;
                }


                if (foundVin) {
                    vin = foundVin;
                }
                this._makeCard(nicknameInput.value, name, nicknameInput.value, vin, false, true);
            }
            this._showEntryAddedToast(name);
        } else {
            let label = this.selectedDisplayName;
            let vin = '';

            // build the label for the card to display
            if (answeredFormQuestions[0]?.category === 'SAGE_DRIVER') {
                const firstName = answeredFormQuestions.find(
                    (qn) => qn.label === 'First Name'
                )?.answer;
                const lastName = answeredFormQuestions.find(
                    (qn) => qn.label === 'Last Name'
                )?.answer;

                if (firstName && lastName) {
                    label = `${lastName}, ${firstName}`;
                }
            } else if (answeredFormQuestions[0]?.category === 'SAGE_VEHICLE') {
                const make = answeredFormQuestions.find(
                    (qn) => qn.label === 'Make'
                )?.answer;
                const model = answeredFormQuestions.find(
                    (qn) => qn.label === 'Model'
                )?.answer;
                const foundVin = answeredFormQuestions.find(
                    (qn) => qn.label === 'Vehicle Identification Number (VIN)'
                )?.answer;

                if (make && model) {
                    label = `${make} ${model}`;
                }

                if (foundVin) {
                    vin = foundVin;
                }
            }

            let id = this._assetSelected !== undefined ? this._assetSelected : nicknameInput.value;
            // Update both data stores for overwriting case
            this._formEntries.set(id, formData);
            this._manuallyAddedData.set(id, formData);
            this._updateCard(id, label, vin, true);
        }
        this.closeForm();
        if (event && event.target) {
            event.target;
        }
    }

    getChoicesForNextQuestion(event) {
        //assign is used to creat a copy of the question passed by the event
        let controllingQuestion = Object.assign({}, event.detail);
        if (!controllingQuestion.childQuestionId) {
            return;
        }
        const questions = [...this.template.querySelectorAll('.quoteQuestion')];
        let allQuestions = this._getDependentQuestionMap(questions); // Need a map so we dont have to do recursion
        let moreDependents = false;
        let trackingQuestion = controllingQuestion;
        var answeredDependents = [];
        //Going up the stack and gathering parent questions and their data
        do {
            if (trackingQuestion.answer) {
                answeredDependents.push(trackingQuestion);
                if (trackingQuestion.parentQuestionId) {
                    //If it has a parent get their information
                    trackingQuestion = allQuestions.get(
                        trackingQuestion.parentQuestionId
                    );
                    moreDependents = true;
                } else {
                    moreDependents = false;
                }
            } else {
                moreDependents = false;
            }
        } while (moreDependents);
        const payload = {
            quoteRequestId: this.quoteRequestId,
            questionToGetChoicesFor: controllingQuestion.childQuestionId,
            answeredQuestions: answeredDependents,
        };
        getChoicesForDependentQuestion(payload)
            .then((data) => {
                if (
                    data.length == 0 &&
                    controllingQuestion.questionId === 'SAGE_PLAUTO_00002'
                ) {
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
                for (let input of [...questions]) {
                    let inputQuestion = Object.assign({}, input.question);
                    if (
                        inputQuestion.questionId ===
                        controllingQuestion.childQuestionId
                    ) {
                        input.passedInChoices = choices;
                        break;
                    }
                }
            })
            .catch((error) => {
                console.log('error occured while fetching choices for dependent question', error);
                this._showError(error);
            });
    }

    /**
     * Handle the event fired when the user clicks the edit button on a quote form entry pill.
     * Retrieves the selected form questions from the _formEntries Map and configures them using configureQuestion.
     * Sets the modalQuestionList to the configured questions and shows the modal with the prefillFollowUps flag set to true.
     * @param {Event} event - The event fired when the user clicks the edit button.
     */
    async handleEditEntry(event) {
        try {
            const entryToEdit = event.target.dataset.assetId;
            if (this._formEntries.has(entryToEdit)) {
                await this._showEditModal(entryToEdit);
            } else {
                console.warn('Entry not found in form entries for assetId:', entryToEdit);
            }
        } catch (error) {
            console.error('Error in handleEditEntry:', error);
            this._showError(error);
        }
    }

    handleAssetChanged(event) {
        this._assetSelected = event.target.value;
    }

    _validateQuestions(questionInputs) {
        let validForm = true;
        if (questionInputs.length) {
            validForm = questionInputs.reduce((allValid, question) => {
                return allValid && question.validity;
            }, true);
            if (!validForm) {
                for (const question of [...questionInputs]) {
                    question.report();
                }
                return false;
            }
        }
        return true;
    }

    _getDependentQuestionMap(questions) {
        let allQuestions = new Map();
        questions.forEach((q) => {
            let dependentQuestion = Object.assign({}, q.question); //assign used to create a copy of question
            allQuestions.set(dependentQuestion.questionId, dependentQuestion);
        });
        return allQuestions;
    }

    _initEntries(question) {
        this.cardItems = []; //init the card items to combat page caching.
        let entriesQuestion;
        //selected question is not set from anywhere so I think this will always be true false.
        if (!!this.selectedQuestion && !!this.selectedQuestion.followUps) {
            entriesQuestion = this.selectedQuestion.followUps.find(
                (followupQuestion) =>
                    followupQuestion.questionId === question.questionId
            );
        }

        if (question.formEntryMap != null) {
            this._formEntries = new Map();
            this._manuallyAddedData = new Map();
            
            Object.entries(question.formEntryMap).forEach(([key, value]) => {
                // Check if any item in the list has a validation error
                const hasError = value.some(
                    (item) =>
                        item.validationFailedMessage &&
                        item.validationFailedMessage.trim() !== ''
                );
                // debug here to check the values and inputs being placed in the cardItems, Also, look if the card items already exists
                // Create card with error state based on validation
                this._makeCard(key, key, key, '', hasError);

                // Deep clone the entire value list and store in both maps
                const clonedValue = JSON.parse(JSON.stringify(value));
                this._formEntries.set(key, clonedValue);
                this._manuallyAddedData.set(key, clonedValue);
            });
            return;
        }

        // todo babu
        fetchSavedAssetQuestions({
            questionRequestWrapper: {
                quoteRequestId: this.quoteRequestId,
                assetType: this.selectedAssetType.assetType,
                questionCategory: question.category,
                selectedAssetId: this._assetSelected,
                questions: [...this._initialQuestionList],
                formEntries: entriesQuestion
                    ? entriesQuestion.formEntries
                    : undefined,
            },
        })
            .then((data) => {
                if (data) {
                    for (let questionWrapper of data) {
                        let label = questionWrapper.displayName;
                        let vin = '';
                        let cardKey = questionWrapper.nickname;

                        // build the label for the card to display
                        let questions = questionWrapper.questions;
                        if (questions[0]?.category === 'SAGE_DRIVER') {
                            const firstName = questions.find(
                                (qn) => qn.label === 'First Name'
                            )?.answer;
                            const lastName = questions.find(
                                (qn) => qn.label === 'Last Name'
                            )?.answer;

                            if (firstName && lastName) {
                                label = `${lastName}, ${firstName} `;
                            }
                            cardKey = label;
                        } else if (questions[0]?.category === 'SAGE_VEHICLE') {
                            const make = questions.find(
                                (qn) => qn.label === 'Make'
                            )?.answer;
                            const model = questions.find(
                                (qn) => qn.label === 'Model'
                            )?.answer;
                            const foundVin = questions.find(
                                (qn) =>
                                    qn.label ===
                                    'Vehicle Identification Number (VIN)'
                            )?.answer;

                            if (make && model) {
                                label = `${make} ${model}`;
                            }

                            if (foundVin) {
                                vin = foundVin;
                            }
                        }
                        this._makeCard(
                            questionWrapper.nickname,
                            label,
                            cardKey,
                            vin,
                            false,
                            true
                        );
                        if (!this._formEntries.get(questionWrapper.nickname)) {
                            // Store in both form entries and manually added data
                            this._formEntries.set(
                                questionWrapper.nickname,
                                questionWrapper.questions
                            );
                            this._manuallyAddedData.set(
                                questionWrapper.nickname,
                                questionWrapper.questions
                            );
                        }
                    }
                }
            })
            .finally(() => {
                this._getAssetsByType();
            });
    }

    get isVehicle() {
        return this.selectedAssetType?.assetType === 'Vehicle';
    }

    get isVehicleOrDriver() {
        return (
            this.selectedAssetType?.assetType === 'Driver' ||
            this.selectedAssetType?.assetType === 'Vehicle'
        );
    }

    // Get the assets and put the data in the cardItems
    _getAssetsByType() {
        getAllAssetsByType({
            quoteRequestId: this.quoteRequestId,
            assetType: this.selectedAssetType.assetType,
        })
            .then((assets) => {
                this.fetchedAssets = assets;
                this.fetchedAssets.forEach((asset) => {
                    if (this.cardItems.some((card) => card.id === asset.Id)) {
                        return;
                    }
                    if (this.selectedAssetType?.assetType === 'Vehicle') {
                        let label = '';
                        let make = asset.Make__c;
                        let model = asset.Model__c;
                        if (make && model) {
                            label = make + ' ' + model;
                        }
                        if (label === '') {
                            label = asset.VIN__c;
                        }
                        this._makeCard(asset.Id, label, asset.Id, asset.VIN__c);
                    } else if (this.selectedAssetType?.assetType === 'Driver') {
                        let name =
                            asset.Last_Name__c + ', ' + asset.First_Name__c;
                        this._makeCard(asset.Name, name, name, ''); 
                    }
                });
            })
            .catch((error) => {
                console.error('Error fetching assets:', error);
                this._showError(error);
            });
    }

    // make card of asset to display
    _makeCard(
        assetId,
        label,
        cardKey,
        additionalInfo,
        hasError = false,
        selected = false,
    ) {
        if (!cardKey || typeof cardKey !== 'string') {
            console.error('Invalid cardKey in _makeCard:', cardKey);
            return;
        }
        
        const key = cardKey.trim().toUpperCase().replace(/\s+/g, '');
        const exists = this.cardItems.some((card) => card.cardKey === key);
        
        if (exists) {
            return;
        }

        label = this.cleanseDisplayName(label);

        let card = {
            label: label,
            name: label,
            id: assetId,
            vin: additionalInfo,
            hasError: hasError,
            selected: selected,
            cardKey: key,
        };

        this.cardItems.push(card);
        this.showPillContainer = true;
    }

    // update the card item with the new label and additional info
    _updateCard(assetId, label, additionalInfo, toggleChecked) {
        const index = this.cardItems.findIndex((obj) => obj.id === assetId);
        if (index > -1) {
            const updatedCard = { ...this.cardItems[index] };

            if (label !== '') updatedCard.label = label;
            if (label !== '') updatedCard.name = label;
            if (additionalInfo !== '') updatedCard.vin = additionalInfo;
            if (toggleChecked !== undefined) updatedCard.selected = toggleChecked;

            this.cardItems[index] = updatedCard;
        }
    }

    // reset the hasError flag to false for the card item
    _resetHasErrorToFalseForCardItem(cardId) {
        const index = this.cardItems.findIndex((obj) => obj.id === cardId);

        if (index > -1) {
            let cardItem = this.cardItems[index];
            cardItem.hasError = false;
            this.cardItems[index] = { ...cardItem };
        }
    }

    _answerPopulated(question) {
        return question.answer !== null && question.answer !== undefined;
    }

    _showError(error) {
        const reducedError = reduceErrors(error);
        this.dispatchEvent(
            new ShowToastEvent({
                title: ERROR_TITLE,
                message: Array.isArray(reducedError)
                    ? reducedError[0]
                    : reducedError,
                variant: 'error',
                mode: 'sticky',
                duration: 3000, //3 seconds
            })
        );
    }

    _showInvalidVINMessage() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: INVALID_VIN_TITLE,
                message: INVALID_VIN_MESSAGE,
                variant: 'warning',
                mode: 'dismissable',
                duration: 3000, //3 seconds
            })
        );
    }

    _showInvalidFormError() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Form Invalid',
                message:
                    'Please review error messages and required fields below.',
                variant: 'warning',
                mode: 'dismissable',
                duration: 3000, //3 seconds
            })
        );
    }

    _showOverwriteAlert(nickname) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: OVERWRITE_TITLE,
                message: `Warning, this nickname is already in use. The data for ${nickname} will be overwriten.`,
                variant: 'warning',
                mode: 'dismissable',
                duration: 3000, //3 seconds
            })
        );
    }

    _showEntryAddedToast(nickname) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: `${nickname} entry added.`,
                variant: 'success',
                mode: 'dismissable',
                duration: 3000, //3 seconds
            })
        );
    }

    // show toast for lookup success or failure and message
    _showLookupToast(success, message) {
        if (success) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: message,
                    variant: 'success',
                    mode: 'dismissable',
                    duration: 3000,
                })
            );
        } else {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Lookup Failed',
                    message: message,
                    variant: 'error',
                    mode: 'dismissable',
                    duration: 3000,
                })
            );
        }
    }

    _showSubformNotice() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: NOTICE_TITLE,
                message: 'Launching sub-forms may take a few seconds to load.',
                variant: 'info',
                mode: 'dismissable',
                duration: 3000, //3 seconds
            })
        );
    }

    // Handle asset toggle
    async handleAssetToggle(event) {
        const assetId = event.target.dataset.assetId;
        const isChecked = event.target.checked;

        const index = this.cardItems.findIndex((obj) => obj.id === assetId);
        if (index === -1) {
            return;
        }
        
        // Update UI state
        const card = { ...this.cardItems[index], selected: isChecked };
        this.cardItems[index] = card;

        if (isChecked) {
            // Asset is being selected - add to form entries if not already there
            if (!this._formEntries.has(assetId)) {
                await this._loadAssetData(assetId);
            } else {
                // Asset already has data - show edit modal
                await this._showEditModal(assetId);
            }
        } else {
            // Asset is being unselected - remove from form entries but keep in manually added data
            this._formEntries.delete(assetId);
            this._assetSelected = undefined;
        }
    }

    // Load asset data (for fetched assets or restore manually added data)
    async _loadAssetData(assetId) {
        this._assetSelected = assetId;
        
        // First check if we have manually added data for this asset
        if (this._manuallyAddedData.has(assetId)) {
            this._formEntries.set(assetId, this._manuallyAddedData.get(assetId));
            await this._showEditModal(assetId);
            return;
        }
        
        // Check if this is a fetched asset
        // For Vehicles, card uses asset.Id; for Drivers, card uses asset.Name
        // So we need to check both Id and Name fields to find the matching asset
        const matchedAsset = this.fetchedAssets?.find(a => a.Id === assetId || a.Name === assetId);
        
        if (matchedAsset) {
            // Using the actual Salesforce Id for the API call
            const salesforceId = matchedAsset.Id;
            populateQuestionsWithAsset({
                quoteRequestId: this.quoteRequestId,
                assetId: salesforceId,
                questions: [...this._initialQuestionList],
            })
                .then((data) => {
                    if (data) {
                        this.selectedNickname = data.nickname;
                        this.selectedDisplayName = data.displayName;
                        for (let populatedQuestion of data.questions) {
                            configureQuestion(populatedQuestion);
                        }
                        this.modalQuestionList = data.questions;
                        this.prefillFollowUps = true;
                        this.formButtonLabel = 'Create Entry';
                        this.isEditing = false;
                        
                        // Add to form entries after successful load
                        this._formEntries.set(assetId, data.questions);
                        this._modal.show();
                    }
                })
                .catch((error) => {
                    console.error('Error loading asset data:', error);
                    this._showError(error);
                });
        } else {
            console.error('Asset not found in fetchedAssets. Asset ID:', assetId, 'Type:', this.selectedAssetType?.assetType);
        }
    }

    // Show edit modal for existing asset data
    async _showEditModal(assetId) {
        this._assetSelected = assetId;
        this.selectedNickname = assetId;
        let configuredList = [];
        this.selectedFormQuestions = this._formEntries.get(assetId);
        this._resetHasErrorToFalseForCardItem(assetId);

        for (let q of [...this.selectedFormQuestions]) {
            if (
                this._initialQuestionList.some(
                    (obj) => obj.questionId === q.questionId
                )
            ) {
                configureQuestion(q);
                configuredList.push(q);
            }
        }

        this.modalQuestionList = configuredList.sort(
            (a, b) => a.questionDisplayOrder - b.questionDisplayOrder
        );
        this.prefillFollowUps = true;
        this.formButtonLabel = 'Edit Entry';
        this.isEditing = true;
        
        this._modal.show();
    }


    handleLookupAsset() {
        this.isLoading = true;
        if (this.lookupEnabled && this._policyId) {
            this._lookupDetails(this._policyId);
        } else {
            getPolicyIdByQuoteRequestId({ quoteRequestId: this.quoteRequestId })
                .then((data) => {
                    if (data && data.lookupStatus === 'NO' && data.policyId) {
                        this._lookupDetails(data.policyId);
                    }
                })
                .catch((error) => {
                    console.log('error occured while fetching policy id', error);
                    this._showLookupToast(false, 'Failed to lookup');
                });
        }
    }

    // lookup details using the Fenris Lookup service
    _lookupDetails(policyId) {
        lookupDetails({ policyId: policyId })
            .then((isLookupSuccess) => {
                if (isLookupSuccess) {
                    this._getAssetsByType();
                    this._showLookupToast(
                        true,
                        'Lookup Completed Successfully'
                    );
                } else {
                    this._showLookupToast(true, 'No data found on Lookup');
                }
            })
            .catch((error) => {
                console.log('error occured while fetching lookup details', error);
                this._showLookupToast(false, 'Failed to lookup');
            })
            .finally(() => {
                this.lookupEnabled = false;
                this.isLoading = false;
            });
    }

    cleanseDisplayName(displayName) {
        if (!displayName || typeof displayName !== 'string') {
            return displayName || '';
        }
        
        let cleanedName = displayName;

        // Remove "VIN:" if it appears anywhere in the string
        cleanedName = cleanedName.replace(/VIN:\s*/i, '').trim();

        // Remove a 4-digit year if it appears anywhere in the string
        cleanedName = cleanedName.replace(/\b\d{4},\s*/g, '').trim();

        // Remove extra spaces after removal
        cleanedName = cleanedName.replace(/\s{2,}/g, ' '); 

        return cleanedName;
    }


}