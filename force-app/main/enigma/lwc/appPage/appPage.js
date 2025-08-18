import { LightningElement, track, api } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import deleteCredential from '@salesforce/apex/RI_EnigmaController.deleteCredential';
import getCredentials from '@salesforce/apex/RI_EnigmaController.getCredentials';
export default class AppPage extends LightningElement {
    @track activeTab = 'savedLogins';
    @track showLoginContainer = false;
    @track selectedCarrierName = '';
    @track selectedCarrierCode = '';
    @track selectedCarrierLogoUrl = '';
    @track selectedCarrierLoginSet = false;
    @api agentId = USER_ID; // Default to current user if not provided
    
    @track selectedCarrier;// holds the selected carrier object
    @track editData = null; // holds the data for editing a login
    @track pendingRefresh = false; // flag to refresh when tab becomes active
    
    handleTabChange(event) {
        this.activeTab = event.target.value;
        console.log('Tab changed to:', this.activeTab);
        
        // Debug selectedCarrier when carrierDetails tab is active
        if (this.activeTab === 'carrierDetails') {
            console.log('CarrierDetails tab activated, selectedCarrier value:', JSON.stringify(this.selectedCarrier));
            console.log('selectedCarrier type:', typeof this.selectedCarrier);
            console.log('selectedCarrier === null:', this.selectedCarrier === null);
            console.log('selectedCarrier === undefined:', this.selectedCarrier === undefined);
        }
        
        // If we have a pending refresh and the saved logins tab is now active, refresh the data
        if (this.pendingRefresh && this.activeTab === 'savedLogins') {
            console.log('Tab changed to savedLogins, executing pending refresh...');
            this.pendingRefresh = false;
            // Use setTimeout to ensure the component is rendered
            setTimeout(() => {
                this.refreshSavedLogins();
            }, 100);
        }
    }

    handleShowLoginContainer(event) {
        const { selectedCarrier, isLoginSet, agentId } = event.detail;
        console.log('handleShowLoginContainer called with selectedCarrier:', JSON.stringify(selectedCarrier));
        console.log('handleShowLoginContainer called with selectedCarrier.stateToPolicyTypes:', JSON.stringify(selectedCarrier?.stateToPolicyTypes));
        
        this.agentId = agentId;
        this.selectedCarrierName = selectedCarrier.carrierName;
        this.selectedCarrierCode = selectedCarrier.carrierCode;
        this.selectedCarrierLogoUrl = selectedCarrier.carrierLogoUrl;
        this.selectedCarrierLoginSet = isLoginSet;
        this.selectedCarrier = selectedCarrier;
        console.log('selectedCarrier set in appPage:', JSON.stringify(this.selectedCarrier));
        this.showLoginContainer = true;
    }

    handleBackToCarriers() {
        // Store the selected carrier code and login status before clearing the values
        // This is needed to update the carrier login status in the carrier grid component for the immediate selected carrier
        const tempSelectedCarrier = this.selectedCarrierCode;
        const tempSelectedCarrierLoginSet = this.selectedCarrierLoginSet;

        this.showLoginContainer = false;
        this.selectedCarrierName = '';
        this.selectedCarrierCode = '';
        this.selectedCarrierLogoUrl = '';
        this.selectedCarrierLoginSet = false;
        this.editData = null; // Clear edit data when going back
        
        // Update the carrier login status in the carrier grid component for the immediate selected carrier
        setTimeout(() => {
            const carrierGridComponent = this.template.querySelector('c-carrier-grid');
            if (carrierGridComponent) {
                carrierGridComponent.updateCarrierLoginStatus(tempSelectedCarrier, tempSelectedCarrierLoginSet);
            }
        }, 0);
    }
    


    handleSavedLogin(event) {
        console.log('Login saved successfully:', event.detail);
        
        // Clear edit data after successful save
        this.editData = null;
        
        // Update the login status
        let newCredentialIsSaved = true;
        this.updateLoginStatus(newCredentialIsSaved);
        
        // Refresh the saved logins data
        this.refreshSavedLogins();
        
        this.showSuccessMessage('Login Set', 'Login set successfully!');
    }
    
    // Method to update login status reactively
    async updateLoginStatus(newCredentialIsSaved) {
        let status = false;

        if (newCredentialIsSaved) {
            status = true;
        } else {

            const result = await getCredentials({ agentId: this.agentId, carrierCode: this.selectedCarrierCode });
            if (result.length > 0) {
                status = true;
            } 
        }
        
        console.log('Updating login status to:', status);
        console.trace('updateLoginStatus called from:'); // This will show the call stack
        this.selectedCarrierLoginSet = status;
        // Force reactivity by triggering a re-render
        this.template.querySelector('.carrier-title')?.classList.toggle('login-set', status);
    }
    
    // Method to refresh saved logins
    refreshSavedLogins() {
        // Get the saved-logins component and call its refresh method
        const savedLoginsComponent = this.template.querySelector('c-saved-logins');
        if (savedLoginsComponent) {
            console.log('Refreshing saved logins component...');
            savedLoginsComponent.refreshLogins();
        } else {
            console.warn('Saved logins component not found, will refresh when tab becomes active');
            // If component is not found (e.g., tab not active), we'll refresh when the tab becomes active
            this.pendingRefresh = true;
        }
    }

    handleEditLogin(event) {
        console.log('handleEditLogin called in appPage');
        console.log('Edit login event:', event);
        console.log('Edit login detail:', event.detail);
        
        // Pass the edit data to the login entry component
        this.editData = event.detail;
        console.log('editData set to:', this.editData);
    }

    handleDeleteLogin(event) {
        console.log('handleDeleteLogin called with event:', event.detail);
        const isDefault = event.detail.isDefault;
        if(isDefault){
            this.showErrorMessage('Error', 'You can\'t remove the default login. Try editing it instead.');
            return;
        }
        //show a confirmation dialog
        const confirmDelete = window.confirm('Are you sure you want to delete this login?');
        if (confirmDelete) {
            deleteCredential({recordId: event.detail.recordIds[0]}).then(() => {
                // Update login status
                this.updateLoginStatus(false);
                // Refresh the saved logins data after successful deletion
                this.refreshSavedLogins();
                this.showSuccessMessage('Login Deleted', 'Login deleted successfully!');
            }).catch(error => {
                console.error('Error deleting login:', error);
                this.showErrorMessage('Error', 'Failed to delete login. Please try again.');
            });
        } else {
            console.log('User cancelled delete operation');
        }
    }

    handleEditCancelled(event) {
        console.log('Edit cancelled event received');
        // Clear the edit data when edit is cancelled
        this.editData = null;
        console.log('editData cleared after cancel');
    }

    showSuccessMessage(title, message) {
        const toast = new ShowToastEvent({
            title: title,
            message: message,
            variant: 'success'
        });
        this.dispatchEvent(toast);
    }
    
    showErrorMessage(title, message) {
        const toast = new ShowToastEvent({
            title: title,
            message: message,
            variant: 'error'
        });
        this.dispatchEvent(toast);
    }

    get loginStatusText() {
        return this.selectedCarrierLoginSet ? 'Login Set' : 'Login Required';
    }

    get loginStatusClass() {
        const baseClass = this.selectedCarrierLoginSet ? 'slds-badge slds-theme_success' : 'slds-badge slds-theme_warning';
        return `${baseClass} slds-m-left_small`;
    }
}