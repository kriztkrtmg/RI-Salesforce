import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import getPoliciesForAccount from '@salesforce/apex/RI_ProductOfferingsController.getPoliciesForAccount';
import hasQuoterushVisibility from '@salesforce/customPermission/RNG_Quoterush_Visibility';
import hasChangeRecordTypePermission from '@salesforce/customPermission/RNG_Change_Record_Type';
import hasDeleteButtonPermission from '@salesforce/customPermission/RNG_Delete_Button_Visibility';

// Policy fields
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import ANNUALIZED_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Annualized_Premium__c';
import INITIAL_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import POLICY_ISSUING_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';

// Account fields
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNT_OWNER_FIELD from '@salesforce/schema/Account.Owner.Name';

const POLICY_FIELDS = [
    POLICY_TYPE_FIELD,
    STATUS_FIELD,
    EFFECTIVE_DATE_FIELD,
    ACCOUNT_FIELD,
    ANNUALIZED_PREMIUM_FIELD,
    INITIAL_PREMIUM_FIELD,
    POLICY_ISSUING_STATE_FIELD,
    DEPARTMENT_FIELD,
    'VRNA__Policy__c.VRNA__Account__r.Name',
    'VRNA__Policy__c.VRNA__Account__r.Owner.Name',
    'VRNA__Policy__c.VRNA__Account__r.VRNA__Date_First_Policy_Written__c',
    'VRNA__Policy__c.VRNA__Account__r.CreatedDate',
    'VRNA__Policy__c.VRNA__Account__r.Customer_Tier__c',
    'VRNA__Policy__c.VRNA__Account__r.Creation_Source__c',
    'VRNA__Policy__c.RecordType.Name'
];

export default class RiPolicyHeader extends NavigationMixin(LightningElement) {
    @api recordId;
    
