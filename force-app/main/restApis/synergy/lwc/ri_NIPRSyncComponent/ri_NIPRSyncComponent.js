import { LightningElement, api, wire, track } from "lwc";
import { getRecord } from "lightning/uiRecordApi";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import sendAgentSyncRequest from "@salesforce/apex/RI_AgentSyncBatchScheduler.sendAgentSyncRequest";
import LightningConfirm from "lightning/confirm";

// Fields to fetch from Account
const ACCOUNT_FIELDS = ["Account.National_Producer_Number__c", "Account.Last_NIPR_Sync_Date__c"];

export default class RI_NIPRSyncComponent extends LightningElement {
	@api recordId; // Account record ID
	@track nationalProducerNumber;
	@track lastNiprRunDate;
	@track refreshPage = false;
	@track isButtonDisabled = false;
	@track isNPMEmptyOrLessThan24Hours = false;

	// Fetch Account details using getRecord
	@wire(getRecord, { recordId: "$recordId", fields: ACCOUNT_FIELDS })
	wiredAccount({ error, data }) {
		if (data) {
			this.nationalProducerNumber = data.fields.National_Producer_Number__c.value;
			this.lastNiprRunDate = data.fields.Last_NIPR_Sync_Date__c.value;
			this.validate();
		} else if (error) {
			this.showToast("Error", "Failed to load Account details", "error");
		}
	}

	// Disable button if National_Producer_Number__c is empty and last run is less than 15 minutes
	validate() {
		let lessThan24Hours = false;
		if (this.lastNiprRunDate) {
			const lastSyncDate = new Date(this.lastNiprRunDate); // Convert the datetime string to Date object
			const currentDate = new Date(); // Current date and time
			const timeDifference = currentDate - lastSyncDate;
			const hoursDifference = timeDifference / (1000 * 60 * 60);
			lessThan24Hours = hoursDifference < 24;
		}
		this.isButtonDisabled = !this.nationalProducerNumber || lessThan24Hours;
		this.isNPMEmptyOrLessThan24Hours = !this.nationalProducerNumber || lessThan24Hours;
	}

	// Handle button click with confirmation alert
	async handleRunSync() {
		const result = await LightningConfirm.open({
			message: "Do you want to retrieve details from NIPR?",
			variant: "header",
			label: "Confirm NIPR Sync"
		});

		if (!result) {
			return;
		}

		const requestPayload = [
			{
				agentId: this.recordId,
				npm: this.nationalProducerNumber
			}
		];
		sendAgentSyncRequest({ jsonRequest: JSON.stringify(requestPayload) })
			.then(() => {
				this.refreshPage = true;
				this.isButtonDisabled = true;
				this.showToast("Success", "NIPR Sync started successfully.", "success");
			})
			.catch((error) => {
				this.showToast("Error", "Failed to start NIPR Sync", "error");
				console.error("Error:", error);
			});
	}

	showToast(title, message, variant) {
		this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
	}
}
