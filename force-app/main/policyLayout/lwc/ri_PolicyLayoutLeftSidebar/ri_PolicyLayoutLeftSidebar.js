import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRawPolicies from '@salesforce/apex/RI_LinkedPolicySummaryController.getRawPolicies';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import {
    isPolicyExpired,
    isPolicyExpiring,
    setPolicyStatus,
    hasWrittenSoldStatus,
    STATUS_EXPIRING,
    STATUS_ACTIVE,
    STATUS_EXPIRED
} from 'c/policyUtils';
import { getActivePolicies, getCancelledPolicies } from 'c/policyUtils';

const ACCOUNT_TYPE_FIELD = 'VRNA__Policy__c.VRNA__Account__r.RecordType.Name';

/**
 * Main Left Sidebar Component
 * Orchestrates data fetching and passes data to child widget components
 */
export default class RiPolicyLayoutLeftSidebar extends LightningElement {
    @api recordId; // Current Policy Id
    @track accountId;
    @track accountType;
    @track policies = [];
    @track opportunities = [];
    @track isLoading = false;
    @track isAddPolicyModalOpen = false;
    @track flowApiName;
    @track flowInputVariables = [];
    wiredDataResult;

    // Internal collapse states (initialized as collapsed)
    _policiesCollapsed = false;
    _opportunitiesCollapsed = false;

    @api
    get policiesCollapsed() {
        return this._policiesCollapsed;
    }
    set policiesCollapsed(value) {
        this._policiesCollapsed = value;
    }

    @api
    get opportunitiesCollapsed() {
        return this._opportunitiesCollapsed;
    }
    set opportunitiesCollapsed(value) {
        this._opportunitiesCollapsed = value;
    }

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_FIELD, ACCOUNT_TYPE_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
            
            // Safely get accountType with null checks
            const accountRelationship = data.fields.VRNA__Account__r?.value;
            if (accountRelationship?.fields?.RecordType?.value?.fields?.Name?.value) {
                this.accountType = accountRelationship.fields.RecordType.value.fields.Name.value;
            } else {
                this.accountType = null;
            }
            
