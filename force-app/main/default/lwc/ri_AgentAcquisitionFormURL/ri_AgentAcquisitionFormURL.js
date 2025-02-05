import { LightningElement, api, track } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getOrCreateAgentAcquisitionOutreachForm from "@salesforce/apex/RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm";
import getAgentAcquisitionOutreachForm from "@salesforce/apex/RI_AgentAcquisitionFormController.getAgentAcquisitionOutreachForm";
import removeOutreach from "@salesforce/apex/RI_AgentAcquisitionFormController.removeOutreach";
import sendFollowUpEmail from "@salesforce/apex/RI_AgentAcquisitionFormController.sendFollowUpEmail";
import LightningConfirm from 'lightning/confirm';

export default class RI_AgentAcquisitionFormURL extends LightningElement {
	@api recordId;
	@track agentAcquisitionFormURL = "";
	@track outreachId = "";
	@track isGenerating = false;
	error;

	connectedCallback() {
		this.handleGetLink();
	}

	loadAgentAcquisitionFormURL() {
		if (!this.recordId) {
			return;
		}

		this.isGenerating = true;
		this.agentAcquisitionFormURL = "";
		this.outreachId = "";
		getOrCreateAgentAcquisitionOutreachForm({ userId: this.recordId })
			.then((data) => {
				if (data) {
					this.agentAcquisitionFormURL = data.Outreach_URL__c || "";
					this.outreachId = data.Id || "";
					this.error = undefined;
				}
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Failed to generate the link.", "error");
			})
			.finally(() => {
				this.waitForLink();
			});
	}

	waitForLink() {
		const intervalId = setInterval(() => {
			if (this.agentAcquisitionFormURL) {
				clearInterval(intervalId);
				this.isGenerating = false;
				this.showToast("Success", "Link generated and sent successfully.", "success");
			} else {
				this.handleGetLink();
			}
		}, 500);
	}

	handleCopyLink() {
		if (this.agentAcquisitionFormURL) {
			navigator.clipboard
				.writeText(this.agentAcquisitionFormURL)
				.then(() => {
					this.showToast("Success", "Link copied to clipboard!", "success");
				})
				.catch((error) => {
					this.showToast("Error", "Failed to copy link: " + error.message, "error");
				});
		}
	}

	handleGenerateLink() {
		this.loadAgentAcquisitionFormURL();
		if (this.agentAcquisitionFormURL) {
			this.showToast("Success", "Link generated and sent successfully!", "success");
		}
	}

	handleRegenerateLink() {
		this.isGenerating = true;
		removeOutreach({ outreachId: this.outreachId })
			.then(() => {
				this.loadAgentAcquisitionFormURL();
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Failed to regenerate the link.", "error");
			})
			.finally(() => {
				this.waitForLink();
			});
	}
	
	handleFollowUpEmailSend() {
		this.isGenerating = true;
		sendFollowUpEmail({ outreachId: this.outreachId })
			.then(() => {
				this.showToast("Success", "Link sent successfully.", "success");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Failed to send the link.", "error");
			})
			.finally(() => {
				this.isGenerating = false;
			});
	}

	handleGetLink() {
		getAgentAcquisitionOutreachForm({ userId: this.recordId })
			.then((data) => {
				if (data) {
					this.agentAcquisitionFormURL = data.Outreach_URL__c || "";
					this.outreachId = data.Id || "";
					this.error = undefined;
				}
			})
			.catch((error) => {
				this.error = error;
			});
	}

	async handleFollowUpButtonClick() {
        const result = await LightningConfirm.open({
            message: 'This will send a follow-up email containing an existing link. Do you want to proceed?',
            variant: 'header',
            label: 'Confirm Followup Email Sending'
        });

        if (result) {
            this.handleFollowUpEmailSend();
        }
    }

	async handleGenerateAndSendNewLinkButtonClick() {
        const result = await LightningConfirm.open({
            message: 'This will generate a new link and send it via email. Do you want to proceed?',
            variant: 'header',
            label: 'Confirm Generate and Send New Link'
        });

        if (result) {
            this.handleGenerateAndSendNewLinkButtonClick();
        }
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
}
