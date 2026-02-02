/**
 * @description Policy Tabs Component - displays policy-related content in tabs
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import RECORD_TYPE_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';

const POLICY_FIELDS = [RECORD_TYPE_NAME_FIELD, DEPARTMENT_FIELD, POLICY_TYPE_FIELD];

export default class Ri_PolicyTabs extends NavigationMixin(LightningElement) {
    @api recordId;
    
    // Default tab to show when component loads (overrides automatic selection)
    @api defaultTab = '';
    
    // Flag indicating if this is a cancelled policy (no remarket) - shows Policy Summary tab
    @api isCancelledPolicy = false;
    
    @track activeTab = '';
    @track recordTypeName;
    @track department;
    @track policyType;
    
    // Track if we've already set the initial tab
    _initialTabSet = false;

    // Fields to display in the Details tab
    detailFields = [
        'VRNA__Policy_Type__c',
        'VRNA__Account__c',
        'VRNA__First_Named_Insured__c',
        'VRNA__Agency__c',
        'VRNA__Branch__c',
        'VRNA__Department__c',
        'VRNA__Account_Manager__c',
        'VRNA__Primary_Producer__c',
        'Customer_Service_Representative__c',
        'VRNA__Effective_Date__c',
        'VRNA__Expiration_Date__c',
        'VRNA__Agency_Code__c',
        'VRNA__Policy_Number__c',
        'VRNA__Initial_Premium_Amount__c',
        'VRNA__Issuing_Carrier__c',
        'VRNA__Status__c',
        'Lost_Reason__c',
        'Detailed_Lost_Reason__c',
        'VRNA__Billing_Company__c',
        'VRNA__Billing_Type__c',
        'VRNA__Billing_Frequency__c',
        'Payment_Type__c',
        'Pay_Mode__c',
        'Initial_Amount_Collected__c',
        'Downpayment_Collected__c',
        'Installment_Amount__c',
        'Installment_Date__c',
        'VRNA__Homeowner_Policy_Type__c',
        'AOR_Date__c'
    ];

    get tabs() {
        const baseTabs = [];
        
        // Show Policy Summary tab for:
        // 1. Remarket policies (existing behavior)
        // 2. Cancelled policies viewed from cancellation pipeline (isCancelledPolicy flag)
        if (this.isRemarketPolicy || this.isCancelledPolicy) {
            baseTabs.push({ id: 'policySummary', label: 'Policy Summary' });
        }
        
        baseTabs.push({ id: 'activities', label: 'Activities' });
        baseTabs.push({ id: 'quotesProposals', label: 'Quotes and Proposals' });
        baseTabs.push({ id: 'contacts', label: 'Contacts' });
        baseTabs.push({ id: 'documents', label: 'Documents' });
        baseTabs.push({ id: 'coa', label: 'Go to Policy' });

        return baseTabs;
    }

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.recordTypeName = getFieldValue(data, RECORD_TYPE_NAME_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
            this.policyType = getFieldValue(data, POLICY_TYPE_FIELD);
            
            // Set initial tab only once
            if (!this._initialTabSet) {
                this._initialTabSet = true;
                
                // Priority: 1. defaultTab prop, 2. automatic selection based on policy type
                if (this.defaultTab) {
                    this.activeTab = this.defaultTab;
                } else if (this.isCancelledPolicy) {
                    // Cancelled policy without remarket - show Policy Summary
                    this.activeTab = 'policySummary';
                } else if (this.isRemarketPolicy) {
                    // Remarket policy - show Policy Summary (was renewalComparison)
                    this.activeTab = 'policySummary';
                } else {
                    // Default to activities
                    this.activeTab = 'activities';
                }
            }
        } else if (error) {
            console.error('Error fetching policy for tabs:', error);
        }
    }

    get tabsWithClasses() {
        return this.tabs.map(tab => ({
            ...tab,
            tabClass: tab.id === this.activeTab ? 'tab-button tab-button-active' : 'tab-button'
        }));
    }

    get isDetailsActive() {
        return this.activeTab === 'details';
    }

    get isActivitiesActive() {
        return this.activeTab === 'activities';
    }

    get isOutreachesActive() {
        return this.activeTab === 'outreaches';
    }

    get isQuotesProposalsActive() {
        return this.activeTab === 'quotesProposals';
    }

    get isCoveragesActive() {
        return this.activeTab === 'coverages';
    }

    get isSchedulesActive() {
        return this.activeTab === 'schedules';
    }

    get isContactsActive() {
        return this.activeTab === 'contacts';
    }

    get isDocumentsActive() {
        return this.activeTab === 'documents';
    }

    get isRenewalComparisonActive() {
        return this.activeTab === 'renewalComparison';
    }

    get isPolicySummaryActive() {
        return this.activeTab === 'policySummary';
    }

    // Check if policy record type contains "Remarket"
    get isRemarketPolicy() {
        return this.recordTypeName && this.recordTypeName.includes('Remarket');
    }

    // Coverage component visibility based on record type and policy type
    get isPersonalLines() {
        return this.recordTypeName && this.recordTypeName.includes('PL');
    }

    get isCommercialLines() {
        return this.recordTypeName && this.recordTypeName.includes('CL');
    }

    get showPolicyLevelCoverage() {
        // Show for Umbrella or Excess policy types
        return this.policyType === 'Umbrella' || this.policyType === 'Excess';
    }

    handleTabClick(event) {
        const tabId = event.currentTarget.dataset.tabId;
        
        if (tabId === 'coa') {
            this.handleGoToPolicy();
            return;
        }
        
        this.activeTab = tabId;
    }

    handleViewCoverages() {
        // Invoke the View Coverages quick action using URL-based navigation
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.View_Coverages?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    handleViewSchedules() {
        // Invoke the View Schedules quick action using URL-based navigation
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: `/lightning/action/quick/VRNA__Policy__c.View_Schedules?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${this.recordId}`
            }
        });
    }

    handleGoToPolicy() {
        // Open the policy record page in a new tab
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        }).then(url => {
            window.open(url, '_blank');
        });
    }
}
