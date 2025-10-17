import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getComplianceAuditRecordId from '@salesforce/apex/RI_ComplianceAuditApprovalController.getComplianceAuditRecordId';
import hasProcessInstanceWorkItem from '@salesforce/apex/RI_ComplianceAuditApprovalController.hasProcessInstanceWorkItem';

export default class Ri_ComplianceAuditApproval extends NavigationMixin(LightningElement) {
    @api recordId;
    complianceAuditRecordId;
    activeWorkItem = false;

    @wire(getComplianceAuditRecordId, { complianceAuditTaskId : '$recordId' })
    wiredProcessInstanceWorkItem({ error, data }) {
        if (data) {
            this.complianceAuditRecordId = data;
            this.hasActiveWorkItem();
        } else if (error) {
            this.activeWorkItem = false;
        }
    }

    hasActiveWorkItem() {
        if (!this.complianceAuditRecordId) {
            return;
        }
        try {
            this.activeWorkItem = hasProcessInstanceWorkItem({ complianceAuditRecordId: this.complianceAuditRecordId });
        } catch (error) {
            this.activeWorkItem = false;
        }
    }

    handleLaunchApproval() {
        this[NavigationMixin.Navigate]({
            attributes: {
                actionName: 'view',
                recordId: this.complianceAuditRecordId
            },
            type: 'standard__recordPage'
        });
    }
}