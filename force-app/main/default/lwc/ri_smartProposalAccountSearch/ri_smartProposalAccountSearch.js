import { LightningElement, track , api} from 'lwc';
import searchAccounts from '@salesforce/apex/RI_SmartProposalAccountSearchController.searchAccounts';

export default class RiSmartProposalAccountSearch extends LightningElement {
    @track selectedType = 'existing';
    @track searchTerm = '';
    @track searchResults = [];
    @track selectedAccountId = '';
    @track showStep1 = true;
    @track showStep2 = false;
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
                this.searchResults = [];
            });
    }

    handleSelect(event) {
        const selectedId = event.currentTarget.dataset.id;
        
        const selectedAccount = this.searchResults.find(acc => acc.Id === selectedId);
        
        if(selectedAccount){
            this.selectedAccountId = selectedId;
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
        this.showStep2 = true;
        const evt = new CustomEvent('accountselected', {
            detail: { accountId: this.selectedAccountId
                , accountName: this.searchTerm
             }
        });
       
        this.dispatchEvent(evt);
    }
}