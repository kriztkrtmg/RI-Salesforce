import { LightningElement, api, wire } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi';
import AGENT_BIO_FIELD from '@salesforce/schema/Account.Agent_Bio__c';
import NPN_FIELD from '@salesforce/schema/Account.National_Producer_Number__c';
import generateBioFromAccount from '@salesforce/apex/RI_AgentBioController.generateBioFromAccount';

/**
 * @description Agent Bio action: automatically shows Generate (when bio is empty) 
 * or Improve (when bio exists). Prompts for tone (Professional or Friendly).
 */
export default class Ri_agentBioAction extends LightningElement {
    @api recordId;
    @api isEmbedded = false;

    isLoading = false;
    showModal = false;
    selectedTone = '';
    regenerate = false;
    _isQuickAction = false;

    @wire(CurrentPageReference)
    setRecordId(pageRef) {
        if (pageRef?.state?.recordId && !this.recordId) {
            this.recordId = pageRef.state.recordId;
            this._isQuickAction = true;
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: [AGENT_BIO_FIELD, NPN_FIELD] })
    account;

    connectedCallback() {
        if (!this.isEmbedded) {
            this.showModal = true;
        }
    }

    /**
     * @description Determines mode based on Agent_Bio__c field value.
     * Generate mode when bio is empty, Improve mode when bio has content.
     */
    get isGenerateMode() {
        const bio = getFieldValue(this.account?.data, AGENT_BIO_FIELD) || '';
        return bio.trim() === '';
    }

    get shouldRender() {
        // Always render once account data is loaded
        return !this.isEmbedded || this.account?.data;
    }

    get isAccountLoading() {
        return this.isEmbedded && !this.account?.data && !this.account?.error;
    }

    get isNotLoading() {
        return !this.isLoading;
    }

    get isNotEmbedded() {
        return !this.isEmbedded;
    }

    get isNotShowingModal() {
        return !this.showModal;
    }

    get toneOptions() {
        return [
            { label: 'Professional', value: 'professional' },
            { label: 'Trustworthy', value: 'trustworthy' },
            { label: 'Concise', value: 'concise' },
            { label: 'Approachable', value: 'approachable' },
            { label: 'Conversational', value: 'conversational' }
        ];
    }

    get npn() {
        return getFieldValue(this.account?.data, NPN_FIELD)
    }

    get titleLabel() {
        return this.isGenerateMode ? 'Generate Agent Bio' : 'Improve Agent Bio';
    }

    get actionButtonLabel() {
        return this.isGenerateMode ? 'Generate Bio' : 'Improve Bio';
    }

    get buttonIcon() {
        return this.isGenerateMode ? 'utility:edit' : 'utility:magicwand';
    }

    get isActionDisabled() {
        return !this.selectedTone;
    }

    get successMessage() {
        return this.isGenerateMode ? 'Bio generated successfully.' : 'Bio improved successfully.';
    }

    get errorPrompt() {
        const verb = this.isGenerateMode ? 'generating' : 'improving';
        return `Please select a tone before ${verb}.`;
    }

    /**
     * @description Shows regenerate checkbox only in Improve mode (when bio exists).
     */
    get showRegenerateOption() {
        return !this.isGenerateMode;
    }

    handleToneChange(event) {
        this.selectedTone = event.detail.value;
    }

    handleRegenerateChange(event) {
        this.regenerate = event.target.checked;
    }

    handleOpenModal() {
        this.showModal = true;
        this.selectedTone = 'professional';
    }

    handleCancel() {
        if (this._isQuickAction) {
            this.dispatchEvent(new CloseActionScreenEvent());
        } else {
            this.showModal = false;
            this.selectedTone = '';
            this.regenerate = false;
        }
    }

    async handleAction() {
        if (!this.selectedTone) {
            this.showToast('Error', this.errorPrompt, 'error');
            return;
        }

        this.isLoading = true;
        try {
            await this.executeBioAction(this.selectedTone);
            this.showToast('Success', this.successMessage, 'success');

            if (this._isQuickAction) {
                this.dispatchEvent(new CloseActionScreenEvent());
            } else {
                this.showModal = false;
                this.selectedTone = '';
                this.regenerate = false;
            }
        } catch (error) {
            console.error('Agent bio action error:', error);
            this.showToast('Error', error.body?.message || error.message || `Failed to ${this.isGenerateMode ? 'generate' : 'improve'} bio.`, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async executeBioAction(tone) {
        const response = await generateBioFromAccount({ 
            npn: this.npn, 
            tone, 
            regenerate: this.regenerate 
        });
        if (response?.bioText) {
            await updateRecord({ fields: { Id: this.recordId, Agent_Bio__c: response.bioText } });
        }
        return response;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
