import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import getRawPolicies from '@salesforce/apex/RI_LinkedPolicySummaryController.getRawPolicies';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import RiAddPolicyOpportunityModal from 'c/ri_AddPolicyOpportunityModal';

export default class RiPolicyLayoutLeftSidebar extends LightningElement {
    @api recordId; // Current Policy Id
    @track accountId;
    @track policies = [];
    @track allPolicies = [];
    @track opportunities = [];
    @track allOpportunities = [];
    @track showAllPolicies = false;
    @track showAllOpportunities = false;
    wiredDataResult;

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
        } else if (error) {
            console.error('Error retrieving accountId from policy:', error);
            this.accountId = undefined;
        }
    }

    @track isLoading = false;

    @wire(getRawPolicies, { accountId: '$accountId' })
    wiredData(result) {
        this.wiredDataResult = result;
        
        if (result.data) {
            // Process raw policies in JavaScript - categorize, set status, and sort
            const categorized = this.categorizePolicies(result.data || []);
            
            // Store all processed policies and opportunities
            // Filter out the current policy record from both policies and opportunities (check both id and Id for safety)
            const filteredPolicies = (categorized.policies || []).filter(policy => {
                const policyId = policy.id || policy.Id;
                return policyId !== this.recordId;
            });
            const filteredOpportunities = (categorized.opportunities || []).filter(opportunity => {
                const opportunityId = opportunity.id || opportunity.Id;
                return opportunityId !== this.recordId;
            });
            this.allPolicies = this.processPolicies(filteredPolicies);
            this.allOpportunities = this.processOpportunities(filteredOpportunities);
            
            // Initially show only first 2 items
            this.showAllPolicies = false;
            this.showAllOpportunities = false;
            this.updateDisplayedItems();
            
            this.isLoading = false;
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

    // Constants matching Apex
    EXPIRING_DAYS_THRESHOLD = 30;
    STATUS_EXPIRING = 'Expiring';
    STATUS_ACTIVE = 'Active';
    STATUS_EXPIRED = 'Expired';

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

            // Process as policy if it matches criteria
            if (this.isWrittenPolicy(policy, recordTypeDevName, originalStatus)) {
                // Filter cancelled policies: only show if cancelled within 20 days
                if (originalStatus === 'Cancelled' || originalStatus === 'Flat Cancelled') {
                    if (!this.isCancelledWithinDays(policy, today, 20)) {
                        continue; // Skip cancelled policies older than 20 days
                    }
                }
                
                // Skip expired policies entirely (don't show them at all)
                // Exception: Show cancelled/non-renewed policies even if expired
                const isExpired = this.isPolicyExpired(policy, today);
                const isSpecialStatus = originalStatus === 'Cancelled' || 
                                       originalStatus === 'Flat Cancelled' || 
                                       originalStatus === 'Pending Cancellation' ||
                                       originalStatus === 'Non-Renewed';
                
                // Check if this is a Remarket policy
                const isRemarketPolicy = recordTypeDevName && recordTypeDevName.startsWith('Remarket');
                const remarketStatuses = ['Pending', 'Proposal', 'Submission to Carrier(s)', 'Quoting', 'Policy Review', 'Renewal Prep'];
                const isRemarketStatus = isRemarketPolicy && originalStatus && remarketStatuses.includes(originalStatus);
                
                if (isExpired && !isSpecialStatus && !isRemarketStatus) {
                    continue; // Skip this expired policy
                }
                
                // For Remarket policies, always set status to "Remarket" regardless of individual status
                if (isRemarketPolicy) {
                    display.status = 'Remarket';
                }
                // Preserve special statuses - don't override them
                else if (isSpecialStatus) {
                    display.status = originalStatus;
                } else {
                    // Set status based on expiration date for other policies
                    this.setPolicyStatus(display, policy, today, recordTypeDevName);
                }
                policies.push(display);
            }
            // Process as opportunity if it matches criteria
            else if (this.isProspectiveOpportunity(recordTypeDevName)) {
                opportunities.push(display);
            }
        }

        // Sort policies: Active/Expiring first, then Expired
        policies.sort((p1, p2) => this.comparePoliciesByStatusAndExpiration(p1, p2));
        
        // Sort opportunities by effective date DESC (newest effective dates first)
        opportunities.sort((o1, o2) => this.compareDatesDesc(o1.effectiveDate, o2.effectiveDate));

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
            recordTypeDevName: policy.RecordType?.DeveloperName || ''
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
        if (recordTypeDevName.startsWith('Remarket')) {
            // Include Remarket policies with Written (Sold) status
            if (this.hasWrittenSoldStatus(policy)) {
                return true;
            }
            // Include Remarket policies with specific statuses: Pending, Proposal, Submission to Carrier(s), Quoting, Policy Review, Renewal Prep
            const remarketStatuses = ['Pending', 'Proposal', 'Submission to Carrier(s)', 'Quoting', 'Policy Review', 'Renewal Prep'];
            if (status && remarketStatuses.includes(status)) {
                return true;
            }
        }
        
        return false;
    }

    /**
     * Checks if policy has Written (Sold) status
     */
    hasWrittenSoldStatus(policy) {
        if (!policy.VRNA__Status__c) {
            return false;
        }
        const status = policy.VRNA__Status__c;
        return status.includes('Written') || 
               status === 'Active' || 
               status === 'In Effect' ||
               status === 'New';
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
        if (this.isPolicyExpired(policy, today)) {
            display.status = this.STATUS_EXPIRED;
        } else if (this.isPolicyExpiring(policy, today)) {
            display.status = this.STATUS_EXPIRING;
        } else {
            display.status = this.STATUS_ACTIVE;
        }
    }

    /**
     * Determines if a policy is expired (expiration date is in the past)
     */
    isPolicyExpired(policy, today) {
        if (!policy.VRNA__Expiration_Date__c) {
            return false;
        }
        const expDate = new Date(policy.VRNA__Expiration_Date__c);
        expDate.setHours(0, 0, 0, 0);
        return expDate < today;
    }

    /**
     * Determines if a cancelled policy was cancelled within the specified number of days
     */
    isCancelledWithinDays(policy, today, days) {
        if (!policy.VRNA__Cancellation_Date__c) {
            return false;
        }
        const cancelDate = new Date(policy.VRNA__Cancellation_Date__c);
        cancelDate.setHours(0, 0, 0, 0);
        const cutoffDate = new Date(today);
        cutoffDate.setDate(cutoffDate.getDate() - days);
        cutoffDate.setHours(0, 0, 0, 0);
        return cancelDate >= cutoffDate;
    }

    /**
     * Gets the expiring threshold in days based on policy type and department
     * Homeowners: 45 days
     * Other Personal: 30 days
     * Commercial/Trucking: 60 days
     */
    getExpiringThreshold(policyType, department) {
        const basePolicyType = this.getBasePolicyType(policyType);
        
        // Homeowners: 45 days
        if (basePolicyType === 'Homeowners') {
            return 45;
        }
        
        // Commercial and Trucking: 60 days
        if (department === 'Commercial' || department === 'Trucking') {
            return 60;
        }
        
        // Other Personal: 30 days (default)
        return 30;
    }

    /**
     * Determines if a policy is expiring within the threshold (varies by policy type and department)
     */
    isPolicyExpiring(policy, today) {
        if (!policy.VRNA__Expiration_Date__c) {
            return false;
        }
        const expDate = new Date(policy.VRNA__Expiration_Date__c);
        expDate.setHours(0, 0, 0, 0);
        
        // Get threshold based on policy type and department
        const policyType = policy.VRNA__Policy_Type__c || '';
        const packageType = policy.VRNA__Package_Type__c || '';
        let fullPolicyType = policyType;
        if (packageType && packageType !== 'MonoLine') {
            fullPolicyType = `${packageType} - ${policyType}`;
        }
        const department = policy.VRNA__Department__c || '';
        const threshold = this.getExpiringThreshold(fullPolicyType, department);
        
        const thresholdDate = new Date(today);
        thresholdDate.setDate(thresholdDate.getDate() + threshold);
        return expDate >= today && expDate <= thresholdDate;
    }

    /**
     * Gets status priority for sorting (lower number = higher priority)
     * Precedence order:
     * 1. Pending Cancellation
     * 2. Expiring Soon
     * 3. Remarket (Pending, Proposal, Submission to Carrier(s), Quoting, Policy Review, Renewal Prep)
     * 4. Active
     * 5. Renew
     * 6. Cancelled (Status = cancelled and Flat Cancelled)
     */
    getStatusPriority(status, recordTypeDevName) {
        // 1. Pending Cancellation (highest priority)
        if (status === 'Pending Cancellation') {
            return 1;
        }
        
        // 2. Expiring Soon
        if (status === this.STATUS_EXPIRING) {
            return 2;
        }
        
        // 3. Remarket policies (all Remarket record types show as "Remarket" status)
        if (status === 'Remarket') {
            return 3;
        }
        
        // 4. Active (Status = New)
        if (status === 'New' || status === this.STATUS_ACTIVE) {
            return 4;
        }
        
        // 5. Renew (Status = renewal)
        if (status && status.toLowerCase() === 'renewal') {
            return 5;
        }
        
        // 6. Cancelled (Status = cancelled and Flat Cancelled)
        if (status === 'Cancelled' || status === 'Flat Cancelled') {
            return 6;
        }
        
        // Non-Renewed comes after Cancelled
        if (status === 'Non-Renewed') {
            return 7;
        }
        
        // Expired comes after Non-Renewed
        if (status === this.STATUS_EXPIRED) {
            return 8;
        }
        
        // Other statuses come last
        return 9;
    }

    /**
     * Compares two dates for ASC sorting (oldest first)
     */
    compareDatesAsc(date1, date2) {
        if (!date1) {
            return date2 ? 1 : 0;
        }
        if (!date2) {
            return -1;
        }
        const d1 = new Date(date1);
        const d2 = new Date(date2);
        return d1 < d2 ? -1 : (d1 > d2 ? 1 : 0);
    }

    /**
     * Compares two dates for DESC sorting (newest first)
     */
    compareDatesDesc(date1, date2) {
        if (!date1) {
            return date2 ? 1 : 0;
        }
        if (!date2) {
            return -1;
        }
        const d1 = new Date(date1);
        const d2 = new Date(date2);
        return d2 > d1 ? -1 : (d2 < d1 ? 1 : 0);
    }

    /**
     * Comparator to sort policies by status priority, then expiration date
     */
    comparePoliciesByStatusAndExpiration(p1, p2) {
        // First, compare by status priority
        const priority1 = this.getStatusPriority(p1.status, p1.recordTypeDevName);
        const priority2 = this.getStatusPriority(p2.status, p2.recordTypeDevName);
        
        if (priority1 !== priority2) {
            return priority1 < priority2 ? -1 : 1;
        }
        
        // Same status priority - sort by expiration date
        // For Pending Cancellation (priority 1), Expiring (priority 2), Remarket (priority 3), Active (priority 4), Renew (priority 5): ASC (soonest to expire first)
        // For Cancelled (priority 6) and others: DESC (most recently expired/cancelled first)
        if (priority1 <= 5) {
            // Pending Cancellation, Expiring, Remarket, Active, Renew: sort ASC (soonest expiration first)
            return this.compareDatesAsc(p1.expirationDate, p2.expirationDate);
        } else {
            // Cancelled and others: sort DESC (most recently expired/cancelled first)
            return this.compareDatesDesc(p1.expirationDate || p1.cancellationDate, p2.expirationDate || p2.cancellationDate);
        }
    }

    /**
     * Extracts the base policy type from a policyType string
     * If policyType is "Package - Homeowners", returns "Homeowners"
     * If policyType is "Homeowners", returns "Homeowners"
     */
    getBasePolicyType(policyType) {
        if (!policyType) {
            return '';
        }
        // If policyType contains " - ", extract the part after it
        const parts = policyType.split(' - ');
        return parts.length > 1 ? parts[parts.length - 1] : policyType;
    }

    /**
     * Formats policy type with risk address street if available
     * Format: "PolicyType-Street Address" (e.g., "Homeowners-788 Harrison Street")
     * If no street address, returns just the policy type
     */
    formatPolicyTypeWithAddress(policyType, riskAddressStreet) {
        const basePolicyType = this.getBasePolicyType(policyType);
        
        if (riskAddressStreet && riskAddressStreet.trim()) {
            return `${basePolicyType} - ${riskAddressStreet.trim()}`;
        }
        
        return basePolicyType;
    }

    processPolicies(policies) {
        return policies.map(policy => {
            const statusTag = this.getStatusTag(policy.status);
            // For cancelled, flat cancelled, or pending cancellation policies, show cancellation date
            const isCancelled = policy.status === 'Cancelled' || 
                               policy.status === 'Flat Cancelled' || 
                               policy.status === 'Pending Cancellation';
            // For non-renewed policies, show expiration date
            const isNonRenewed = policy.status === 'Non-Renewed';
            // For Remarket policies, show effective date
            const isRemarket = policy.status === 'Remarket';
            let dateText = '';
            if (isCancelled) {
                // Show cancellation date if available, otherwise show expiration date as fallback
                if (policy.cancellationDate) {
                    if (policy.status === 'Pending Cancellation') {
                        dateText = this.getPendingCancellationText(policy.cancellationDate);
                    } else {
                        dateText = this.getCancellationText(policy.cancellationDate);
                    }
                } else if (policy.expirationDate) {
                    // Fallback to expiration date if cancellation date is not available
                    dateText = this.getExpirationText(policy.expirationDate);
                }
            } else if (isRemarket) {
                // For Remarket policies, show effective date
                dateText = this.getEffectiveText(policy.effectiveDate);
            } else if (isNonRenewed) {
                // For non-renewed, show expiration date
                dateText = this.getExpirationText(policy.expirationDate);
            } else {
                dateText = this.getExpirationText(policy.expirationDate);
            }
            
            return {
                ...policy,
                displayPolicyType: this.formatPolicyTypeWithAddress(policy.policyType, policy.riskAddressStreet),
                statusTag: statusTag,
                statusTagStyle: `background-color: ${statusTag.bgColor}; color: ${statusTag.textColor};`,
                expirationText: dateText
            };
        });
    }

    processOpportunities(opportunities) {
        return opportunities.map(opp => {
            const statusTag = this.getStatusTag(opp.status);
            const crossSellTag = opp.crossSell ? { label: 'Cross-Sell', bgColor: '#FCE4EC', textColor: '#C2185B' } : null;
            return {
                ...opp,
                displayPolicyType: this.formatPolicyTypeWithAddress(opp.policyType, opp.riskAddressStreet),
                statusTag: statusTag,
                statusTagStyle: `background-color: ${statusTag.bgColor}; color: ${statusTag.textColor};`,
                effectiveText: this.getEffectiveText(opp.effectiveDate),
                crossSellTag: crossSellTag,
                crossSellTagStyle: crossSellTag ? `background-color: ${crossSellTag.bgColor}; color: ${crossSellTag.textColor};` : null
            };
        });
    }

    updateDisplayedItems() {
        // Update displayed policies based on showAllPolicies flag
        if (this.showAllPolicies) {
            this.policies = this.allPolicies; // Show all when expanded
        } else {
            this.policies = this.allPolicies.slice(0, 2); // Show only 2 initially
        }

        // Update displayed opportunities based on showAllOpportunities flag
        if (this.showAllOpportunities) {
            this.opportunities = this.allOpportunities; // Show all when expanded
        } else {
            this.opportunities = this.allOpportunities.slice(0, 2); // Show only 2 initially
        }
    }

    // Dynamic class for policies card body - adds scrollable class when expanded
    get policiesCardBodyClass() {
        let classes = 'slds-card__body slds-card__body_inner';
        if (this.showAllPolicies && this.allPolicies.length > 2) {
            classes += ' scrollable-list';
        }
        return classes;
    }

    // Dynamic class for opportunities card body - adds scrollable class when expanded
    get opportunitiesCardBodyClass() {
        let classes = 'slds-card__body slds-card__body_inner';
        if (this.showAllOpportunities && this.allOpportunities.length > 2) {
            classes += ' scrollable-list';
        }
        return classes;
    }

    getStatusTag(status) {
        const statusMap = {
            'Active': { label: 'Active', bgColor: '#D4FAD4', textColor: '#0A5E0E' },
            'Expiring': { label: 'Expiring', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
            'Remarket': { label: 'Remarket', bgColor: '#FCF2CF', textColor: '#914123' },
            'Renew': { label: 'Renew', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
            'Expired': { label: 'Expired', bgColor: '#E8E8E8', textColor: '#706E6B' },
            'Cancelled': { label: 'Cancelled', bgColor: '#E8E8E8', textColor: '#706E6B' },
            'Flat Cancelled': { label: 'Flat Cancelled', bgColor: '#E8E8E8', textColor: '#706E6B' },
            'Pending Cancellation': { label: 'Pending Cancellation', bgColor: '#E8E8E8', textColor: '#706E6B' },
            'Non-Renewed': { label: 'Non-Renewed', bgColor: '#F8D7DA', textColor: '#721C24' },
            'Pre-Qualification': { label: 'Pre-Qualification', bgColor: '#F9E4D2', textColor: '#9A0A0D' },
            'Quoting': { label: 'Quoting', bgColor: '#FCF2CF', textColor: '#914123' },
            'Proposal': { label: 'Proposal', bgColor: '#FCF2CF', textColor: '#914123' },
            'Pending': { label: 'Pending', bgColor: '#FCF2CF', textColor: '#914123' }
        };
        return statusMap[status] || { label: status, bgColor: '#F5F7FC', textColor: '#191919' };
    }

    getExpirationText(expirationDate) {
        if (!expirationDate) return '';
        const expDate = new Date(expirationDate);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        expDate.setHours(0, 0, 0, 0);
        const diffTime = expDate - today;
        const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
        
        if (diffDays < 0) {
            return `Expired ${Math.abs(diffDays)} days ago`;
        } else if (diffDays === 0) {
            return 'Expires today';
        } else if (diffDays <= 30) {
            return `Expires in ${diffDays} days`;
        } else {
            return `Expires ${this.formatDate(expirationDate)}`;
        }
    }

    getEffectiveText(effectiveDate) {
        if (!effectiveDate) return '';
        return `Effective ${this.formatDate(effectiveDate)}`;
    }

    getCancellationText(cancellationDate) {
        if (!cancellationDate) return '';
        const cancelDate = new Date(cancellationDate);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        cancelDate.setHours(0, 0, 0, 0);
        
        // If cancellation date is in the future, use "Cancelling on"
        // If cancellation date is in the past, use "Cancelled on"
        if (cancelDate > today) {
            return `Cancelling on ${this.formatDate(cancellationDate)}`;
        } else {
            return `Cancelled on ${this.formatDate(cancellationDate)}`;
        }
    }

    getPendingCancellationText(cancellationDate) {
        if (!cancellationDate) return '';
        const cancelDate = new Date(cancellationDate);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        cancelDate.setHours(0, 0, 0, 0);
        
        // If cancellation date is in the future, use "Cancelling on"
        // If cancellation date is in the past, use "Cancelled on"
        if (cancelDate > today) {
            return `Cancelling on ${this.formatDate(cancellationDate)}`;
        } else {
            return `Cancelled on ${this.formatDate(cancellationDate)}`;
        }
    }

    formatDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        const month = date.toLocaleString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
    }

    handleViewMorePolicies() {
        // Toggle between showing 2 and showing all policies
        this.showAllPolicies = !this.showAllPolicies;
        this.updateDisplayedItems();
    }

    handleViewMoreOpportunities() {
        // Toggle between showing 2 and showing all opportunities
        this.showAllOpportunities = !this.showAllOpportunities;
        this.updateDisplayedItems();
    }

    get policiesViewMoreText() {
        return this.showAllPolicies ? 'Show less' : 'View more';
    }

    get opportunitiesViewMoreText() {
        return this.showAllOpportunities ? 'Show less' : 'View more';
    }

    get hasMorePolicies() {
        return this.allPolicies.length > 2;
    }

    get hasMoreOpportunities() {
        return this.allOpportunities.length > 2;
    }

    async refreshData() {
        try {
            await refreshApex(this.wiredDataResult);
        } catch (error) {
            console.error('Error refreshing data:', error);
        }
    }


    async handleAddPolicyClick() {
        const result = await RiAddPolicyOpportunityModal.open({
            label: 'Add Policy/Opportunity',
            size: 'medium',
            accountId: this.accountId,
            recordId: this.recordId
        });
        
        if (result && result.saved) {
            // Refresh data after policy is saved
            this.refreshData();
        }
    }

    /**
     * Navigates to the policy record page in a new tab
     * @param {Event} event - The click event
     */
    handlePolicyTypeClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            // Open policy page in a new tab
            window.open(`/${policyId}`, '_blank');
        }
    }
}