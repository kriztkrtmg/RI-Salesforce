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
	@track agentFeeNeedPatch = true;
	@track agentFeeAvailable = false;
	@track isLoading = false;

	get formattedAgentFee() {
		return new Intl.NumberFormat('en-US', {
			style: 'currency',
			currency: 'USD'
		}).format(this.agentFee);
	}



	@wire(getRecord, { recordId: "$recordId", fields: "VRNA__Policy__c.VRNA__Custom_Fee_2__c" })
	wiredPolicy({ error, data }) {
		if (data) {
			if (data.fields.VRNA__Custom_Fee_2__c.value){
				this.agentFeeNeedPatch = false;
				this.agentFeeAvailable = true;
				this.agentFee = data.fields.VRNA__Custom_Fee_2__c.value;
			}
		}else if (error) {
			this.agentFeeNeedPatch = false;
			this.showToast("Error", error.body.message, "error");
		}
	}

	closeModal() {
		this.dispatchEvent(new CloseActionScreenEvent());
	}


	async handleConfirm() {
		try {
			this.isLoading = true; 
			this.isConfirmDisabled = true;

			if(this.agentFeeNeedPatch){
				await this.patchAgentFeeHandler();
			}

			await this.sendConsentFormHandler();

		} catch (error) {
			this.showToast("Error", error.body?.message || error.message, "error");
		}
		finally {
			this.isLoading = false;
			this.isConfirmDisabled = false;
		}
	}

	async patchAgentFeeHandler() {
        try {
            await patchAgentFee({
                recordId: this.recordId,
                agentFee: this.agentFee
            });
        } catch (error) {
            throw error;
        }
    }

	async sendConsentFormHandler(){

		if (this.agentFee == "" || this.agentFee == null) {
            this.isConfirmDisabled = true;
			this.isLoading = false;
			this.agentFeeAvailable = false;
			this.isEditingFee = false;
			this.showToast("Error", AGENT_FEE_NOT_AVAILABLE_ERROR_MESSAGE, "error");
			return;
		}

		this.isLoading = true; 
		this.isConfirmDisabled = true;
		try{
			await sendConsentForm({ recordId: this.recordId });
			this.showToast("Success", `Agent Fee Consent Form sent Successfully.`, "success");
			this.closeModal();
		}catch(error){
			this.showToast("Error", error.body.message, "error");
		}finally{
			this.isLoading = false;
			this.isConfirmDisabled = false;
		}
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
		this.agentFeeNeedPatch = true;
		//this will be true only when clicking next
		this.agentFeeAvailable = false;
		this.agentFee = event.target.value;
	}
	
	handleEditFee() {
		this.isEditingFee = true;
	}
	
	handleNoAgentFee(event) {
		this.isEditingFee = false;
		this.agentFeeNeedPatch = true;
		//this will be true only when clicking next
		this.agentFeeAvailable = false;
		this.agentFee = event.target.value;
	}

	handleNext(){
		this.isEditingFee = false;
		this.agentFeeAvailable = true;
	}
}
