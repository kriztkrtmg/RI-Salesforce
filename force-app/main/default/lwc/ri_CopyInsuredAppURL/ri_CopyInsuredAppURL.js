import { LightningElement, api, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from "lightning/actions";
import BASE_URL from "@salesforce/label/c.Insured_App_Base_URL";
import encryptedString from "@salesforce/apex/RI_Utils.encryptString";
import { getRecord } from "lightning/uiRecordApi";

const FIELDS = [
	"Account.Name",
	"Account.VRNA__First_Name__c",
	"Account.VRNA__Last_Name__c",
	"Account.VRNA__Email__c",
	"Account.Phone",
	"Account.VRNA__Primary_Producer__r.Name",
	"Account.VRNA__Primary_Producer__r.Phone",
	"Account.VRNA__Primary_Producer__r.Email",
	"Account.VRNA__Account_Manager__r.Name",
	"Account.VRNA__Account_Manager__r.Phone",
	"Account.VRNA__Account_Manager__r.Email",
	"Account.Owner.Name",
	"Account.Owner.Phone",
	"Account.Owner.Email"
];

export default class Ri_CopyInsuredAppURL extends LightningElement {
	@api recordId;
	fieldValue;
	plainText;

	@api
	invoke() {
		this.handleCopyLink();
		console.log("plain text", this.plainText);
	}

	@wire(getRecord, { recordId: "$recordId", fields: FIELDS })
	wiredRecord({ error, data }) {
		console.log("data", data);
		if (error) {
			this.showToast("Error", "Failed to fetch account details", "error");
			console.error("Error fetching account fields:", error);
		} else if (data) {
			// Extracting fields
			const firstName = data.fields.VRNA__First_Name__c.value;
			const lastName = data.fields.VRNA__Last_Name__c.value;
			const email = data.fields.VRNA__Email__c.value;
			const phone = data.fields.Phone.value;
			const fullName = data.fields.Name.value;

			const producer =
				data.fields.VRNA__Primary_Producer__r?.value ||
				data.fields.VRNA__Account_Manager__r?.value ||
				data.fields.Owner?.value;

			const producerName = producer?.fields.Name?.value || null;
			const producerPhone = producer?.fields.Phone?.value || null;
			const producerEmail = producer?.fields.Email?.value || null;

			// Constructing plainText
			this.plainText = JSON.stringify({
				accountId: this.recordId,
				fullName: fullName,
				firstName: firstName,
				lastName: lastName,
				email: email,
				phone: phone,
				agent: {
					agentName: producerName,
					agentPhone: producerPhone,
					agentEmail: producerEmail
				}
			});
		}
	}

	handleCopyLink() {
		encryptedString({ plainText: this.plainText })
			.then((result) => {
				result = result.replace(/\+/g, ".").replace(/\//g, "_").replace(/=/g, "-");
				this.fieldValue = `${BASE_URL}${result}`;
				if (this.fieldValue) {
					this.copyToClipboard(this.fieldValue);
				} else {
					this.showToast("Warning", "No link to copy.", "warning");
					this.closeQuickAction();
				}
			})
			.catch((error) => {
				this.showToast("Error", "Failed to load record" + error, "error");
				this.closeQuickAction();
			});
	}

	copyToClipboard(data) {
		navigator.clipboard
			.writeText(data)
			.then(() => {
				this.showToast("Success", "Link copied to clipboard!", "success");
				this.closeQuickAction();
			})
			.catch((error) => {
				this.showToast("Error", "Failed to copy link: " + error.message, "error");
				this.closeQuickAction();
			});
	}

	showToast(title, message, variant) {
		this.dispatchEvent(
			new ShowToastEvent({
				title,
				message,
				variant
			})
		);
	}

	closeQuickAction() {
		this.dispatchEvent(new CloseActionScreenEvent());
	}
}
