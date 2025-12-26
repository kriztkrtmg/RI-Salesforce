/**
 * @description       : Document Request Page component
 * @author            : Sumee
 * @group             : Document Management
 * @last modified on  : 11-10-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getGenCode from "@salesforce/apex/RI_VDocAPIService.getGenCode";
import createDocumentItemsFromGenCodes from "@salesforce/apex/RI_DocumentItemController.createDocumentItemsFromGenCodes";
import markAsRequested from "@salesforce/apex/RI_DocumentItemController.markAsRequested";
import { CloseActionScreenEvent } from "lightning/actions";

export default class DocumentRequestForm extends LightningElement {
	@api recordId; // Record ID passed from the record page
	@api parentType; // Parent type: 'Policy', 'Account', or 'Submission'
	@api
	get preselectedGenCodes() {
		return this._preselectedGenCodes || [];
	}
	set preselectedGenCodes(value) {
		this._preselectedGenCodes = Array.isArray(value) ? value : [];
		this.applyPreselection();
	}

	@track isModalOpen = false;
	@track documentTypeOptions = [];
	@track documentType = [];
	@track otherDocuments = "";
	@track errorMessage = "";
	@track isDcoumentSendDisabled = false;
	@track isLoading = false;

	@api documentItems = []; // Existing document items passed from parent
	@api
	get selectedRequestItemsByGenCode() {
		return this._selectedRequestItemsByGenCode || {};
	}
	set selectedRequestItemsByGenCode(value) {
		// Convert Map or object to plain object for LWC
		if (value instanceof Map) {
			this._selectedRequestItemsByGenCode = Object.fromEntries(value);
		} else {
			this._selectedRequestItemsByGenCode = value || {};
		}
	}
	_selectedRequestItemsByGenCode = {}; // Map of GenCode to {itemId, status}
	
	_preselectedGenCodes = [];

	get isVisible() {
		return true; // Always visible since we're using GenCode API
	}

	@wire(getGenCode)
	wiredDocumentTypeOptions(result) {
		const { error, data } = result;
		if (data && data.codes) {
			const codes = data.codes;
			this.documentTypeOptions = Object.keys(codes).map((key) => ({
				label: codes[key],
				value: key
			})).sort((a, b) => a.label.localeCompare(b.label));
			this.applyPreselection();
		} else if (error) {
			this.showToast('Error', error.body?.message || 'Failed to load document types', 'error');
		}
	}

	applyPreselection() {
		if (!this._preselectedGenCodes || this._preselectedGenCodes.length === 0) {
			return;
		}
		if (!this.documentTypeOptions || this.documentTypeOptions.length === 0) {
			return;
		}

		const optionValues = new Set(this.documentTypeOptions.map(opt => opt.value));
		const preselected = this._preselectedGenCodes.filter(code => optionValues.has(code));

		if (preselected.length) {
			this.documentType = Array.from(new Set(preselected));
		}
	}

	closeModal() {
		this.dispatchEvent(new CloseActionScreenEvent());
        this.dispatchEvent(
            new CustomEvent('close', { bubbles: true, composed: true })
        );
	}

	handleDocumentTypeChange(event) {
		this.documentType = event.detail.value;
	}

	handleOtherDocumentsChange(event) {
		this.otherDocuments = event.target.value;
	}

	async handleSave() {
		if (this.otherDocuments.length === 0 && this.documentType.length === 0) {
			this.errorMessage = "Document Type is required.";
			return;
		}

		if (!this.parentType) {
			this.showToast("Error", "Parent type is required", "error");
			return;
		}

		this.isDcoumentSendDisabled = true;
		this.isLoading = true; // Start loading
		this.errorMessage = "";

		try {
			// Build map of existing document items by GenCode (include all items, even deleted ones)
			const existingItemsByGenCode = new Map();
			if (this.documentItems && this.documentItems.length > 0) {
				this.documentItems.forEach(item => {
					if (item.VDocs_GenCode__c && item.Id) {
						// Use the most recent item if multiple exist for same GenCode
						const existing = existingItemsByGenCode.get(item.VDocs_GenCode__c);
						if (!existing || (item.LastModifiedDate && existing.LastModifiedDate && 
							new Date(item.LastModifiedDate) > new Date(existing.LastModifiedDate))) {
							existingItemsByGenCode.set(item.VDocs_GenCode__c, item);
						}
					}
				});
			}

			// Separate GenCodes into existing (to update) and new (to create)
			const newGenCodes = [];
			const updatePromises = [];

			for (const genCode of this.documentType) {
				// First check if we have a preselected item from the button click
				const preselectedItem = this._selectedRequestItemsByGenCode[genCode];
				if (preselectedItem && preselectedItem.itemId) {
					// Check status - if Cancelled or Deleted, update that item
					// Otherwise, create new item
					if (preselectedItem.status === 'Cancelled' || preselectedItem.status === 'Deleted') {
						updatePromises.push(markAsRequested({ itemId: preselectedItem.itemId }));
					} else {
						// Status is Requested, Uploaded, or other active status - create new
						newGenCodes.push(genCode);
					}
				} else {
					// No preselected item, check existing items from documentItems
					const existingItem = existingItemsByGenCode.get(genCode);
					if (existingItem && existingItem.Id) {
						// Check status - if Cancelled or Deleted, update; otherwise create new
						if (existingItem.Status__c === 'Cancelled' || existingItem.Status__c === 'Deleted') {
							updatePromises.push(markAsRequested({ itemId: existingItem.Id }));
						} else {
							// Status is active - create new item
							newGenCodes.push(genCode);
						}
					} else {
						// No existing item, create new
						newGenCodes.push(genCode);
					}
				}
			}

			// Update existing items first
			if (updatePromises.length > 0) {
				await Promise.all(updatePromises);
			}

			// Build documentTypeMap only for new GenCodes
			const newDocumentTypeMap = {};
			for (const genCode of newGenCodes) {
				const option = this.documentTypeOptions.find(opt => opt.value === genCode);
				if (option) {
					newDocumentTypeMap[genCode] = option.label;
				}
			}

			// Create new items only for GenCodes that don't have existing items
			let createdItems = [];
			if (Object.keys(newDocumentTypeMap).length > 0 || (this.otherDocuments && this.otherDocuments.trim().length > 0)) {
				createdItems = await createDocumentItemsFromGenCodes({
					parentId: this.recordId,
					parentType: this.parentType,
					documentTypeMap: newDocumentTypeMap,
					otherDocuments: this.otherDocuments || null
				});
			}

			// Build success message with document type labels (not gen codes)
			const documentLabels = [];
			
			// Add labels from all selected document types (both updated and created)
			for (const genCode of this.documentType) {
				const option = this.documentTypeOptions.find(opt => opt.value === genCode);
				if (option && option.label) {
					documentLabels.push(option.label);
				}
			}
			
			// Add "Other Documents" if present
			if (this.otherDocuments && this.otherDocuments.trim().length > 0) {
				const otherDocs = this.otherDocuments.split(',').map(doc => doc.trim()).filter(doc => doc.length > 0);
				documentLabels.push(...otherDocs);
			}
			
			// Remove duplicates
			const uniqueLabels = [...new Set(documentLabels)];
			
			let successMessage;
			if (uniqueLabels.length === 1) {
				successMessage = `${uniqueLabels[0]} request created successfully`;
			} else if (uniqueLabels.length <= 3) {
				successMessage = `${uniqueLabels.join(', ')} requests created successfully`;
			} else {
				successMessage = `${uniqueLabels.length} document request(s) created successfully`;
			}
			
			this.showToast("Success", successMessage, "success");
			
			// Dispatch event to refresh parent component (parent will handle closing modal)
			this.dispatchEvent(new CustomEvent('requestcreated', { 
				bubbles: true, 
				composed: true,
				detail: {
					createdItems: createdItems,
					documentLabels: uniqueLabels
				}
			}));
			
			// Clear form but don't close modal - parent will close it after refresh
			this.clearForm();
		} catch (error) {
			this.isLoading = false; // Stop loading on error
			this.showToast("Error", error.body?.message || error.message || "Failed to create document request", "error");
		} finally {
			this.isDcoumentSendDisabled = false;
		}
	}

	clearForm() {
		this.documentType = [];
		this.otherDocuments = "";
	}

	showToast(title, message, variant) {
		const event = new ShowToastEvent({
			title,
			message,
			variant
		});
		this.dispatchEvent(event);
	}
}
