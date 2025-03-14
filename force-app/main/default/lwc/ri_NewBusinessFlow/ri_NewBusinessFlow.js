import { api, LightningElement } from "lwc";

export default class Ri_NewBusinessFlow extends LightningElement {
	selectedLOB = "";
	isPersonal = false;
	isCommercial = false;
	selectedAccountId = "";
	isNewBusiness = false;
	isLobSelection = true;
	isExistingAccount = false;
	isSaved = false;
	isNextButtonClicked = false;

	insuredAccountFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Individual_Account_Customer"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Individual_Account_Suspect_Prospect"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Business_Account_Customer"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Business_Account_Suspect_Prospect"
			}
		],
		filterLogic: "1 OR 2 OR 3 OR 4"
	};

	get lobOptions() {
		return [
			{ label: "Personal", value: "Personal" },
			{ label: "Commercial", value: "Commercial" }
		];
	}

	handleFieldChange(event) {
		const field = event.target.name;
		const value = event.target.value;

		// Update properties based on field names
		if (field === "selectedLOB") {
			this.selectedLOB = value;
		}

		if (field === "selectedAccountId") {
			this.selectedAccountId = event.detail.recordId;
		}
	}

	handleNextClick() {
		// If account is selected, log its ID
		this.isNextButtonClicked = true;
		this.isNewBusiness = true;
		this.isLobSelection = false;
		if (this.selectedAccountId) {
			this.isExistingAccount = true;
		} else {
			// Otherwise, determine if Personal or Commercial LOB is selected
			if (this.selectedLOB) {
				this.toggleLOBFields(); // Toggle based on selected LOB
			} else {
				this.isNewBusiness = false;
				this.isLobSelection = true;
			}
		}
	}

	handleBackClick() {
		// If account is selected, log its ID
		this.isNewBusiness = false;
		this.isLobSelection = true;
		this.selectedAccountId = "";
		this.selectedLOB = "";
		this.isExistingAccount = false;
		this.isSaved = false;
	}

	toggleLOBFields() {
		if (this.selectedLOB === "Personal") {
			this.isPersonal = true;
			this.isCommercial = false;
		} else if (this.selectedLOB === "Commercial") {
			this.isPersonal = false;
			this.isCommercial = true;
		}
	}

	handleGrandparentFunction(event) {
		const data = event.detail; // Retrieve the map object
		console.log("Received Map:", data);
		this.isSaved = data.isSaved;
		console.log("isSaved value:", data.isSaved); // Access the key
	}
}
