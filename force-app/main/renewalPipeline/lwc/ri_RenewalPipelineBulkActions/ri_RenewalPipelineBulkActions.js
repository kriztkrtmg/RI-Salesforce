/**
 * @description       : Bulk actions component for renewal pipeline
 * @author            : Kishan
 * @group             : Renewal Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
**/
import { LightningElement, api } from 'lwc';

export default class ri_RenewalPipelineBulkActions extends LightningElement {
    @api category;

    // get isRenewedCategory() {
    //     return this.category == 'renewed';
    // }

    handleSendPortalLink() {
        this.dispatchEvent(new CustomEvent('sendportallink'));
    }
    // handleBulkUpdateFollowUp() {
    //     this.dispatchEvent(new CustomEvent('bulkupdatefollowup'));
    // }
}
