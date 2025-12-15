/**
 * @description       : Lightning Web Component for claiming a Lead
 * @author            : Auto-generated
 * @group             : Lead Management
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import claimLead from '@salesforce/apex/RI_LeadClaimController.claimLead';

export default class Ri_LeadClaimButton extends NavigationMixin(LightningElement) {
    @api recordId;
    isLoading = false;

    @track showConfirmationModal = false;

    @api invoke(){
        this.handleClaim();
    }

    async handleClaim() {
        if (!this.recordId) {
            this.showToast('Error', 'Lead ID is missing', 'error');
            return;
        }
        this.showConfirmationModal = true;
    }

    async handleConfirm() {
        this.showConfirmationModal = false;
        await this.processClaim();
    }

    handleCancel() {
        this.showConfirmationModal = false;
    }

    async processClaim() {
        this.isLoading = true;
        try {
            const result = await claimLead({ leadId: this.recordId });
            
            if (result.success) {
                this.showToast('Success', 'Lead claimed successfully!', 'success');
                
                // Notify record change to refresh the page
                getRecordNotifyChange([{ recordId: this.recordId }]);
            } else {
                this.showToast('Error', result.message || 'Failed to claim lead', 'error');
            }
        } catch (error) {
            this.showToast('Error', 'Failed to claim lead: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}