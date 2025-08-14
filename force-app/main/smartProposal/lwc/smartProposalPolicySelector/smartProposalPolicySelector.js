import { LightningElement, api, track } from 'lwc';
import getPoliciesByAccountId from '@salesforce/apex/RI_SmartProposalPolicyController.getPoliciesByAccountId';

export default class SmartProposalPolicySelector extends LightningElement {
    @api accountId;
    @api accountName;
    
    @track allPolicies = [];
    @track selectedPolicyIds = [];
    @track showAll = false;
    @track selectedPoliciesFull = []; // stores both Id and Name of selected policies
    @api        //property to retain policies when coming back to the policy selector screen
    refreshOnBack(accountId) {
    this.accountId = accountId;
    //console.log("this is the account id"+this.accountId);
    this.fetchPolicies();
    //console.log("the fetch method is called upon using the back button");
    //console.log("this is the policies returned on coming back via apex :"+ this.allPolicies.Id);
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
                console.error('Error fetching policies: ', error);
            });
    }

    handlePolicyToggle(event) {
        const policyId = event.currentTarget.dataset.id;
        const isChecked = event.target.checked;

        console.log('this is the policy captured:'+policyId +isChecked);
    
        this.allPolicies = this.allPolicies.map(policy => {
            if (policy.Id === policyId) {
                policy.selected = isChecked;
            }
            console.log('this is the policy selected via checkbox:'+policy.Id +policy.selected);
            return policy;
        });
    
        const selected = this.allPolicies.filter(p => p.selected);
        this.selectedPolicyIds = selected.map(p => p.Id);
        this.selectedPoliciesFull = selected.map(p => ({
        Id: p.Id,
         Name: p.Name
          }));


        console.log('these are the selected policies :'+this.selectedPolicyIds);
        console.log('this is the value of all policies:'+ this.allPolicies.Id);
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
        console.log('accountId: '+this.AccountId + ' accountName: '+this.accountName);
        this.fetchPolicies();
        //this.selectedPolicies = event.detail.selectedPolicies || [];
    }

    handleNext() {
        if (this.selectedPolicyIds.length === 0) {
            alert('Please select at least one policy before proceeding.');
            return;
        }
        console.log('i am in the handle next method for the policy selector screen');
        console.log('selected policies are: '+ this.selectedPolicyIds + ' and account id is: '+ this.accountId);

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