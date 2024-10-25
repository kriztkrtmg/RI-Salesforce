import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import sendConsentForm from "@salesforce/apex/RI_AgentFeeConsentHandler.sendConsentForm";
import patchAgentFee from "@salesforce/apex/RI_AgentFeeConsentHandler.patchAgentFee";
import { CloseActionScreenEvent } from "lightning/actions";
import { getRecord } from "lightning/uiRecordApi";
const AGENT_FEE_NOT_AVAILABLE_ERROR_MESSAGE = "Please ensure that the Agent Fee has been added to the policy details.";

export default class Ri_notifyAgentFee extends LightningElement {

	@api recordId; 
	@track errorMessage = "";
	@track agentFee = "";
	@track isConfirmDisabled = false;
	@track isEditingFee = false;
	@track saveAgentFeeData = true;
	@track agentFeeAvailable = false;
	@track isLoading = false;



	@wire(getRecord, { recordId: "$recordId", fields: "VRNA__Policy__c.Agent_Fee__c" })
	wiredPolicy({ error, data }) {
		if (data) {
			if (data.fields.Agent_Fee__c.value){
				this.saveAgentFeeData = false;
				this.agentFeeAvailable = true;
				this.agentFee = data.fields.Agent_Fee__c.value;
			}
		}else if (error) {
			this.saveAgentFeeData = false;
			this.showToast("Error", error.body.message, "error");
		}
	}

	closeModal() {
		this.dispatchEvent(new CloseActionScreenEvent());
	}


	handleConfirm() {
		if(this.saveAgentFeeData){
			this.isLoading = true; 
			this.isConfirmDisabled = true;
			patchAgentFee({
				recordId: this.recordId,
				agentFee: this.agentFee
			})
				.then(() => {
					this.sendConsentForm();
				})
				.catch((error) => {
					this.showToast("Error", error.body.message, "error");
				})
				.finally(() => {
					this.isLoading = false; 
					this.isConfirmDisabled = false; 
				});
		}else{
			this.sendConsentForm();
		}
	
	}

	sendConsentForm(){
		if (this.agentFee == "" || this.agentFee == null) {
            this.isConfirmDisabled = true;
			this.errorMessage = AGENT_FEE_NOT_AVAILABLE_ERROR_MESSAGE;
			return;
		}
		this.isLoading = true; 
		this.isConfirmDisabled = true;
		sendConsentForm({
			recordId: this.recordId
		})
			.then(() => {
				this.showToast("Success", `Agent Fee Consent Form sent Successfully.`, "success");
				this.closeModal();
			})
			.catch((error) => {
				this.showToast("Error", error.body.message, "error");
			})
			.finally(() => {
				this.isLoading = false; 
				this.isConfirmDisabled = false; 
			});
	}

	showToast(title, message, variant) {
		const event = new ShowToastEvent({
			title,
			message,
			variant
		});
		this.dispatchEvent(event);
	}

	handleUpdateAgentFee(event) {
		this.isEditingFee = true;
		this.saveAgentFeeData = true;
		this.agentFeeAvailable = false;
		this.agentFee = event.target.value;
	}
	
	handleEditFee() {
		this.isEditingFee = true;
	}
	
	handleSaveAgentFee(event) {
		this.isEditingFee = false;
		this.saveAgentFeeData = true;
		this.agentFeeAvailable = false;
		this.agentFee = event.target.value;
	}
}
