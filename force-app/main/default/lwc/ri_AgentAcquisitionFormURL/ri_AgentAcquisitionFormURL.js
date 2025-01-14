import { LightningElement, api, track } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getOrCreateAgentAcquisitionOutreachForm from "@salesforce/apex/RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm";
import getAgentAcquisitionOutreachForm from "@salesforce/apex/RI_AgentAcquisitionFormController.getAgentAcquisitionOutreachForm";

export default class RI_AgentAcquisitionFormURL extends LightningElement {
	@api recordId;
	@track agentAcquisitionFormURL = "";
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

		getOrCreateAgentAcquisitionOutreachForm({ userId: this.recordId })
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
		if (this.agentAcquisitionFormURL) {
			this.showToast("Success", "Link generated and sent successfully!", "success");
		}
	}

	handleGetLink() {
		this.isGenerating = true;

		getAgentAcquisitionOutreachForm({ userId: this.recordId })
			.then((data) => {
				this.agentAcquisitionFormURL = data;
			})
			.catch((error) => {
				this.error = error;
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