            // Set flow API name based on account type, default to Personal if account type is not accessible
            if (this.accountType && this.accountType.toLowerCase().includes('business')) {
                this.flowApiName = 'Veruna_Commercial_Track';
            } else {
                this.flowApiName = 'Veruna_Personal_Track';
            }
        } else if (error) {
            console.error('Error retrieving accountId from policy:', error);
            this.accountId = undefined;
            this.accountType = null;
        }
    }

    @wire(getRawPolicies, { accountId: '$accountId' })
    wiredData(result) {
        this.wiredDataResult = result;
        
        if (result.data) {
            this.isLoading = false;
            // Process raw policies - categorize, set status, and sort
            const categorized = this.categorizePolicies(result.data || []);
            
            // Filter out the current policy record from both policies and opportunities
            this.policies = (categorized.policies || []).filter(policy => {
                const policyId = policy.id || policy.Id;
                return policyId !== this.recordId;
            });
            this.opportunities = (categorized.opportunities || []).filter(opportunity => {
                const opportunityId = opportunity.id || opportunity.Id;
                return opportunityId !== this.recordId;
            });
        } else if (result.error) {
            console.error('Error fetching data:', result.error);
            console.error('Error details:', JSON.stringify(result.error, null, 2));
            this.policies = [];
            this.opportunities = [];
            this.isLoading = false;
        } else {
            this.isLoading = true;
        }
    }

    /**
     * Categorizes policies into policies, opportunities, and policy info (moved from Apex)
     */
    categorizePolicies(allPolicies) {
        const policies = [];
        const opportunities = [];
        const today = new Date();
        today.setHours(0, 0, 0, 0);

        // First pass: Build superseded chain map
        const supersededChainMap = this.buildSupersededChainMap(allPolicies);

        for (const policy of allPolicies) {
            const recordTypeDevName = policy.RecordType?.DeveloperName || '';
            const originalStatus = policy.VRNA__Status__c || '';
            
            // Filter out AOR Prospect status from both policies and opportunities
            if (originalStatus === 'AOR Prospect') {
                continue;
            }

            // Hide Non-Renewed policies if they have a superseded Remarket policy
            if (originalStatus === 'Non-Renewed' && this.hasSupersededRemarketPolicy(policy, allPolicies, supersededChainMap)) {
                continue;
            }

            // Skip policies that are superseded by another policy
            // Exception: If the final policy in chain is Remarket, keep the previous one too
            if (this.shouldSkipSupersededPolicy(policy, supersededChainMap)) {
                continue;
            }
            
            const display = this.createPolicyDisplay(policy);

            // Check if this is a Remarket policy
            const isRemarketPolicy = recordTypeDevName && recordTypeDevName.startsWith('Remarket');
            
            // Process as policy if it matches criteria
            if (this.isWrittenPolicy(policy, recordTypeDevName, originalStatus)) {
                // Skip expired policies entirely (don't show them at all)
                // Exception: Show cancelled/non-renewed policies even if expired (for cancelled tab)
                const isExpired = isPolicyExpired(policy, today);
                const isSpecialStatus = originalStatus === 'Cancelled' || 
                                       originalStatus === 'Flat Cancelled' || 
                                       originalStatus === 'Pending Cancellation' ||
                                       originalStatus === 'Non-Renewed';
                
                const remarketStatuses = ['Pending', 'Proposal', 'Submission to Carrier(s)', 'Quoting', 'Policy Review', 'Renewal Prep', 'Not Written (Not Sold)'];
                const isRemarketStatus = isRemarketPolicy && originalStatus && remarketStatuses.includes(originalStatus);
                
                if (isExpired && !isSpecialStatus && !isRemarketStatus) {
                    continue; // Skip this expired policy
                }
                
                // Preserve special statuses - don't override them
                if (isSpecialStatus) {
                    display.status = originalStatus;
                } else if (isRemarketPolicy) {
                    // For Remarket policies, preserve original status instead of setting to "Remarket"
                    display.status = originalStatus;
                } else {
                    // Set status based on expiration date for other policies
                    this.setPolicyStatus(display, policy, today, recordTypeDevName);
                }
                policies.push(display);
            }
            // Process as opportunity if it matches criteria (Prospective or Remarket)
            // This includes ALL statuses for these record types, including "Not Written (Not Sold)"
            // Explicitly check both Prospective and Remarket record types
            const isProspective = this.isProspectiveOpportunity(recordTypeDevName);
            if (isProspective || isRemarketPolicy) {
                // Preserve original status (including "Not Written (Not Sold)") for opportunities
                // The opportunities widget will categorize them into Remarket/Prospective tabs based on recordTypeDevName
                // Ensure recordTypeDevName is preserved for proper categorization
                opportunities.push(display);
            }
        }

        // Note: Sorting is now handled by child components via utility modules
        return { policies, opportunities, policyInfo: [] };
    }

    /**
     * Builds a map of policy chains based on superseded relationships
     * Returns a map where key is policyId and value is the final policy in the chain
     */
    buildSupersededChainMap(allPolicies) {
        const chainMap = new Map();
        
        for (const policy of allPolicies) {
            if (policy.VRNA__Superseded_By__c) {
                // Find the final policy in the chain
                let finalPolicy = this.findFinalPolicyInChain(policy, allPolicies);
                chainMap.set(policy.Id, finalPolicy);
            }
        }
        
        return chainMap;
    }

    /**
     * Finds the final policy in a superseded chain
     */
    findFinalPolicyInChain(startPolicy, allPolicies) {
        let current = startPolicy;
        const visited = new Set(); // Prevent infinite loops
        
        while (current.VRNA__Superseded_By__c && !visited.has(current.Id)) {
            visited.add(current.Id);
            const nextPolicy = allPolicies.find(p => p.Id === current.VRNA__Superseded_By__c);
            if (!nextPolicy) {
                break;
            }
            current = nextPolicy;
        }
        
        return current;
    }

    /**
     * Checks if a Non-Renewed policy has a superseded Remarket policy
     * If it does, the Non-Renewed policy should be hidden
     */
    hasSupersededRemarketPolicy(policy, allPolicies, supersededChainMap) {
        // If this policy doesn't have a superseded policy, return false
        if (!policy.VRNA__Superseded_By__c) {
            return false;
        }
        
        // Get the final policy in the chain
        const finalPolicy = supersededChainMap.get(policy.Id);
        if (!finalPolicy) {
            return false;
        }
        
        // Check if the final policy is a Remarket record type
        const finalRecordType = finalPolicy.RecordType?.DeveloperName || '';
        if (finalRecordType.startsWith('Remarket')) {
            return true; // Non-Renewed policy has a superseded Remarket policy
        }
        
        return false;
    }

    /**
     * Determines if a superseded policy should be skipped from display
     * Exception: If the final policy in chain is Remarket, show the previous one too
     */
    shouldSkipSupersededPolicy(policy, supersededChainMap) {
        // If this policy is not superseded by anything, don't skip it
        if (!policy.VRNA__Superseded_By__c) {
            return false;
        }
        
        // Get the final policy in the chain
        const finalPolicy = supersededChainMap.get(policy.Id);
        if (!finalPolicy) {
            return false;
        }
        
        // If the final policy is a Remarket record type
        const finalRecordType = finalPolicy.RecordType?.DeveloperName || '';
        if (finalRecordType.startsWith('Remarket')) {
            // Check if this policy is the immediate predecessor to the final remarket policy
            if (policy.VRNA__Superseded_By__c === finalPolicy.Id) {
                // This is the policy immediately before the Remarket - show it
                return false;
            }
        }
        
        // Skip this superseded policy
        return true;
    }

    /**
     * Creates a PolicyDisplay object from a policy record
     */
    createPolicyDisplay(policy) {
        let policyType = policy.VRNA__Policy_Type__c || '';
        if (policy.VRNA__Package_Type__c && policy.VRNA__Package_Type__c !== 'MonoLine') {
            policyType = `${policy.VRNA__Package_Type__c} - ${policyType}`;
        }

        return {
            id: policy.Id,
            name: policy.Name,
            policyType: policyType,
            status: policy.VRNA__Status__c || '',
            originalStatus: policy.VRNA__Status__c || '', // Store original status for filtering
            effectiveDate: policy.VRNA__Effective_Date__c || null,
            expirationDate: policy.VRNA__Expiration_Date__c || null,
            cancellationDate: policy.VRNA__Cancellation_Date__c || null,
            targetPremium: policy.VRNA__Target_Premium__c || 0,
            initialPremium: policy.VRNA__Initial_Premium_Amount__c || 0,
            currentAnnualPremium: policy.VRNA__Current_Annual_Premium__c || 0,
            link: `/${policy.Id}`, // Relative URL works in Salesforce
            quoteCount: 0,
            documentRequestCount: 0,
            claimCount: 0,
            changeRequestCount: 0,
            openTasksCount: 0,
            crossSell: policy.Cross_Sell__c || false,
            riskAddressStreet: policy.Risk_Address__Street__s || null,
            department: policy.VRNA__Department__c || null,
            recordTypeDevName: policy.RecordType?.DeveloperName || '',
        };
    }

    /**
     * Determines if a policy should be shown in Policies section
     */
    isWrittenPolicy(policy, recordTypeDevName, status) {
        if (!recordTypeDevName) {
            return false;
        }
        
        // Check if it's a Written record type (these are active policies) - show all regardless of status
        if (recordTypeDevName.startsWith('Written')) {
            return true;
        }
        
        // Check if it's Remarket record type
        // Only include Remarket policies in Policies Widget if they have Written (Sold) status
        // All other Remarket policies should go to Opportunities Widget
        if (recordTypeDevName.startsWith('Remarket')) {
            // Include Remarket policies with Written (Sold) status only
            if (hasWrittenSoldStatus(policy)) {
                return true;
            }
            // All other Remarket policies go to opportunities, not policies
            return false;
        }
        
        return false;
    }


    /**
     * Checks if record type is Prospective
     */
    isProspectiveOpportunity(recordTypeDevName) {
        return recordTypeDevName && recordTypeDevName.startsWith('Prospective');
    }

    /**
     * Sets the status for a policy display (Expired, Expiring, or Active)
     * Note: Expired Written policies are filtered out before this method is called
     */
    setPolicyStatus(display, policy, today, recordTypeDevName) {
        if (isPolicyExpired(policy, today)) {
            display.status = STATUS_EXPIRED;
        } else if (isPolicyExpiring(policy, today)) {
            display.status = STATUS_EXPIRING;
        } else {
            display.status = STATUS_ACTIVE;
        }
    }
    /**
     * Refreshes the wired data
     */
    async refreshData() {
        try {
            await refreshApex(this.wiredDataResult);
        } catch (error) {
            console.error('Error refreshing data:', error);
        }
    }

    /**
     * Handles add policy click - opens the appropriate flow based on account type
     */
    handleAddOpportunity() {
        if (!this.accountId) {
            this.showToast('Error', 'Unable to access Account information. Please ensure you have the necessary permissions.', 'error');
            return;
        }
        this.isAddPolicyModalOpen = true;
        this.flowInputVariables = [
            { name: 'varAccountID', type: 'String', value: this.accountId },
            { name: 'varAccountRecord', type: 'SObject', value: this.accountId },
            { name: 'trigger_source', type: 'String', value: 'PolicyQuickAdd' }
        ];
    }

    /**
     * Handles flow status change
     */
    handleFlowStatusChange(event) {
        if (event.detail.status === 'FINISHED' || event.detail.status === 'FINISHED_SCREEN') {
            this.isAddPolicyModalOpen = false;
            this.refreshData();
            this.showToast('Policy Added', 'The policy has been added successfully', 'success');
        }
    }

    /**
     * Handles closing the add policy modal
     */
    handleAddPolicyModalClose() {
        this.isAddPolicyModalOpen = false;
    }

    /**
     * Shows a toast message
     */
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    /**
     * Handle toggle policies section
     */
     handleTogglePolicies() {
        this._policiesCollapsed = !this._policiesCollapsed;
        this.dispatchEvent(new CustomEvent('togglepolicies'));
    }

    /**
     * Handle toggle opportunities section
     */
    handleToggleOpportunities() {
        this._opportunitiesCollapsed = !this._opportunitiesCollapsed;
        this.dispatchEvent(new CustomEvent('toggleopportunities'));
    }

    /**
     * Get chevron icon for policies
     */
    get policiesChevron() {
        return this._policiesCollapsed ? 'utility:chevrondown' : 'utility:chevronup';
    }

    /**
     * Get chevron icon for opportunities
     */
    get opportunitiesChevron() {
        return this._opportunitiesCollapsed ? 'utility:chevrondown' : 'utility:chevronup';
    }

    /**
     * Get total policies count
     * This should match the sum of Active + Cancelled counts shown in the widget tabs
     * Uses the same filtering logic as the widget to ensure consistency
     */
    get policiesCount() {
        if (!this.policies || this.policies.length === 0) {
            return 0;
        }
        // Use the same filtering logic as the widget to calculate counts
        const activePolicies = getActivePolicies(this.policies);
        const cancelledPolicies = getCancelledPolicies(this.policies);
        return activePolicies.length + cancelledPolicies.length;
    }

    /**
     * Get total opportunities count
     */
    get opportunitiesCount() {
        return this.opportunities.length;
    }
}