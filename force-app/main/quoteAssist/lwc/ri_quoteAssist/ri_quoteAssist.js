import { LightningElement, api, track, wire } from "lwc";
import { CloseActionScreenEvent } from "lightning/actions";
import { getRecord } from "lightning/uiRecordApi";
import { CurrentPageReference } from "lightning/navigation";
import { NavigationMixin } from "lightning/navigation";
import processQuoteAssist from "@salesforce/apex/RI_QuoteAssistController.processQuoteAssist";
import NAME_FIELD from '@salesforce/schema/Account.Name';

export default class QuoteAssist extends NavigationMixin(LightningElement) {
	// ========================================
	// PUBLIC PROPERTIES
	// ========================================
	@api recordId;

	// ========================================
	// TRACKED PROPERTIES
	// ========================================
	@track isModalOpen = false;
	@track isQuickAction = false;
	@track isSaving = false;
	@track isLoading = false;
	@track policyName = "";

	// Form data
	@track selectedQuoteSpecialist = "";
	@track selectedSupportType = "";
	@track selectedIssuingCarriers = [];
	@track additionalInfo = "";
	@track carrierRecordId = null;

	// Document uploader properties
	@track showUploadButton = false;
	@track showDocumentType = true;
	@track showFileNotes = true;
	@track isMultiple = true;
	@track isUploadRequired = false;
	@track showUploadedDocuments = false;
	@track taskId = '';

	// Message handling
	@track showError = false;
	@track showSuccess = false;
	@track errorMessage = "";
	@track successMessage = "";

	// Overlay
	@track showOverlay = false;

	// Validation
	@track validationErrors = {};

	// ========================================
	// CONSTANTS & CONFIGURATION
	// ========================================
	supportTypeOptions = [
		{ label: "Quote Only", value: "Quote Only" },
		{ label: "Quote & Bind", value: "Quote & Bind" }
	];

	// ========================================
	// WIRE SERVICES
	// ========================================
	@wire(CurrentPageReference)
	setRecordIdFromQuickAction({ state }) {
		if (state?.recordId) {
			this.recordId = state.recordId;
			this.isQuickAction = true;
			this.isModalOpen = true;
		}
	}

	@wire(getRecord, {
		recordId: "$recordId",
		fields: ["VRNA__Policy__c.Name"]
	})
	wiredPolicy({ error, data }) {
		if (data) {
			this.policyName = data.fields.Name.value;
		} else if (error) {
			this.displayError(error.body.message);
		}
	}

	@wire(getRecord, {
		recordId: '$carrierRecordId',
		fields: [NAME_FIELD]
	})
	wiredCarrier({ error, data }) {
		if (data) {
			this.addCarrierToSelection(data.fields.Name.value, this.carrierRecordId);
			this.carrierRecordId = null;
			this.clearRecordPicker();
		} else if (error) {
			this.displayError('Error fetching carrier information. Please try again.');
			this.carrierRecordId = null;
			this.clearRecordPicker();
		}
	}

	// ========================================
	// GETTERS
	// ========================================
	get isVisible() {
		return this.policyName;
	}

	get issuingCarrierFilter() {
		return {
			criteria: [
				{
					fieldPath: 'RecordType.DeveloperName',
					operator: 'eq',
					value: 'Carrier_Broker_Billing_Company'
				},
				{
					fieldPath: 'VRNA__Issuing_Carrier__c',
					operator: 'eq',
					value: true
				}
			]
		};
	}

	// Validation getters
	get hasQuoteSpecialistError() {
		return !!this.validationErrors.quoteSpecialist;
	}

	get hasSupportTypeError() {
		return !!this.validationErrors.supportType;
	}

	get quoteSpecialistError() {
		return this.validationErrors.quoteSpecialist || '';
	}

	get supportTypeError() {
		return this.validationErrors.supportType || '';
	}

	get quoteSpecialistFieldClass() {
		return this.hasQuoteSpecialistError ? 'slds-has-error' : '';
	}

	// ========================================
	// PUBLIC METHODS
	// ========================================
	@api
	openModal() {
		this.isModalOpen = true;
		this.clearMessages();
		this.clearValidationErrors();
	}

