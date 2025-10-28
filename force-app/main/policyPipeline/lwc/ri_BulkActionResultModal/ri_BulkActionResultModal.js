/**
 * @description       : Bulk action result modal component
 * @author            : Kishan
 * @group             : Policy Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
**/

import { LightningElement, api, track } from 'lwc';

export default class Ri_BulkActionResultModal extends LightningElement {
    @api isOpen = false;
    @api result;
    
    @track processedPolicyResults = [];
    
    get totalSelected() {
        return this.result?.totalSelected || 0;
    }
    
    get successful() {
        return this.result?.successful || 0;
    }
    
    get failed() {
        return this.result?.failed || 0;
    }
    
    get resultMessage() {
        return this.result?.message || '';
    }
    
    get messageClass() {
        if (!this.result) return '';
        return this.result.success ? 'success-message' : 'error-message';
    }
    
    get hasPolicyResults() {
        return this.result?.policyResults && this.result.policyResults.length > 0;
    }
    
    get policyResults() {
        if (!this.hasPolicyResults) return [];
        
        return this.result.policyResults.map(policy => ({
            ...policy,
            resultClass: policy.success ? 'success' : 'error',
            statusIcon: policy.success ? 'utility:success' : 'utility:error',
            statusText: policy.success ? 'Success' : 'Failed',
            iconClass: policy.success ? 'status-icon success-icon' : 'status-icon error-icon'
        }));
    }
    
    get hasErrors() {
        return this.result?.errors && this.result.errors.length > 0;
    }
    
    get errors() {
        return this.result?.errors || [];
    }
    
    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}
