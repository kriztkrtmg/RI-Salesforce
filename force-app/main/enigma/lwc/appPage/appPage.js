import { LightningElement, track, api } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class AppPage extends LightningElement {
    @track activeTab = 'savedLogins';
    @track showLoginContainer = false;
    @track selectedCarrierName = '';
    @track selectedCarrierCode = '';
    @track selectedCarrierLogoUrl = '';
    @track selectedCarrierLoginSet = false;
    @track savedLoginsKey = 0; // Key to force re-render of saved-logins component
    @api agentId = USER_ID; // Default to current user if not provided
    
    @track selectedCarrier;// holds the selected carrier object
    
    handleTabChange(event) {
        this.activeTab = event.target.value;
    }

    handleShowLoginContainer(event) {
        const { selectedCarrier, isLoginSet, agentId } = event.detail;
        this.agentId = agentId;
        this.selectedCarrierName = selectedCarrier.carrierName;
        this.selectedCarrierCode = selectedCarrier.carrierCode;
        this.selectedCarrierLogoUrl = selectedCarrier.carrierLogoUrl;
        this.selectedCarrierLoginSet = isLoginSet;
        this.selectedCarrier = selectedCarrier;
        this.showLoginContainer = true;
    }

    handleBackToCarriers() {
        this.showLoginContainer = false;
        this.selectedCarrierName = '';
        this.selectedCarrierCode = '';
        this.selectedCarrierLogoUrl = '';
        this.selectedCarrierLoginSet = false;
    }

    handleSavedLogin(event) {
        console.log('Login saved successfully:', event.detail);
        
        // Update the login status to indicate login is now set
        this.selectedCarrierLoginSet = true;
        
        // Force re-render of saved-logins component by updating the key
        this.savedLoginsKey++;
        
        this.showSuccessMessage();
    }

    showSuccessMessage() {
        const toast = new ShowToastEvent({
            title: 'Login Set',
            message: 'Login set successfully!',
            variant: 'success'
        });
        this.dispatchEvent(toast);
    }

    get loginStatusText() {
        return this.selectedCarrierLoginSet ? 'Login Set' : 'Login Required';
    }

    get loginStatusClass() {
        return this.selectedCarrierLoginSet ? 'slds-badge slds-theme_success' : 'slds-badge slds-theme_warning';
    }
}