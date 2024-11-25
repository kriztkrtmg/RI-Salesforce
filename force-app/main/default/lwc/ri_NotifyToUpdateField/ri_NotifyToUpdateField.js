import { LightningElement, api, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getRecord, updateRecord } from "lightning/uiRecordApi";
import { getFieldValue } from "lightning/uiRecordApi";

const OBJECT_FIELD_MAP = new Map([
	["Appointment__c", "Show_Toast__c"],
	["Request__c", "Show_Toast_On_Appointment_Update__c"]
]);

export default class RI_NotifyToUpdateField extends LightningElement {
	@api recordId; // Current record ID
	@api objectApiName; // Object API name (e.g., Appointment__c)

	title; // Toast title
	message; // Toast message

	get fieldName() {
		return OBJECT_FIELD_MAP.get(this.objectApiName);
	}

	get fields() {
		const fieldName = this.fieldName;
		return fieldName ? [`${this.objectApiName}.${fieldName}`] : [];
	}

	@wire(getRecord, { recordId: "$recordId", fields: "$fields" })
	wiredRecord({ error, data }) {
		if (data) {
			const fieldValue = getFieldValue(data, `${this.objectApiName}.${this.fieldName}`);
			if (fieldValue) {
				this.handleFieldAction();
			}
		} else if (error) {
			this.showErrorToast("Error", `Error loading record: ${error.body.message}`);
			console.error(`Error loading ${this.objectApiName}.${this.fieldName}:`, error);
		}
	}

	handleFieldAction() {
		if (this.objectApiName === "Appointment__c" || this.objectApiName === "Request__c") {
			this.title = "Action Required: Update the 'Appointment Status Update Date'";
			this.message =
				"Please update the Appointment Status Update Date to ensure accurate tracking and effective communication. Thank you for your attention.";
		}

		this.showInfoToast(this.title, this.message);
		this.updateWarningDisplayed();
	}

	showInfoToast(title, message) {
		this.dispatchEvent(
			new ShowToastEvent({
				title,
				message,
				variant: "info",
				mode: "sticky"
			})
		);
	}

	showErrorToast(title, message) {
		this.dispatchEvent(
			new ShowToastEvent({
				title,
				message,
				variant: "error"
			})
		);
	}

	updateWarningDisplayed() {
		const fields = { Id: this.recordId };
		fields[this.fieldName] = false;

		updateRecord({ fields })
			.then(() => {
				console.log(`${this.fieldName} updated to false`);
			})
			.catch((error) => {
				this.showErrorToast("Error", `Error updating record: ${error.body.message}`);
				console.error(`Error updating ${this.fieldName}:`, error);
			});
	}
}
