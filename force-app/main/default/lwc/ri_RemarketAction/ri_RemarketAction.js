import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference, NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createRemarketingShell from '@salesforce/apex/RI_RemarketController.createRemarketingShell';
import checkPolicyAndRedirect from '@salesforce/apex/RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect';
import createTaskForPolicy from '@salesforce/apex/RI_RemarketController.createTaskForPolicy';

export default class RemarketAction extends NavigationMixin(LightningElement) {
    @api recordId;
    @api isModalContext = false;
    isModalOpen = true;
    isLoading = false;
    comments = '';
    showDuplicatePrompt = false;
    @track remarketingSpecialist;

    @wire(CurrentPageReference)
    setRecordId({ state }) {
        // Only set recordId from page reference if not already set via @api
        if (state?.recordId && !this.recordId) {
            this.recordId = state.recordId;
        }
    }

    // Getters for template conditions
    get showMainForm() {
        return !this.showDuplicatePrompt && !this.isLoading;
    }

    // Event Handlers
    handleCommentsChange(event) {
        this.comments = event.target.value;
    }

    handleSpecialistChange(event) {
        this.remarketingSpecialist = event.target.value;
    }

    handleCancel() {
        // Check if we're in a modal context
        if (this.isModalContext) {
            this.dispatchEvent(new CustomEvent('close'));
        } else {
            this.dispatchEvent(new CloseActionScreenEvent());
        }
    }

    handleRemarket() {
        const form = this.template.querySelector('lightning-record-edit-form');
        
        // Get the Remarketing Specialist field
        const remarketingSpecialistField = this.template.querySelector('[data-id="remarketingSpecialistField"]');
        
        if (!remarketingSpecialistField) {
            this.showToast('Error', 'Unable to find the Remarketing Specialist field.', 'error');
            return;
        }

        // Check if the field has a value
        const remarketingSpecialistValue = remarketingSpecialistField.value;
        
        if (!remarketingSpecialistValue) {
            this.showToast('Error', 'Remarketing Specialist is a required field.', 'error');
            return;
        }

        if (!form) {
            this.showToast('Error', 'Unable to find the form to submit.', 'error');
            return;
        }

        this.isLoading = true;
        form.submit();
    }

    handleFormSubmit() {
        this.isLoading = true;
    }

    handleFormLoad() {
        this.isLoading = false;
    }

    async handleContinue() {
        try {
            this.isLoading = true;
            const redirectUrl = await checkPolicyAndRedirect({ policyId: this.recordId });
            
            if (redirectUrl) {
                window.open(redirectUrl, '_blank');
            } else {
                console.warn('No URL returned from checkPolicyAndRedirect.');
            }
            // Check if we're in a modal context
            if (this.isModalContext) {
                this.dispatchEvent(new CustomEvent('close'));
            } else {
                this.dispatchEvent(new CloseActionScreenEvent());
            }
        } catch (error) {
            console.error('Navigation error:', error);
            this.showToast('Error', 'Failed to navigate to the policy record.', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleSubmit(event) {
        try {
            this.isLoading = true;
            
            // Ensure we get the Remarketing Specialist value
            const remarketingSpecialist = 
                event.detail.fields.Remarketing_Specialist__c?.value || 
                this.remarketingSpecialist;

            if (!remarketingSpecialist) {
                throw new Error('Remarketing Specialist is required');
            }

            const redirectUrl = await checkPolicyAndRedirect({ policyId: this.recordId });

            if (redirectUrl) {
                const renewalShellId = this.extractShellIdFromUrl(redirectUrl);
                await this.createTask(renewalShellId, remarketingSpecialist);
                this.showDuplicatePrompt = true;
                return;
            }

            const renewalShellId = await createRemarketingShell({ policyId: this.recordId });
            await this.createTask(renewalShellId, remarketingSpecialist);
            this.navigateToShell(renewalShellId);
            this.showToast('Success', 'Remarketing shell created successfully.', 'success');
            // Check if we're in a modal context
            if (this.isModalContext) {
                this.dispatchEvent(new CustomEvent('close'));
            } else {
                this.dispatchEvent(new CloseActionScreenEvent());
            }

        } catch (error) {
            console.error('Submission error:', error);
            this.showToast('Error', error.body?.message || error.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Utility Methods
    extractShellIdFromUrl(url) {
        const urlParams = new URL(url);
        return urlParams.pathname.split('/').pop();
    }

    navigateToShell(shellId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: shellId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        });
        this.dispatchEvent(new CustomEvent('refreshview'));
    }

    async createTask(policyId, remarketingSpecialist) {
        try {
            return await createTaskForPolicy({
                policyId,
                comments: this.comments,
                remarketingSpecialistId: remarketingSpecialist
            });
        } catch (error) {
            console.error('Task creation error:', error);
            this.showToast('Error', error.body?.message || error.message, 'error');
            throw error;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}