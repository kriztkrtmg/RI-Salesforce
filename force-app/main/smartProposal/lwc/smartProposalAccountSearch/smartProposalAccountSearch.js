import { LightningElement, track , api} from 'lwc';
import searchAccounts from '@salesforce/apex/SmartProposalAccountSearchController.searchAccounts';

export default class SmartProposalAccountSearch extends LightningElement {
    @track searchTerm = '';
    @track searchResults = [];
    @track selectedAccountId = '';
    @api accoundId;
    @api accountName;
    showStep1 = true;
    showStep2 = false;
    isStartDisabled = true;
    debounceTimeout;

    handleSearch(event) {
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
    }
    //dynamically hide add account button if a selection is made 
    get hasSearchResultsOrSelection() {
        if(this.selectedAccountId === null){
            return true;
        }
         
    }
    

    handleStart() {
        this.showStep1 = false;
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
