import { LightningElement, api, track } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getOrCreateAgentAcquisitionOutreachForm from "@salesforce/apex/RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm";
import regenerateAgentAcquisitionOutreachForm from "@salesforce/apex/RI_AgentAcquisitionFormController.regenerateAgentAcquisitionOutreachForm";

export default class RI_CopyAgentAcquisitionFormURL extends LightningElement {
	@api recordId;
	@track agentAcquisitionFormURL = "";
	@track isGenerating = false;
	error;

	connectedCallback() {
		this.loadAgentAcquisitionFormURL();
	}

	loadAgentAcquisitionFormURL() {
		if (!this.recordId) {
			this.showToast("Error", "Record ID is missing.", "error");
			return;
		}

		this.isGenerating = true;

		getOrCreateAgentAcquisitionOutreachForm({ accountId: this.recordId })
			.then((data) => {
				this.agentAcquisitionFormURL = data;
				this.error = undefined;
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
				this.showToast("Success", "Link generated successfully.", "success");
			} else {
				this.loadAgentAcquisitionFormURL();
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
	}

	handleRegenerateLink() {
		this.isGenerating = true;

		regenerateAgentAcquisitionOutreachForm({ accountId: this.recordId })
			.then((data) => {
				this.agentAcquisitionFormURL = "";
				this.showToast("Success", data, "success");
			})
			.catch((error) => {
				this.error = error;
				this.showToast("Error", "Failed to regenerate link: " + error.body.message, "error");
			})
			.finally(() => {
				this.isGenerating = false;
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
}
