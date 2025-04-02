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
	minimized = false;
	iconName = "utility:chevrondown";
	@api minimizefieldApiName;
	@api lastMinimizedfieldApiName;

	get fields() {
		if (this.minimizefieldApiName) {
			return [
				this.objectApiName + "." + this.fieldApiName,
				this.objectApiName + "." + this.minimizefieldApiName,
				this.objectApiName + "." + this.lastMinimizedfieldApiName
			];
		}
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
			let lastMinimizedDate = "";
			this.dataLoaded = true;
			this.noteContent = data.fields[this.fieldApiName].value || "";
			this.minimized = data.fields[this.minimizefieldApiName].value || "";
			lastMinimizedDate = data.fields[this.lastMinimizedfieldApiName].value || "";

			if (this.minimized && lastMinimizedDate) {
				const currentDate = new Date();
				const lastMinimizedDateObj = new Date(lastMinimizedDate);
				// Check if the last minimized date is more than 24 hours ago
				if (currentDate - lastMinimizedDateObj > 24 * 60 * 60 * 1000) {
					this.minimized = false;
				}
			}
		} else if (error) {
			console.error("Error retrieving sticky notes:", error);
		}
	}

	// Handle input and debounce saving logic
	handleInput(event) {
		this.noteContent = event.target.value;
		clearTimeout(this.saveTimeout);
		this.saveTimeout = setTimeout(() => {
			const fields = {};
			fields[this.fieldApiName] = this.noteContent; // Setting the field with the content
			this.save(fields);
		}, 1000); // Debounce to prevent excessive API calls
	}

	// Save the sticky note
	save(fields) {
		fields["Id"] = this.recordId; // Setting the record Id
		const recordInput = { fields };
		// Saving the record
		updateRecord(recordInput)
			.then(() => {
				console.log("Record saved successfully!"); // Just log the success
			})
			.catch((error) => {
				console.error("Error saving record:", error);
			});
	}

	toggleMinimize() {
		this.minimized = !this.minimized;
		if (this.minimized) {
			this.iconName = "utility:chevrondown";
		} else {
			this.iconName = "utility:chevronup";
		}
		const fields = {};
		fields[this.minimizefieldApiName] = this.minimized;
		fields[this.lastMinimizedfieldApiName] = new Date().toISOString();
		this.save(fields);
	}
}
