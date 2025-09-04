import { LightningElement, api, track } from 'lwc';

export default class RiDuplicateAccountCheck extends LightningElement {
    @api hasDuplicate = false;
    @api duplicateAccount = null;
    @api duplicatePolicies = [];
    
    // Account selection tracking
    @track isAccountSelected = false;
    
    // Policy selection tracking
    @track selectedPolicyId = null;
    @track selectedPolicy = null;

    handleAccountPillClick() {
        if (this.isAccountSelected) {
            this.deselectAccount();
        } else {
            this.selectAccount();
        }
    }

    selectAccount() {
        this.isAccountSelected = true;
        console.log('Account selected:', this.duplicateAccount);
        
        // Dispatch event to parent component to prefill account fields
        this.dispatchEvent(new CustomEvent('accountselected', {
            detail: { 
                selectedAccount: this.duplicateAccount
            }
        }));
    }

    deselectAccount() {
        this.isAccountSelected = false;
        console.log('Account deselected');
        
        // Clear policy selection when account is deselected
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        
        // Dispatch event to parent component to clear all fields
        this.dispatchEvent(new CustomEvent('accountdeselected'));
    }

    handlePolicyPillClick(event) {
        // Only allow policy selection if account is selected
        if (!this.isAccountSelected) {
            console.log('Cannot select policy: account not selected');
            return;
        }
        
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
            
            // Dispatch event to parent component with policy data only
            this.dispatchEvent(new CustomEvent('policyselected', {
                detail: { 
                    selectedPolicy: this.selectedPolicy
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
            accountManager: account?.VRNA__Account_Manager__r?.Name || account?.VRNA__Account_Manager__c || 'N/A',
            producer: account?.VRNA__Primary_Producer__r?.Name || account?.VRNA__Primary_Producer__c || 'N/A'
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

    get accountPillClass() {
        return this.isAccountSelected ? 'account-pill selected' : 'account-pill';
    }

    get policyList() {
        if (!this.duplicatePolicies || this.duplicatePolicies.length === 0) return [];
        
        return this.duplicatePolicies.map(policy => ({
            id: policy.Id,
            name: policy.Name,
            expirationDate: policy.VRNA__Expiration_Date__c || 'N/A',
            displayText: this.formatPolicyDisplay(policy),
            isSelected: this.selectedPolicyId === policy.Id,
            useButtonClass: this.isAccountSelected 
                ? (this.selectedPolicyId === policy.Id ? 'policy-use-button selected' : 'policy-use-button')
                : 'policy-use-button disabled'
        }));
    }

    formatPolicyDisplay(policy) {
        const policyType = policy.VRNA__Policy_Type__c;
        const expirationDate = policy.VRNA__Expiration_Date__c;
        
        if (expirationDate) {
            // Format the date to be more readable
            const date = new Date(expirationDate);
            const formattedDate = date.toLocaleDateString('en-US', {
                month: 'short',
                day: 'numeric',
                year: 'numeric'
            });
            return `${policyType}: ${formattedDate}`;
        } else {
            return `Exp: N/A`;
        }
    }

    // Method to check if a specific policy is selected
    isPolicySelected(policyId) {
        return this.selectedPolicyId === policyId;
    }

    // Method to get selected policy data (for parent component)
    @api
    getSelectedPolicy() {
        return this.selectedPolicy;
    }

    // Method to clear selection (for parent component)
    @api
    clearSelection() {
        this.isAccountSelected = false;
        this.selectedPolicyId = null;
        this.selectedPolicy = null;
        
        // Dispatch event to parent component to clear all fields
        this.dispatchEvent(new CustomEvent('accountdeselected'));
    }
}
