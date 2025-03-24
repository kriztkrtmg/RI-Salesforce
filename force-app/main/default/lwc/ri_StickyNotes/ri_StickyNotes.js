import { LightningElement, api, wire, track } from "lwc";
import { getRecord, updateRecord } from "lightning/uiRecordApi";

export default class RI_StickyNote extends LightningElement {
	@api recordId;
	@api objectApiName;
	@api fieldApiName;
	@track noteContent = "";
	dataLoaded = false; // Flag to ensure callback is only called once
	wiredRecordResult;
	saveTimeout;

	get fields() {
		return [this.objectApiName + "." + this.fieldApiName];
	}

	formats = ["font", "size", "bold", "italic", "underline", "list", "indent", "align", "link", "table", "color"];

	// Wire to get record data
	@wire(getRecord, {
		recordId: "$recordId",
		fields: "$fields" // Dynamically pass fields
	})
	wiredRecord({ data, error }) {
		if (data && !this.dataLoaded) {
            this.dataLoaded = true;
			this.noteContent = data.fields[this.fieldApiName].value || "";
		} else if (error) {
			console.error("Error retrieving sticky notes:", error);
		}
	}

	// Handle input and debounce saving logic
	handleInput(event) {
		this.noteContent = event.target.value;
		clearTimeout(this.saveTimeout);
		this.saveTimeout = setTimeout(() => {
			this.saveNote();
		}, 1000); // Debounce to prevent excessive API calls
	}

	// Save the sticky note
	saveNote() {
		const fields = {};
		fields["Id"] = this.recordId; // Setting the record Id
		fields[this.fieldApiName] = this.noteContent; // Setting the field with the content
		const recordInput = { fields };

		// Saving the record
		updateRecord(recordInput)
			.then(() => {
				console.log("Note saved successfully!"); // Just log the success
			})
			.catch((error) => {
				console.error("Error saving note:", error);
			});
	}
}
