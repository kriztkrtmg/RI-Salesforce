import { LightningElement, api } from 'lwc';

export default class Ri_QuickCreateSubmissionSuccess extends LightningElement {
    @api policy;
    @api isStatusPending = false;
    @api pendingMessage = null;

    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit'));
    }
}
