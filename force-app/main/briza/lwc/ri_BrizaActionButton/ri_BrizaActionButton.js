import { LightningElement, api, track } from 'lwc';

export default class Ri_BrizaActionButton extends LightningElement {
    @api recordId;
    @track isQuestionnaireModalOpen = false;
    @track isCredentialsModalOpen = false;

    handleQuestionnaireModalOpen() {
        this.isQuestionnaireModalOpen = true;
    }

    handleQuestionnaireModalClose() {
        this.isQuestionnaireModalOpen = false;
    }

    handleCredentialsModalOpen() {
        this.isCredentialsModalOpen = true;
    }

    handleCredentialsModalClose() {
        this.isCredentialsModalOpen = false;
    }
}