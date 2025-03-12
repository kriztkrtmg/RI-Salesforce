import { api, LightningElement } from "lwc";

export default class Ri_NewBusinessFlow extends LightningElement {
	selectedLOB = "";
	isPersonal = false;
	isCommercial = false;
	selectedAccountId = "";
	isNewBusiness = false;
	isLobSelection = true;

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

		console.log("Selected Account ID: " + this.selectedAccountId);
		console.log("Selected Account field: " + field);
		console.log("Selected Account value: " + value);

		if (field === "selectedAccountId") {
			this.selectedAccountId = value;
		}
	}

	handleNextClick() {
		// If account is selected, log its ID
		this.isNewBusiness = true;
		this.isLobSelection = false;
		if (this.selectedAccountId) {
			console.log("Account ID: " + this.selectedAccountId);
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

}