	// ========================================
	// EVENT HANDLERS
	// ========================================
	closeModal() {
		this.isModalOpen = false;
		this.clearMessages();
		this.clearValidationErrors();

		if (this.isQuickAction) {
			this.dispatchEvent(new CloseActionScreenEvent());
		}

		this.dispatchEvent(new CustomEvent('close', {
			bubbles: true,
			composed: true
		}));
	}

	handleSpecialistChange(event) {
		// Handle both array and single value cases
		const value = event.detail.value;
		if (Array.isArray(value)) {
			this.selectedQuoteSpecialist = value.length > 0 ? value[0] : '';
		} else {
			this.selectedQuoteSpecialist = value;
		}
		this.clearFieldValidation('quoteSpecialist');
	}

	handleSupportTypeChange(event) {
		this.selectedSupportType = event.detail.value;
		this.clearFieldValidation('supportType');
	}

	handleIssuingCarrierChange(event) {
		this.carrierRecordId = event.detail.recordId;
	}

	handleRemoveIssuingCarrier(event) {
		const carrierId = event.detail.item.name;
		this.selectedIssuingCarriers = this.selectedIssuingCarriers.filter(
			carrier => carrier.name !== carrierId
		);
	}

	handleAdditionalInfoChange(event) {
		this.additionalInfo = event.target.value;
	}

	handleFormSubmit(event) {
		// Prevent the default form submission since we handle it manually
		event.preventDefault();
		this.isLoading = true;
	}

	handleFormLoad(event) {
		this.isLoading = false;
		try {
			const records = event?.detail?.records;
			const recordData = records ? records[this.recordId] : null;
			const quoteSpecialist = recordData?.fields?.Quote_Specialist__c?.value;
			if (quoteSpecialist) {
				this.selectedQuoteSpecialist = quoteSpecialist;
				this.clearFieldValidation('quoteSpecialist');
			}
		} catch (e) {
			// no-op
		}
	}

	handleFormSuccess(event) {
		this.selectedQuoteSpecialist = event.detail.fields.Quote_Specialist__c?.value || this.selectedQuoteSpecialist;
		this.isLoading = false;
	}

	async handleSave() {
		if (!this.validateForm()) {
			return;
		}

		this.isSaving = true;
		this.showOverlay = true;
		this.clearMessages();

		try {
			const carriersRequested = this.selectedIssuingCarriers.map(carrier => carrier.label).join('\n');

			// Get the correct quote specialist value
			const quoteSpecialistId = Array.isArray(this.selectedQuoteSpecialist)
				? (this.selectedQuoteSpecialist.length > 0 ? this.selectedQuoteSpecialist[0] : '')
				: this.selectedQuoteSpecialist;

			const response = await processQuoteAssist({
				policyId: this.recordId,
				quoteSpecialistId: quoteSpecialistId,
				supportType: this.selectedSupportType,
				carriersRequested: carriersRequested,
				additionalInfo: this.additionalInfo
			});

			// Handle the response based on the business logic
			await this.handleQuoteAssistResponse(response);

		} catch (error) {
			this.handleSaveError(error);
		} finally {
			this.isSaving = false;
			this.showOverlay = false;
		}
	}

	/**
	 * @description Handles the Quote Assist response based on business logic
	 * @param response The response from the Apex controller
	 */
	async handleQuoteAssistResponse(response) {
		// Handle warning case (Written Policy + Written Superseding)
		if (response.redirectType === 'warning') {
			this.displayError(response.warningMessage);
			// Redirect to superseding policy after showing warning
			setTimeout(() => {
				this.navigateToRecord(response.redirectRecordId);
			}, 3000);
			return;
		}

		// Handle task creation cases
		if (response.taskId) {
			this.taskId = response.taskId;

			// Upload documents using the child component
			const documentUploader = this.template.querySelector('c-ri_document-uploader');

			if (documentUploader) {
				// Set the recordId to the taskId before uploading
				documentUploader.recordId = this.taskId;

				try {
					await documentUploader.uploadAllFiles();
				} catch (uploadError) {
					console.error('Document upload failed:', uploadError);
					// Don't fail the entire process if document upload fails
					this.displayError(`Document upload failed: ${uploadError.message}`);
				}
			} else {
				console.warn('No document uploader found');
			}

			// Show success message
			let successMessage = "Quote Assist request created successfully!";

			// Add specific messages based on redirect type
			if (response.redirectType === 'superseding') {
				successMessage += " Redirecting to the superseding policy...";
			} else if (response.redirectType === 'shell') {
				successMessage += " A renewal shell has been created. Redirecting...";
			} else if (response.redirectType === 'same') {
				successMessage += " The current policy has been refreshed.";
			}

			this.displaySuccess(successMessage);

			// Dispatch completion event
			this.dispatchEvent(new CustomEvent('quoteassistcompleted', {
				detail: {
					recordId: this.recordId,
					taskId: this.taskId,
					redirectRecordId: response.redirectRecordId,
					redirectType: response.redirectType
				},
				bubbles: true,
				composed: true
			}));

			// Handle redirects
			if (response.shouldRedirect) {
				setTimeout(() => {
					this.navigateToRecord(response.redirectRecordId);
				}, 1500);
			} else {
				// Close modal after showing success message
				setTimeout(() => {
					this.closeModal();
				}, 1500);
			}
		}
	}

