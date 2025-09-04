import { LightningElement, api, track } from 'lwc';

export default class RiDuplicateAccountCheck extends LightningElement {
    @api hasDuplicate = false;
    @api duplicateAccount = null;
    @api duplicatePolicies = [];
    
    // Policy selection tracking
    @track selectedPolicyId = null;
    @track selectedPolicy = null;

    handlePolicyPillClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            // If clicking the same policy, deselect it
            if (this.selectedPolicyId === policyId) {
                this.deselectPolicy();
            } else {
                this.selectedPolicyId = policyId;
                this.selectPolicy();
            }
        }
    }

    selectPolicy() {
        try {
            // Find the selected policy from the duplicatePolicies array
            const selectedPolicy = this.duplicatePolicies.find(policy => policy && policy.Id === this.selectedPolicyId);

            if (!selectedPolicy) {
                console.error('Selected policy not found');
                return;
            }

            this.selectedPolicy = selectedPolicy;
            console.log('Selected policy:', this.selectedPolicy);
            
            // Get the account associated with this policy for contact information
            const associatedAccount = this.duplicateAccount;
            
            // Dispatch event to parent component with both policy and account data
            this.dispatchEvent(new CustomEvent('policyselected', {
                detail: { 
                    selectedPolicy: this.selectedPolicy,
                    associatedAccount: associatedAccount
                }
            }));
        } catch (error) {
            console.error('Error selecting policy:', error);
        }
    }

    deselectPolicy() {
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        console.log('Policy deselected');
        
        // Dispatch event to parent component
        this.dispatchEvent(new CustomEvent('policydeselected'));
    }

    get duplicateAccountDisplay() {
        if (!this.duplicateAccount) return null;
        
        const account = this.duplicateAccount;
        return {
            name: account?.Name || 'N/A',
            recordType: account?.RecordType?.Name || 'N/A',
            email: account?.VRNA__Email__c || 'N/A',
            phone: account?.Phone || account?.VRNA__Cell_Phone__c || 'N/A',
            address: this.formatAddress(account),
            accountManager: account?.VRNA__Account_Manager__c || 'N/A',
            producer: account?.VRNA__Primary_Producer__c || 'N/A'
        };
    }

    formatAddress(account) {
        if (!account) return 'N/A';
        
        const parts = [
            account.ShippingStreet,
            account.ShippingCity,
            account.ShippingState,
            account.ShippingPostalCode,
            account.ShippingCountry
        ].filter(part => part);
        
        return parts.length > 0 ? parts.join(', ') : 'N/A';
    }

    get policyTypePills() {
        if (!this.duplicatePolicies || this.duplicatePolicies.length === 0) return [];
        
        // Group policies by type and include policy ID for selection
        const policyTypeMap = new Map();
        this.duplicatePolicies.forEach(policy => {
            if (policy && policy.VRNA__Policy_Type__c) {
                if (!policyTypeMap.has(policy.VRNA__Policy_Type__c)) {
                    policyTypeMap.set(policy.VRNA__Policy_Type__c, []);
                }
                policyTypeMap.get(policy.VRNA__Policy_Type__c).push(policy);
            }
        });
        
        return Array.from(policyTypeMap.entries()).map(([type, policies]) => ({
            label: type,
            value: type,
            policies: policies,
            // Check if any policy of this type is selected
            isSelected: policies.some(policy => policy && policy.Id === this.selectedPolicyId),
            // Pre-computed CSS class to avoid complex HTML expressions
            cssClass: policies.some(policy => policy && policy.Id === this.selectedPolicyId) ? 'policy-pill selected' : 'policy-pill',
            // Pre-computed policy ID to avoid computed property access in template
            policyId: policies[0]?.Id || ''
        }));
    }

    // Method to get selected policy data (for parent component)
    @api
    getSelectedPolicy() {
        return this.selectedPolicy;
    }

    // Method to clear selection (for parent component)
    @api
    clearSelection() {
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        
        // Dispatch event to parent component to clear policy fields
        this.dispatchEvent(new CustomEvent('policydeselected'));
    }
}
