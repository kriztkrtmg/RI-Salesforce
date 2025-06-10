import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
//Custom events
import getChoicesForDependentQuestion from '@salesforce/apex/RI_QuotingQuestionHelper.getChoicesForQuestionWithAnswers';
import populateQuestionsWithAsset from '@salesforce/apex/RI_QuotingQuestionHelper.populateQuestionsWithAsset';
import fetchSavedAssetQuestions from '@salesforce/apex/RI_QuotingQuestionHelper.fetchSavedAssetQuestions';
import clearActiveAsset from '@salesforce/apex/RI_QuoteRequestHelper.clearActiveAsset';
import getAssetsByType from '@salesforce/apex/RI_QuotingPicklistController.getAssetsByType';
import { reduceErrors } from 'c/baseUtils';
import { configureQuestion } from 'c/quoteQuestionUtils';
import getAllAssetsByType from '@salesforce/apex/RI_QuotingPicklistController.getAllAssetsByType';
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
        "Please select the drivers you'd like to include in your quote.",
    lookupButtonLabel: 'Lookup Driver',
};
const VEHICLE_ASSET_TYPE = {
    ddPlaceholder: 'Select Vehicle',
    addButtonLabel: '+ Add Vehicle',
    ddLabel: 'Account Vehicles',
    iconName: 'custom:custom31',
    assetType: 'Vehicle',
    selectionHeader:
        "Please select the vehicles you'd like to include in your quote.",
    lookupButtonLabel: 'Lookup Vehicle',
};
const ACCIDENT_VIOLATION_ASSET_TYPE = {
    addButtonLabel: 'Add Violation',
    assetType: 'Accident_Violation',
};
export default class QuoteQuestionForm extends LightningElement {
    @track
    isLookupDisabled = false;
    @track
    cardItems = [];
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
    _formEntries = new Map();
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

    @track
    fetchedAssets;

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

