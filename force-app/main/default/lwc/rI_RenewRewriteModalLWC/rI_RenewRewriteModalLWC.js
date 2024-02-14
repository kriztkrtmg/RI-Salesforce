import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import checkPolicyAndRedirect from '@salesforce/apex/RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect';

export default class ExampleLWC extends NavigationMixin(LightningElement) {
    @api recordId;

    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleContinue() {
        checkPolicyAndRedirect({ policyId: this.recordId })
            .then((result) => {
                // Use window.open to open the result URL in a new tab
                window.open(result, '_blank');
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch((error) => {
                console.error(error);
                this.dispatchEvent(new CloseActionScreenEvent());
            });
    }
}
