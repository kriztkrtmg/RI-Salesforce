import { LightningElement, api } from 'lwc';

export default class RiQuickSubmissionCompleted extends LightningElement {
    @api account;
    @api policy;

    get accountUrl() {
        return this.account?.Id ? `/${this.account.Id}` : '/lightning/o/Account/list';
    }

    get policyUrl() {
        return this.policy?.Id ? `/${this.policy.Id}` : '/lightning/o/VRNA__Policy__c/list';
    }

    handleBackToHome() {
        window.location.reload();
    }
}