    policyRecord;
    error;
    accountPolicies = [];
    isDropdownOpen = false;
    isCallModalOpen = false;
    isEmailModalOpen = false;
    isExploreMarketsModalOpen = false;
    isSendProposalModalOpen = false;
    accountId;

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.policyRecord = data;
            this.error = undefined;
            this.accountId = getFieldValue(this.policyRecord, ACCOUNT_FIELD);
        } else if (error) {
            this.error = error;
            this.policyRecord = undefined;
            this.accountId = undefined;
        }
    }

    @wire(getPoliciesForAccount, { recordId: '$recordId' })
    wiredPolicies({ error, data }) {
        if (data) {
            this.accountPolicies = data;
        } else if (error) {
            console.error('Error fetching policies', error);
            this.accountPolicies = [];
        }
    }

    // Getters for policy fields
    get policyType() {
        return getFieldValue(this.policyRecord, POLICY_TYPE_FIELD) || 'Homeowners';
    }

    get status() {
        return getFieldValue(this.policyRecord, STATUS_FIELD) || 'Pre-Qualification';
    }

    get effectiveDate() {
        const date = getFieldValue(this.policyRecord, EFFECTIVE_DATE_FIELD);
        if (date) {
            return new Date(date).toLocaleDateString('en-US', { 
                day: 'numeric', 
                month: 'long', 
                year: 'numeric' 
            });
        }
        return '-';
    }

    get accountName() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Name?.value || 'Andrew Gilbert';
    }

    get accountOwner() {
        return this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Owner?.value?.fields?.Name?.value || 'Mark Tawin';
    }

    get ownerInitials() {
        const owner = this.accountOwner;
        const names = owner.split(' ');
        return names.map(n => n[0]).join('');
    }

    get tier() {
        const customerTier = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Customer_Tier__c?.value;
        return customerTier || 'Silver';
    }

    get recordType() {
        return this.policyRecord?.fields?.RecordType?.value?.fields?.Name?.value || 'Prospective PL';
    }

    get leadSource() {
        const creationSource = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.Creation_Source__c?.value;
        return creationSource || 'Manual';
    }

    get customerSince() {
        // Use VRNA__Date_First_Policy_Written__c if available, otherwise use CreatedDate
        const firstPolicyDate = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.VRNA__Date_First_Policy_Written__c?.value;
        const createdDate = this.policyRecord?.fields?.VRNA__Account__r?.value?.fields?.CreatedDate?.value;
        
        const dateToUse = firstPolicyDate || createdDate;
        
        if (dateToUse) {
            return new Date(dateToUse).toLocaleDateString('en-US', {
                day: 'numeric',
                month: 'short',
                year: 'numeric'
            });
        }
        return '12 Jun, 2019';
    }

    get annualizedPremium() {
        const annualizedPremium = getFieldValue(this.policyRecord, ANNUALIZED_PREMIUM_FIELD);
        const initialPremium = getFieldValue(this.policyRecord, INITIAL_PREMIUM_FIELD);
        
        const premium = annualizedPremium || initialPremium;
        return premium ? `$${premium.toLocaleString()}` : '$0';
    }

    get policiesCount() {
        // Count policies with record type containing "Written" or "Remarket"
        return this.accountPolicies.filter(policy => {
            const recordTypeName = policy.RecordType?.Name;
            return recordTypeName && 
                   (recordTypeName.toLowerCase().includes('written') || 
                    recordTypeName.toLowerCase().includes('remarket'));
        }).length;
    }

    get opportunitiesCount() {
        // Count policies with record type containing "Prospective"
        return this.accountPolicies.filter(policy => {
            const recordTypeName = policy.RecordType?.Name;
            return recordTypeName && recordTypeName.toLowerCase().includes('prospective');
        }).length;
    }

    get policiesLabel() {
        // If there are any prospective policies, show "Opportunities"
        // If there are written/remarket policies, show "Policies"
        const hasProspective = this.opportunitiesCount > 0;
        const hasWritten = this.policiesCount > 0;
        
        if (hasProspective && hasWritten) {
            return 'Policies | Opportunities';
        } else if (hasProspective) {
            return 'Opportunities';
        } else {
            return 'Policies';
        }
    }

    get policiesDisplayValue() {
        const hasProspective = this.opportunitiesCount > 0;
        const hasWritten = this.policiesCount > 0;
        
        if (hasProspective && hasWritten) {
            return `${this.policiesCount} | ${this.opportunitiesCount}`;
        } else if (hasProspective) {
            return this.opportunitiesCount;
        } else {
            return this.policiesCount;
        }
    }

    get accountUrl() {
        const accountId = getFieldValue(this.policyRecord, ACCOUNT_FIELD);
        return accountId ? `/${accountId}` : '#';
    }

    // Helper to check if record type contains text
    get isProspective() {
        const recordTypeName = this.recordType;
        return recordTypeName && recordTypeName.toLowerCase().includes('prospective');
    }

    get isWritten() {
        const recordTypeName = this.recordType;
        return recordTypeName && recordTypeName.toLowerCase().includes('written');
    }

    // PROSPECTIVE BUTTONS
    get showSendIntakeForm() {
        return this.isProspective && (this.status === 'Pre-Qualification' || this.status === 'Pending');
    }

    get showStartQuoting() {
        return this.isProspective && (this.status === 'Pre-Qualification' || this.status === 'Pending');
    }

    get showSendProposal() {
        return this.isProspective && (this.status === 'Proposal' || this.status === 'Quoting');
    }

    get showWon() {
        return this.isProspective && (this.status === 'Proposal' || this.status === 'Quoting' || this.status === 'Pending');
    }

    get showLost() {
        return this.isProspective && (this.status === 'Proposal' || this.status === 'Quoting' || this.status === 'Pending');
    }

    // WRITTEN BUTTONS
    get showRenewPolicy() {
        return this.isWritten && 
               this.status !== 'Cancelled' && 
               this.status !== 'Pending Cancellation' && 
               this.status !== 'Flat Cancelled' && 
               this.status !== 'Non-Renewed';
    }

    get showRemarket() {
        return this.isWritten && (
            this.status === 'Pending Cancellation' || 
            this.status === 'Cancelled' || 
            this.status === 'Flat Cancelled' || 
            this.status === 'Non-Renewed'
        );
    }

    get showPolicyChange() {
        return this.isWritten;
    }

    get showIssueDocuments() {
        return this.isWritten;
    }

    // Primary button logic - the dark blue highlighted button
    get primaryButton() {
        if (this.isProspective) {
            if (this.status === 'Pre-Qualification' || this.status === 'Pending') {
                return 'Send Intake Form';
            } else if (this.status === 'Proposal' || this.status === 'Quoting') {
                return 'Send Proposal';
            }
        } else if (this.isWritten) {
            if (this.showRemarket) {
                return 'Remarket';
            } else if (this.showRenewPolicy) {
                return 'Renew Policy';
            }
        }
        return null;
    }

    // Button class getters
    get sendIntakeFormClass() {
        return this.primaryButton === 'Send Intake Form' ? 'btn-primary-dark' : 'btn-primary';
    }

    get sendProposalClass() {
        return this.primaryButton === 'Send Proposal' ? 'btn-primary-dark' : 'btn-primary';
    }

    get renewPolicyClass() {
        return this.primaryButton === 'Renew Policy' ? 'btn-primary-dark' : 'btn-primary';
    }

    get remarketClass() {
        return this.primaryButton === 'Remarket' ? 'btn-primary-dark' : 'btn-primary';
    }

    get issueDocumentsClass() {
        return this.showPolicyChange ? 'btn-secondary-right' : 'btn-secondary-left';
    }

    // MORE ACTIONS DROPDOWN VISIBILITY
    // Prospective Actions
    get showInsertBilling() {
        return (this.status === 'Pending' || this.status === 'Written (Sold)') && 
               this.isProspective;
    }

    get showPolicySubmissionRequest() {
        return this.isProspective;
    }

    get showSendAgentFeeConsent() {
        return this.status === 'Pending' && this.isProspective;
    }

    get showQuoteAssist() {
        const excludedStatuses = ['Pending', 'Not Written (Not Sold)', 'Flat Cancelled'];
        return this.isProspective && !excludedStatuses.includes(this.status);
    }

    // Written Actions
    get showCreateComplianceTask() {
        return this.isWritten;
    }

    get showClaimPolicy() {
        return this.isWritten;
    }

    // Common Actions
    get showAcordApplication() {
        return true; // Always show
    }

    get showAcordCancellation() {
        return true; // Always show
    }

    get showQuoteViaQuoteRush() {
        const issuingState = getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD);
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
        
        return issuingState === 'FL' && department === 'Personal' && hasQuoterushVisibility;
    }

    get showSyncQuoteRush() {
        const issuingState = getFieldValue(this.policyRecord, POLICY_ISSUING_STATE_FIELD);
        const department = getFieldValue(this.policyRecord, DEPARTMENT_FIELD);
        const policyType = getFieldValue(this.policyRecord, POLICY_TYPE_FIELD);
        
        // Check if policy type is one of: Homeowners, Renters, Condominium, or Dwelling Fire
        const validPolicyTypes = ['Homeowners', 'Renters', 'Condominium', 'Dwelling Fire'];
        const isValidPolicyType = validPolicyTypes.includes(policyType);
        
        return department === 'Personal' && 
               issuingState === 'FL' && 
               hasQuoterushVisibility && 
               isValidPolicyType;
    }

    get showChangeRecordType() {
        return hasChangeRecordTypePermission;
    }

    get showDelete() {
        return hasDeleteButtonPermission;
    }

    // Dropdown toggle
    toggleDropdown() {
        this.isDropdownOpen = !this.isDropdownOpen;
    }

    // Close dropdown when clicking outside
    connectedCallback() {
        this.template.addEventListener('click', this.handleClickOutside.bind(this));
    }

    disconnectedCallback() {
        this.template.removeEventListener('click', this.handleClickOutside.bind(this));
    }

    handleClickOutside(event) {
        const dropdown = this.template.querySelector('.more-actions');
        if (dropdown && !dropdown.contains(event.target)) {
            this.isDropdownOpen = false;
        }
    }

    // Button handlers - PROSPECTIVE
    handleSendIntakeForm() {
        // Navigate to Account's Send Outreach Quick Action
        if (this.accountId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__webPage',
                attributes: {
                    url: `/lightning/action/quick/Account.Send_Outreach?objectApiName=Account&context=RECORD_DETAIL&recordId=${this.accountId}`
                }
            });
        }
    }

    handleSendProposal() {
        // Open Send Proposal modal
        this.isSendProposalModalOpen = true;
    }

    handleStartQuoting() {
        // Open Explore Markets modal with Market Access Table
        this.isExploreMarketsModalOpen = true;
    }

    handleWon() {
        // TODO: Update policy status to Won
        console.log('Won clicked - recordId:', this.recordId);
        alert('Won functionality coming soon - will update status to Written (Sold)');
    }

    handleLost() {
        // TODO: Update policy status to Lost
        console.log('Lost clicked - recordId:', this.recordId);
        alert('Lost functionality coming soon - will update status to Not Written (Not Sold)');
    }

    // Button handlers - WRITTEN
    handleRenewPolicy() {
        // RI Renew Quick Action (opens rI_RenewRewriteModalLWC)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.RI_Renew?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    handleRemarket() {
        // Remarket Quick Action (opens ri_RemarketAction)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.Remarket?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    handlePolicyChange() {
        // TODO: Policy Change action
        console.log('Policy Change clicked - recordId:', this.recordId);
        alert('Policy Change functionality coming soon');
    }

    handleIssueDocuments() {
        // TODO: Issue Documents action
        console.log('Issue Documents clicked - recordId:', this.recordId);
        alert('Issue Documents functionality coming soon');
    }

    // MORE ACTIONS HANDLERS
    handleInsertBilling() {
        this.isDropdownOpen = false;
        // Custom Button - navigate to Visualforce page
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/apex/VRAS__InsertBilling?id=${this.recordId}`
            }
        });
    }

    handlePolicySubmissionRequest() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Policy_Submission_Request');
    }

    handleSendAgentFeeConsent() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Send_Agent_Fee_Consent_Form');
    }

    handleQuoteAssist() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Quote_Assist');
    }

    handleCreateComplianceTask() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Create_Compliance_Task');
    }

    handleClaimPolicy() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Claim_this_Policy');
    }

    handleAcordApplication() {
        this.isDropdownOpen = false;
        // Custom Button - navigate to Visualforce page (Veruna_AcordApplication)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/apex/VRNA__Veruna_AcordApplication?id=${this.recordId}`
            }
        });
    }

    handleAcordCancellation() {
        this.isDropdownOpen = false;
        // Custom Button - navigate to Visualforce page (VerunaAcordCancellationPage)
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/apex/VRNA__VerunaAcordCancellationPage?id=${this.recordId}`
            }
        });
    }

    handleQuoteViaQuoteRush() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Quote_via_QuoteRush');
    }

    handleSyncQuoteRush() {
        this.isDropdownOpen = false;
        this.invokeQuickAction('Sync_with_QuoteRush');
    }

    handleChangeRecordType() {
        this.isDropdownOpen = false;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        });
    }

    handleDelete() {
        this.isDropdownOpen = false;
        if (confirm('Are you sure you want to delete this policy?')) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.recordId,
                    objectApiName: 'VRNA__Policy__c',
                    actionName: 'delete'
                }
            });
        }
    }

    // Helper method to invoke Quick Actions using NavigationMixin
    invokeQuickAction(actionName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.${actionName}?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    // Modal handlers for Call and Email
    handleCallClick() {
        this.isCallModalOpen = true;
    }

    handleCloseCallModal() {
        this.isCallModalOpen = false;
    }

    handleEmailClick() {
        this.isEmailModalOpen = true;
    }

    handleCloseEmailModal() {
        this.isEmailModalOpen = false;
    }

    // Modal handler for Explore Markets
    handleCloseExploreMarketsModal() {
        this.isExploreMarketsModalOpen = false;
    }

    // Modal handler for Send Proposal
    handleCloseSendProposalModal() {
        this.isSendProposalModalOpen = false;
    }
}