    @api
    set question(value) {
        if (this._question !== value) {
            // checking if question is not already available.
            this._question = Object.assign({}, value); //assigning the question to our local variable.

            //Have to do this because there is no indicator when the questions come back what is supposed to be the base line set of questions
            //What??This is always true...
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
            } else if (this._question.questionId === 'SAGE_PLAUTO_00018') {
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
        // reset to initial value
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
        this._formEntries.set(
            nicknameInput.value,
            JSON.parse(JSON.stringify(answeredFormQuestions))
        );
        if (!overwritting) {
            let name = !!this.selectedDisplayName
                ? this.selectedDisplayName
                : nicknameInput.value;
            this._makeCard(nicknameInput.value, name, '', false);
            this._showEntryAddedToast(name);
        } else {
            var cardIndex = this.cardItems.findIndex(
                (obj) => obj.id === this._assetSelected
            );
            var selectedFormEntry = this._formEntries.get(this._assetSelected);
            if (
                selectedFormEntry.find(
                    (item) => item.category === 'SAGE_DRIVER'
                )
            ) {
                let name =
                    selectedFormEntry.find(
                        (item) => item.label === 'First Name'
                    ).answer +
                    ' ' +
                    selectedFormEntry.find((item) => item.label === 'Last Name')
                        .answer;
                if (name) {
                    let cardItem = this.cardItems[cardIndex];
                    cardItem.label = name;
                    cardItem.name = name;
                    this.cardItems[cardIndex] = { ...cardItem };
                }
            } else if (selectedFormEntry && cardIndex != -1) {
                let cardItem = this.cardItems[cardIndex];
                var updatedVinValue = selectedFormEntry.find(
                    (item) =>
                        item.label === 'Vehicle Identification Number (VIN)'
                ).answer;
                if (updatedVinValue) {
                    cardItem.vin = updatedVinValue;
                    this.cardItems[cardIndex] = { ...cardItem };
                }
            }
        }
        this.closeForm();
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
                this._showError(error);
            });
    }

    /**
     * Handle the event fired when the user clicks the edit button on a quote form entry pill.
     * Retrieves the selected form questions from the _formEntries Map and configures them using configureQuestion.
     * Sets the modalQuestionList to the configured questions and shows the modal with the prefillFollowUps flag set to true.
     * @param {Event} event - The event fired when the user clicks the edit button.
     */
    handleEditEntry(event) {
        try {
            const entryToEdit = event.target.dataset.assetId;
            this.selectedNickname = entryToEdit;
            this._assetSelected = entryToEdit;
            let configuredList = [];
            this.selectedFormQuestions = this._formEntries.get(entryToEdit);
            this._resetHasErrorToFalseForCardItem(entryToEdit);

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
        } catch (error) {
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
            this._formEntries = new Map(
                Object.entries(question.formEntryMap).map(([key, value]) => {
                    // Check if any item in the list has a validation error
                    const hasError = value.some(
                        (item) =>
                            item.validationFailedMessage &&
                            item.validationFailedMessage.trim() !== ''
                    );
                    // Create card with error state based on validation
                    this._makeCard(key, key, '', hasError);

                    // Deep clone the entire value list
                    return [key, JSON.parse(JSON.stringify(value))];
                })
            );
            return;
        }

        fetchSavedAssetQuestions({
            questionRequestWrapper: {
                quoteRequestId: this.quoteRequestId,
                assetType: this.selectedAssetType.assetType,
                questionCategory: question.category,
                selectedAssetId: this._assetSelected,
                questions: [...this._initialQuestionList],
                formEntries: !!entriesQuestion
                    ? entriesQuestion.formEntries
                    : undefined,
            },
        }).then((data) => {
            console.log('data returned by fetchSavedAssetQuestions', data);
            if (data && data.length > 0) {
                for (let questionWrapper of data) {
                    let label = questionWrapper.displayName;
                    let vin = '';

                    let questions = questionWrapper.questions;
                    if (questions[0]?.category === 'SAGE_DRIVER') {
                        const firstName = questions.find(
                            (qn) => qn.label === 'First Name'
                        )?.answer;
                        const lastName = questions.find(
                            (qn) => qn.label === 'Last Name'
                        )?.answer;

                        if (firstName && lastName) {
                            label = `${firstName} ${lastName}`;
                        }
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
                    this._makeCard(questionWrapper.nickname, label, vin, false);
                    this._formEntries.set(
                        questionWrapper.nickname,
                        questionWrapper.questions
                    ); // here this form entries should also be prefilled.
                }
            } else {
                this._getAssetsByType();
            }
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

    // Fetch all assets for particular quoteRequest
    _getAssetsByType() {
        getAllAssetsByType({
            quoteRequestId: this.quoteRequestId,
            assetType: this.selectedAssetType.assetType,
        })
            .then((assets) => {
                this.fetchedAssets = assets;
                this.cardItems = [];
                this.fetchedAssets.forEach((asset) => {
                    if (this.selectedAssetType?.assetType === 'Vehicle') {
                        let label = asset.Make__c + ' ' + asset.Model__c;
                        this._makeCard(asset.Id, label, asset.VIN__c);
                    } else if (this.selectedAssetType?.assetType === 'Driver') {
                        let name =
                            asset.First_Name__c +
                            ' ' +
                            asset.Middle_Name__c +
                            ' ' +
                            asset.Last_Name__c;
                        this._makeCard(asset.Id, name, '');
                    }
                    this._populateQuestionWithAsset(asset.Id);
                });
            })
            .catch((error) => {
                this._showError(error);
            });
    }

    _makeCard(
        assetId,
        label,
        additionalInfo,
        hasError = false,
        selected = true
    ) {
        let card = {
            label: label,
            name: label,
            id: assetId,
            vin: additionalInfo,
            hasError: hasError,
            selected: selected,
        };
        this.cardItems.push(card);
        this.showPillContainer = true;
    }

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
                message: `\"${nickname}\" entry added.`,
                variant: 'success',
                mode: 'dismissable',
                duration: 3000, //3 seconds
            })
        );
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
    handleAssetToggle(event) {
        const assetId = event.target.dataset.assetId;
        const isChecked = event.target.checked;

        const index = this.cardItems.findIndex((obj) => obj.id === assetId);
        if (index === -1) {
            return;
        }
        const card = { ...this.cardItems[index], selected: isChecked };
        this.cardItems[index] = card;

        if (!isChecked) {
            this._formEntries.delete(assetId);
        } else {
            this._populateQuestionWithAsset(assetId);
        }
    }

    handleLookupAsset() {
        getPolicyIdByQuoteRequestId({ quoteRequestId: this.quoteRequestId })
            .then((policyId) => {
                this._lookupDetails(policyId);
            })
            .catch((error) => {
                console.error('Error looking up policyId', error);
            });
    }

    _lookupDetails(policyId) {
        lookupDetails({ policyId: policyId }).then((isLookupSuccess) => {
            if (!isLookupSuccess) {
            }
        });
    }

    _populateQuestionWithAsset(assetId) {
        if (assetId !== null && assetId !== undefined) {
            populateQuestionsWithAsset({
                quoteRequestId: this.quoteRequestId,
                assetId: assetId,
                questions: [...this._initialQuestionList],
            })
                .then((data) => {
                    if (data && data.questions) {
                        for (let populatedQuestion of data.questions) {
                            configureQuestion(populatedQuestion);
                        }
                        this._formEntries.set(assetId, data.questions);
                        this.modalQuestionList = data.questions;
              this.prefillFollowUps = true;
                    }
                })
                .catch((error) => {
                    this._showError(error);
                });
        }
    }
}
