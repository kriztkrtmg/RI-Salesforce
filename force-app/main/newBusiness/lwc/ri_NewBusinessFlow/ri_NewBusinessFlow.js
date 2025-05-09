import { LightningElement } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import hasPermission from "@salesforce/customPermission/RNG_Beta_User_Visibility";
import imageUrl from "@salesforce/resourceUrl/RI_Stay_Tuned";

export default class Ri_NewBusinessFlow extends LightningElement {
	selectedLOB = "";
	isPersonal = false;
	isCommercial = false;
	selectedAccountId = "";
	isExistingAccount = false;
	isNextButtonClicked = false;
	esignImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/esign_sample.png";
	stayTunedImageUrl = imageUrl;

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

	get hasBetaPermission() {
        return hasPermission;
    }

	handleFieldChange(event) {
        const { name, value } = event.target;

        switch(name) {
            case "selectedLOB":
                this.selectedLOB = value;
                break;
            case "selectedAccountId":
                this.selectedAccountId = event.detail.recordId || "";
                break;
        }
    }
	
	handleNextClick() {
		if (this.selectedAccountId || this.selectedLOB) {
			if (this.selectedAccountId) {
				this.isExistingAccount = true;
			} else {
				// Otherwise, determine if Personal or Commercial LOB is selected
				this.toggleLOBFields(); // Toggle based on selected LOB
			}
			this.isNextButtonClicked = true;
		} else {
			this.showToast("Error", `Please select a LOB or existing customer to continue.`, "error");
		}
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

	showToast(title, message, variant) {
		const event = new ShowToastEvent({
			title: title,
			message: message,
			variant: variant
		});
		this.dispatchEvent(event);
	}
}