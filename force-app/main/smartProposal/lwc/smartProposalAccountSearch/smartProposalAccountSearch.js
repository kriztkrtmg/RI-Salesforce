import { LightningElement, track, api } from 'lwc';
import searchAccounts from '@salesforce/apex/RI_SmartProposalAccountSearchController.searchAccounts';

export default class SmartProposalAccountSearch extends LightningElement {
    @track selectedType = 'existing';
    @track searchTerm = '';
    @track searchResults = [];
    @track selectedAccountId = '';
    @track showStep1 = true;
    @track showStep2 = false;
    @track showNewBusinessFlow = false;
    @track showError = false;
    
    @api accoundId;
    @api accountName;
    isStartDisabled = true;
    debounceTimeout;

    //getters for account search or creation
    get isExistingSelected() {
        return this.selectedType === 'existing';
    }

    get existingClass() {
        return this.selectedType === 'existing' ? 'slds-button slds-button_brand slds-is-selected' : 'slds-button slds-button_neutral';
    }

    get newClass() {
        return this.selectedType === 'new' ? 'slds-button slds-button_brand slds-is-selected' : 'slds-button slds-button_neutral';
    }

    selectExisting() {
        this.selectedType = 'existing';
        this.showError = false;
    }

    selectNew() {
        this.selectedType = 'new';
        this.showError = false;
    }


    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.showError = false;
        window.clearTimeout(this.debounceTimeout);
        this.searchTerm = event.target.value;
        

        if (this.searchTerm.length < 2) {
            this.searchResults = [];
            return;
        }

        this.debounceTimeout = setTimeout(() => {
            this.runSearch(this.searchTerm);
        }, 300);

        
    }

    runSearch(searchTerm) {
        searchAccounts({ searchTerm })
            .then((result) => {
                this.searchResults = result.map(acc => ({
                    ...acc,
                    isSelected: false,
                    className: 'slds-p-vertical_x-small'
                }));
                this.selectedAccountId = '';
                this.isStartDisabled = true;
            })
            .catch((error) => {
                console.error('Search failed:', error);
                this.searchResults = [];
            });
    }

    handleSelect(event) {
        console.log('i am here in handleSelect method');
        const selectedId = event.currentTarget.dataset.id;
        console.log('the selected line item is : '+ selectedId);
        
        const selectedAccount = this.searchResults.find(acc => acc.Id === selectedId);
        console.log('the selected line item in tracked variable : '+ this.selectedAccountId);
        
        if(selectedAccount){
            this.selectedAccountId = selectedId;
            console.log('the selected line item in tracked variable : '+ this.selectedAccountId);
            this.searchTerm = selectedAccount.Name;
            this.searchResults = [];
            this.isStartDisabled = false;
        }
               
        this.searchResults = this.searchResults.map(acc => ({
            ...acc,
            isSelected: acc.Id === selectedId,
            className: acc.Id === selectedId
                ? 'slds-p-vertical_x-small selected-option'
                : 'slds-p-vertical_x-small'
        }));
        this.showError = false;
    }
    get hasSearchResultsOrSelection() {
        return this.selectedAccountId === null;
    }
    
    
    

    handleStart() {
        if (this.selectedType === 'existing' && !this.selectedAccountId) {
            this.showError = true;
            return;
        }
        
        this.showStep1 = false;
        
        if (this.selectedType === 'new') {
            // Show New Business Flow component for new customers
            this.showNewBusinessFlow = true;
        } else {
            // Continue to Step 2 for existing customers
            this.showStep2 = true;
            const evt = new CustomEvent('accountselected', {
                detail: { accountId: this.selectedAccountId
                    , accountName: this.searchTerm
                 }
            });
            console.log('this is the event const: '+ evt.detail.accountId + 'and this is the account name: '+ evt.detail.accountName);
           
            this.dispatchEvent(evt);
        }
    }
}