	/**
	 * @description Navigates to a specific record
	 * @param recordId The record ID to navigate to
	 */
	navigateToRecord(recordId) {
		this[NavigationMixin.Navigate]({
			type: 'standard__recordPage',
			attributes: {
				recordId: recordId,
				actionName: 'view'
			}
		});
	}

	// ========================================
	// VALIDATION METHODS
	// ========================================
	validateForm() {
		this.clearMessages();
		this.clearValidationErrors();

		const errors = {};

		// Handle case where selectedQuoteSpecialist might be an array
		const quoteSpecialistValue = Array.isArray(this.selectedQuoteSpecialist)
			? (this.selectedQuoteSpecialist.length > 0 ? this.selectedQuoteSpecialist[0] : '')
			: this.selectedQuoteSpecialist;

		if (!quoteSpecialistValue?.trim()) {
			errors.quoteSpecialist = 'Quote Specialist is required.';
		}

		if (!this.selectedSupportType?.trim()) {
			errors.supportType = 'Support Type is required.';
		}

		this.validationErrors = errors;
		return Object.keys(errors).length === 0;
	}

	clearFieldValidation(fieldName) {
		if (this.validationErrors[fieldName]) {
			const updatedErrors = { ...this.validationErrors };
			delete updatedErrors[fieldName];
			this.validationErrors = updatedErrors;
		}
	}

	clearValidationErrors() {
		this.validationErrors = {};
	}

	// ========================================
	// UTILITY METHODS
	// ========================================
	addCarrierToSelection(recordName, recordId) {
		const isAlreadySelected = this.selectedIssuingCarriers.some(carrier => carrier.name === recordId);

		if (!isAlreadySelected) {
			this.selectedIssuingCarriers = [...this.selectedIssuingCarriers, {
				label: recordName,
				name: recordId
			}];
		}
	}

	clearRecordPicker() {
		setTimeout(() => {
			const recordPickers = this.template.querySelectorAll('lightning-record-picker');
			recordPickers.forEach(picker => {
				if (picker?.clearSelection) {
					picker.clearSelection();
				}
			});
		}, 0);
	}

	clearForm() {
		this.selectedQuoteSpecialist = "";
		this.selectedSupportType = "";
		this.selectedIssuingCarriers = [];
		this.additionalInfo = "";
		this.errorMessage = "";
		this.clearMessages();
		this.clearValidationErrors();
	}

	// ========================================
	// MESSAGE HANDLING
	// ========================================
	displayError(message) {
		this.errorMessage = message;
		this.showError = true;
		this.showSuccess = false;
		this.successMessage = '';
	}

	displaySuccess(message) {
		this.successMessage = message;
		this.showSuccess = true;
		this.showError = false;
		this.errorMessage = '';
	}

	clearError() {
		this.showError = false;
		this.errorMessage = '';
	}

	clearSuccess() {
		this.showSuccess = false;
		this.successMessage = '';
	}

	clearMessages() {
		this.clearError();
		this.clearSuccess();
	}

	handleSaveError(error) {
		console.error('Save error occurred:', error);
		const errorMessage = this.extractErrorMessage(error);
		this.displayError(errorMessage);
	}

	extractErrorMessage(error) {
		return error.body?.message || error.message || 'Failed to create Quote Assist request. Please try again.';
	}
}
