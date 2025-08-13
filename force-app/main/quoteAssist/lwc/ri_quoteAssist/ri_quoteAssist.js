import { LightningElement, api, track, wire } from "lwc";
import { CloseActionScreenEvent } from "lightning/actions";
import { getRecord } from "lightning/uiRecordApi";
import { CurrentPageReference } from "lightning/navigation";
import processQuoteAssist from "@salesforce/apex/RI_QuoteAssistController.processQuoteAssist";
import NAME_FIELD from '@salesforce/schema/Account.Name';

export default class QuoteAssist extends LightningElement {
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
	@track uploadedFiles = [];
	@track carrierRecordId = null;
	@track taskRecordId = null; // For file uploads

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

	acceptedFormats = ['.pdf', '.png', '.jpg', '.jpeg', '.doc', '.docx'];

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

	handleUploadFinished(event) {
		const uploadedFiles = event.detail.files.map(file => ({
			...file,
			iconName: this.getFileIcon(file.name)
		}));

		this.uploadedFiles = [...this.uploadedFiles, ...uploadedFiles];
	}

	handleRemoveFile(event) {
		const fileIndex = parseInt(event.currentTarget.dataset.fileIndex, 10);
		this.uploadedFiles = this.uploadedFiles.filter((_, index) => index !== fileIndex);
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

	handleSave() {
		if (!this.validateForm()) {
			return;
		}

		this.isSaving = true;
		this.showOverlay = true;
		this.clearMessages();

		const carriersRequested = this.selectedIssuingCarriers.map(carrier => carrier.label).join('\n');

		// Prepare file data for Apex
		const fileDataJson = this.uploadedFiles.length > 0
			? JSON.stringify(this.uploadedFiles.map(file => file.documentId))
			: '';

		// Get the correct quote specialist value
		const quoteSpecialistId = Array.isArray(this.selectedQuoteSpecialist)
			? (this.selectedQuoteSpecialist.length > 0 ? this.selectedQuoteSpecialist[0] : '')
			: this.selectedQuoteSpecialist;

		processQuoteAssist({
			policyId: this.recordId,
			quoteSpecialistId: quoteSpecialistId,
			supportType: this.selectedSupportType,
			carriersRequested: carriersRequested,
			additionalInfo: this.additionalInfo,
			fileDataJson: fileDataJson
		})
			.then((taskId) => {
				this.displaySuccess("Quote Assist request created successfully!");
				this.dispatchEvent(new CustomEvent('quoteassistcompleted', {
					detail: { recordId: this.recordId, taskId: taskId },
					bubbles: true,
					composed: true
				}));

				// Close modal after showing success message for longer duration
				setTimeout(() => {
					this.closeModal();
				}, 1500);
			})
			.catch((error) => {
				this.handleSaveError(error);
			})
			.finally(() => {
				this.isSaving = false;
				this.showOverlay = false;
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

	getFileIcon(fileName) {
		const extension = fileName.split('.').pop().toLowerCase();
		const iconMap = {
			'pdf': 'doctype:pdf',
			'doc': 'doctype:word',
			'docx': 'doctype:word',
			'jpg': 'doctype:image',
			'jpeg': 'doctype:image',
			'png': 'doctype:image'
		};

		return iconMap[extension] || 'doctype:unknown';
	}

	clearForm() {
		this.selectedQuoteSpecialist = "";
		this.selectedSupportType = "";
		this.selectedIssuingCarriers = [];
		this.additionalInfo = "";
		this.uploadedFiles = [];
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
