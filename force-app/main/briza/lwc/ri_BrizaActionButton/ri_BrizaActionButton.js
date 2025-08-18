import { LightningElement, api, track } from 'lwc';

export default class Ri_BrizaActionButton extends LightningElement {
    @api recordId;
    @api source = 'recordPage';
    @track isQuestionnaireModalOpen = false;
    @track isCredentialsModalOpen = false;


    get isPipeline() {
        return this.source === 'pipeline';
    }

    get containerClass() {
        return this.isPipeline ? '' : 'action-container';
    }

    get buttonContainerClass() {
        return this.isPipeline ? 'pipeline-button-container' : 'button-container';
    }

    get getQuoteButtonClass() {
        return this.isPipeline ? 'button quote-button pipeline-button' : 'button quote-button';
    }

    get getQuoteButtonLabel() {
        return this.isPipeline ? 'Quote on Salesforce' : 'Get Quote';
    }

    get manageCredentialsButtonClass() {
        return this.isPipeline ? 'button manage-credentials-button pipeline-button' : 'button manage-credentials-button';
    }

    handleGetQuoteButtonClick() {
        this.isQuestionnaireModalOpen = true;
        this.handleButtonClick('getquoteclicked');
    }

    handleQuestionnaireModalClose() {
        this.isQuestionnaireModalOpen = false;
    }

    handleManageCredentialsButtonClick() {
        this.isCredentialsModalOpen = true;
        this.handleButtonClick('managecredentialsclicked');
    }

    handleCredentialsModalClose() {
        this.isCredentialsModalOpen = false;
    }
    handleButtonClick(label) {
        console.log('Child: Button clicked, dispatching event:', label);
        const event = new CustomEvent(label, { 
            bubbles: true, 
            composed: true,
            detail: { action: label, timestamp: new Date().toISOString() }
        });
        console.log('Child: Dispatching event:', event);
        this.dispatchEvent(event);
    }
}