import { LightningElement, api, track } from 'lwc';

export default class RiDuplicateAccountCheck extends LightningElement {
    @api hasDuplicate = false;
    @api duplicateAccount = null;
    @api duplicatePolicies = [];
    
    // Account selection tracking
    @track isAccountSelected = false;
    
    // Policy selection tracking (for compatibility)
    @track selectedPolicyId = null;
    @track selectedPolicy = null;
    @track policyExists = false;
    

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
        
        // Dispatch event to parent component to open account selection flow
        this.dispatchEvent(new CustomEvent('openaccountselection', {
            detail: { 
                preselectedAccountId: this.duplicateAccount.Id,
                preselectedAccount: this.duplicateAccount
            }
        }));
    }

    deselectAccount() {
        this.isAccountSelected = false;
        console.log('Account deselected');
        
        // Dispatch event to parent component to clear all fields
        this.dispatchEvent(new CustomEvent('accountdeselected'));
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
        this.policyExists = true;
        
        // Filter policies to only show Prospective and Remarket record types (excluding LOB) and exclude CCV policies
        const filteredPolicies = this.duplicatePolicies.filter(policy => {
            const recordTypeName = policy.RecordType?.Name || '';
            const ccvPolicy = policy.CCV_Policy__c || false;
            
            // Apply the same filter as in account selection flow
            return (recordTypeName.startsWith('Prospective') || recordTypeName.startsWith('Remarket')) 
                   && !recordTypeName.includes('LOB')
                   && ccvPolicy !== true;
        });
        
        // Sort policies alphabetically by name
        const sortedPolicies = filteredPolicies.sort((a, b) => {
            const nameA = (a.Name || '').toLowerCase();
            const nameB = (b.Name || '').toLowerCase();
            return nameA.localeCompare(nameB);
        });
        
        return sortedPolicies.map(policy => ({
            Id: policy.Id,
            displayText: policy.Name
        }));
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
