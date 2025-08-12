import { LightningElement, api, track } from 'lwc';
import getPoliciesByAccountId from '@salesforce/apex/RI_SmartProposalPolicyController.getPoliciesByAccountId';

export default class RiSmartProposalPolicySelector extends LightningElement {
    @api accountId;
    @api accountName;
    
    @track allPolicies = [];
    @track selectedPolicyIds = [];
    @track showAll = false;
    @track selectedPoliciesFull = []; // stores both Id and Name of selected policies
    @api        //property to retain policies when coming back to the policy selector screen
    refreshOnBack(accountId) {
    this.accountId = accountId;
    this.fetchPolicies();
    }

    showPrevStep = false;
    showPolicySelector = true;
    showQuoteUploader = false;
    


    connectedCallback() {
        this.fetchPolicies();
    }

    get toggleLabel() {
        return this.showAll ? '▲ Load Less' : '▼ Load More';
    }
    

    get visiblePolicies() {
        
        return this.showAll ? this.allPolicies : this.allPolicies.slice(0, 2);
    }

    get hasMorePolicies() {
        return this.allPolicies.length > 2;
    }

    fetchPolicies() {
        getPoliciesByAccountId({ accountId: this.accountId })
            .then((result) => {
                this.allPolicies = result.map(policy => ({
                    ...policy,
                    selected: false,
                    Description: `Added on: ${new Date(policy.CreatedDate).toLocaleDateString()} - ${policy.VRNA__Policy_Address__c || ''}`
                }));
            })
            .catch(error => {
                // Error fetching policies
            });
    }

    handlePolicyToggle(event) {
        const policyId = event.currentTarget.dataset.id;
        const isChecked = event.target.checked;
    
        this.allPolicies = this.allPolicies.map(policy => {
            if (policy.Id === policyId) {
                policy.selected = isChecked;
            }
            return policy;
        });
    
        const selected = this.allPolicies.filter(p => p.selected);
        this.selectedPolicyIds = selected.map(p => p.Id);
        this.selectedPoliciesFull = selected.map(p => ({
        Id: p.Id,
         Name: p.Name
          }));
    }
    

    toggleShowAll() {
        this.showAll = !this.showAll;
    }

    handleAddNewPolicy() {
        // Replace with your custom navigation or modal
        const evt = new CustomEvent('addpolicy');
        this.dispatchEvent(evt);
    }

    handleClearSelection() {
        const evt = new CustomEvent('clearaccount');
        this.dispatchEvent(evt);
        this.accountName = '';
        if(this.accountName ===''){
            this.allPolicies =[]; 
        }
    }

    handlePrev() {
        // const evt = new CustomEvent('prev');
        // this.dispatchEvent(evt);
        this.showPrevStep = true;
        this.showPolicySelector = false;
        
    }
    handlePrevFromUploader() {
        this.fetchPolicies();
        //this.selectedPolicies = event.detail.selectedPolicies || [];
    }

    handleNext() {
        if (this.selectedPolicyIds.length === 0) {
            alert('Please select at least one policy before proceeding.');
            return;
        }

        this.showQuoteUploader = true;
        this.showPolicySelector = false;
        const evt = new CustomEvent('next', {
            detail: {
                selectedPolicies: this.selectedPolicyIds,
                accountId: this.accountId,
                accountName: this.accountName
            }
        });
        this.dispatchEvent(evt);
    }
}