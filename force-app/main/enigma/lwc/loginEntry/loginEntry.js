import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import getLabels from '@salesforce/apex/RI_EnigmaUtilityController.getLabels';
import saveCredential from '@salesforce/apex/RI_EnigmaController.saveCredential';
import editCredential from '@salesforce/apex/RI_EnigmaController.editCredential';
import credentialExistsForStateAndLob from '@salesforce/apex/RI_EnigmaUtilityController.credentialExistsForStateAndLob';
import viewPassword from '@salesforce/apex/RI_QuotingCredsController.viewPassword';
import hasDefaultCredential from '@salesforce/apex/RI_EnigmaUtilityController.hasDefaultCredential';

export default class LoginEntry extends LightningElement {
    @api parent;
    _selectedCarrier = null;
    
    @api
    get selectedCarrier() {
        return this._selectedCarrier;
    }
    
    set selectedCarrier(value) {
        console.log('selectedCarrier setter called with:', value);
        console.log('parent:', this.parent);
        this._selectedCarrier = value;
        
        // Check for default credentials when carrier changes
        if (value?.carrierCode && this.agentId) {
            this.checkDefaultCredential();
        }
        
        // Prefill states and policy types from selectedCarrier if not in edit mode
        if (value && !this.isEditMode && this.parent === 'quotingTool'){
            this.prefillFromSelectedCarrier();
        }
    }

    @api agentId;

    _isLoginSet = false;

    @api
    get isLoginSet() {
        return this._isLoginSet;
    }   
    
    set isLoginSet(value) {
        this._isLoginSet = value;
        this.updateLabels();
    }

    @track selectedLob = '';
    @track selectedState = '';
    @track username = '';
    @track password = '';
    @track confirmPassword = '';
    @track subcode = '';
    @track isEditMode = false; // Track if we're in edit mode
    @track hasDefaultCredentialResult = false; // Track if default credential exists
    @track isSaving = false; // Track if save operation is in progress

    get highlightClass() {
        return this.isEditMode ? 'edit-mode-highlight' : '';
    }

    get submitOverlayTitle() {
        return this.isEditMode ? 'Updating credentials…' : 'Saving credentials…';
    }

    get submitOverlayMessage() {
        const carrierName = this.selectedCarrier?.carrierName || this.selectedCarrier?.name;
        const portal = carrierName ? `${carrierName} portal` : 'the carrier portal';
        return `Verifying with ${portal}. This may take up to a minute — please don’t close this window.`;
    }
    
    get title() {
        if(this.isLoginSet){
            return this.isEditMode ? 
            //edit mode
            (this.isDefaultCredentialEditMode ? 'Update Default login' : 'Update state login') :
            //add mode
            (this.hasDefaultCredentialResult ? 'Add state login' : 
                this.parent == 'quotingTool' ? 'Add state login' : 'Add Default login');
        } else {
            //add mode
            return (this.hasDefaultCredentialResult ) ? 'Add state login' : 'Add Default login';
        }
    }

    get isDefaultCredentialEditMode() {
        return this.isEditMode && this.editData.isDefault;
    }

    get renderLobAndStateSelector() {
        // Show LOB and state selector if:
        // 1. Not editing a default credential, AND
        // 2. Login is set AND default credential exists, AND  
        // 3. Not in quoting tool context
        return !this.isDefaultCredentialEditMode && 
               this.isLoginSet && this.hasDefaultCredentialResult && 
               this.parent != 'quotingTool';
    }

    // Watchers for combobox values
    get lobSelectorValueWatcher() {
        return this.selectedLob;
    }
    
    get stateSelectorValueWatcher() {
        return this.selectedState;
    }

    _editData = null;
    
    @api
    get editData() {
        return this._editData;
    }
    
    set editData(value) {
        console.log('editData setter called with:', value);
        
        this.clearForm();
        this._editData = value;
        
        // If we have edit data, prefill the form immediately
        if (value) {
            console.log('Prefilling form with new edit data');
            this.prefillFormWithEditData();
        }
        
    }

    // Dynamic labels from API
    @track usernameLabel = 'Username';
    @track passwordLabel = 'Password';
    @track subcodeLabel = '';
    @track usernameHelperText = '';
    @track passwordHelperText = '';
    @track subcodeHelperText = '';
    // General error handling properties
    @track hasGeneralError = false;
    @track generalErrorMessage = '';
    // Dynamic options for LOB and states
    @track allLobOptions = [];
    @track allStateOptions = [];
    
    // Internal properties to store picklist data
    @track _lobOptionsFromPicklist = [];
    @track _stateOptionsFromPicklist = [];
    
    // Loggers for picklist values to prevent infinite loops
    __statePicklistLogged = false;
    __policyTypePicklistLogged = false;
    __statePicklistErrorLogged = false;
    __policyTypePicklistErrorLogged = false;
    
    // Wire services for picklist values
    @wire(getObjectInfo, { objectApiName: 'Agent_Carrier_Credential__c' })
    objectInfo;
    
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: 'Agent_Carrier_Credential__c.State__c' })
    statePicklistValues;
    
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: 'Agent_Carrier_Credential__c.Policy_Type__c' })
    policyTypePicklistValues;

    connectedCallback() {
        console.log('LoginEntry connectedCallback - carrierCode:', this._selectedCarrier?.carrierCode);
        console.log('LoginEntry connectedCallback - parent:', this.parent);
        
        // Check for default credentials if we have a carrier and agent
        if (this._selectedCarrier?.carrierCode && this.agentId) {
            this.checkDefaultCredential();
        }
        
        // Only clear form if we're not in edit mode
        if (!this.isEditMode) {
            this.clearForm();
        } else {
            // If in edit mode, still ensure default labels are set
            this.setDefaultLabels();
        }
    }

    // Method to check if default credential exists
    checkDefaultCredential() {
        if (this._selectedCarrier?.carrierCode && this.agentId) {
            hasDefaultCredential({ 
                agentId: this.agentId, 
                carrierCode: this._selectedCarrier.carrierCode 
            }).then(result => {
                this.hasDefaultCredentialResult = result;
                console.log('Default credential check result:', result);
            }).catch(error => {
                console.error('Error checking default credential:', error);
                this.hasDefaultCredentialResult = false;
            });
        }
    }

    disconnectedCallback() {
        this.clearForm();
        this.clearEditMode();
    }

    // Wire service change handlers
    renderedCallback() {
        // Update tracked properties when picklist data becomes available
        if (this.statePicklistValues.data && !this.__statePicklistLogged) {
            this._stateOptionsFromPicklist = this.statePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
            this.allStateOptions = this._stateOptionsFromPicklist;
            this.__statePicklistLogged = true;
        }
        
        if (this.policyTypePicklistValues.data && !this.__policyTypePicklistLogged) {
            this._lobOptionsFromPicklist = this.policyTypePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
            this.allLobOptions = this._lobOptionsFromPicklist;
            this.__policyTypePicklistLogged = true;
        }
        
        // Log errors if any
        if (this.statePicklistError && !this.__statePicklistErrorLogged) {
            console.error('State picklist error:', this.statePicklistError);
            this.__statePicklistErrorLogged = true;
        }
        
        if (this.policyTypePicklistValues.error && !this.__policyTypePicklistErrorLogged) {
            console.error('Policy Type picklist values error:', this.policyTypePicklistValues.error);
            this.__policyTypePicklistErrorLogged = true;
        }
    }

    // Method to prefill form with selectedCarrier data
    prefillFromSelectedCarrier() {
        console.log('Prefilling form from selectedCarrier:', this._selectedCarrier);
        console.log('Parent context:', this.parent);
        
        if (this._selectedCarrier && this.parent === 'quotingTool') {
            // Prefill policy type if available (take first one)
            if (this._selectedCarrier.policyTypes && this._selectedCarrier.policyTypes.length > 0) {
                this.selectedLob = this._selectedCarrier.policyTypes[0];
            }
            
            // Prefill state if available (take first one)
            if (this._selectedCarrier.states && this._selectedCarrier.states.length > 0) {
                this.selectedState = this._selectedCarrier.states[0];
            }
            
            // Update labels based on the prefilled data
            this.updateLabels();
        }
    }

    // Method to prefill form with edit data
    prefillFormWithEditData() {
        console.log('Prefilling form with edit data:');
        
        if (this._editData) {
            // Reset form state before prefilling
            this.isEditMode = true;
            this.username = '';
            this.password = '';
            this.confirmPassword = '';
            this.subcode = '';
            this.selectedState = '';
            this.selectedLob = '';
            
            // Prefill basic fields
            viewPassword({password: this._editData.originalPassword}).then(result => {
                this.password = result;
            }).catch(error => {
                console.error('Error in viewPassword:', error);
            });
            this.username = this._editData.username || '';
            this.subcode = this._editData.subcode || '';
            
            // Prefill state (take first one if comma-separated)
            if (this._editData.state) {
                const states = this._editData.state.split(',').map(s => s.trim()).filter(s => s);
                this.selectedState = states[0] || '';
            } else {
                this.selectedState = '';
            }
            
            // Prefill LOB (take first one if comma-separated)
            if (this._editData.lobs) {
                const lobs = this._editData.lobs.split(',').map(l => l.trim()).filter(l => l);
                this.selectedLob = lobs[0] || '';
            } else {
                this.selectedLob = '';
            }
            
            // Update labels and form fields after prefilling
            // Use a small delay to ensure reactive properties are fully updated
            setTimeout(() => {
                this.updateLabels();
            }, 0);
        } else {
            // Set default LOB when not in edit mode
            this.selectedLob = '';
            this.selectedState = '';
            console.log('Not in edit mode - setting default LOB and labels');
            // Ensure default labels are set
            this.setDefaultLabels();   
        }
        
    }

    // Method to clear edit mode
    clearEditMode() {
        this.isEditMode = false;
        this._editData = null;
        this.isSaving = false; // Reset saving state
    }

    // Method to clear the form completely
    clearForm() {
        // Clear basic form fields
        this.username = '';
        this.password = '';
        this.confirmPassword = '';
        this.subcode = '';
        this.isEditMode = false;
        this.hasDefaultCredentialResult = true;
        this.isSaving = false; // Reset saving state
        
        // Reset LOB and state based on parent context
        if (this.parent === 'quotingTool' && this._selectedCarrier) {
            // For quoting tool, prefill from selectedCarrier
            if (this._selectedCarrier.policyTypes && this._selectedCarrier.policyTypes.length > 0) {
                this.selectedLob = this._selectedCarrier.policyTypes[0];
            } else {
                this.selectedLob = '';
            }
            
            if (this._selectedCarrier.states && this._selectedCarrier.states.length > 0) {
                this.selectedState = this._selectedCarrier.states[0];
            } else {
                this.selectedState = '';
            }
        } else {
            // For Enigma flow, use default values
            this.selectedLob = '';
            this.selectedState = '';
        }
        
        // Clear any validation errors
        this.clearValidationErrors();
        
        this.updateLabels();    
    }

    // Getters for wire service error handling
    get isStatePicklistLoading() {
        return this.statePicklistValues.loading;
    }

    get isPolicyTypePicklistLoading() {
        return this.policyTypePicklistValues.loading;
    }

    get statePicklistError() {
        return this.statePicklistValues.error;
    }

    get policyTypePicklistError() {
        return this.policyTypePicklistValues.error;
    }

    get isDataLoading() {
        return this.isStatePicklistLoading || this.isPolicyTypePicklistLoading;
    }

    get hasStateData() {
        return this.allStateOptions && this.allStateOptions.length > 0;
    }

    get shouldShowNoStatesMessage() {
        return !this.isDataLoading && !this.hasStateData;
    }

    get availableLobOptions() {
        return this.allLobOptions;
    }

    get availableStateOptions() {
        return this.allStateOptions;
    }

    get saveButtonLabel() {
        if (this.isSaving) {
            return this.isEditMode ? 'Updating...' : 'Saving...';
        }
        return this.isEditMode ? 'Update' : 'Save';
    }

    // Getters to check if help text is available
    get hasUsernameHelpText() {
        return this.usernameHelperText && this.usernameHelperText.trim() !== '';
    }

    get hasPasswordHelpText() {
        return this.passwordHelperText && this.passwordHelperText.trim() !== '';
    }

    get hasSubcodeHelpText() {
        return this.subcodeHelperText && this.subcodeHelperText.trim() !== '';
    }

    // Getter to check if we have matching labels to display
    get hasMatchingLabels() {
        return this.usernameLabel !== 'Username' || this.passwordLabel !== 'Password' || this.subcodeLabel !== '';
    }

    // Getter to check if subcode field should be shown
    get shouldShowSubcode() {
        return this.subcodeLabel && this.subcodeLabel.trim() !== '';
    }

    // Simple getter to check if state and LOB are selected
    get hasStateAndLobSelected() {
        return this.selectedState && this.selectedState !== '' && this.selectedLob && this.selectedLob !== '';
    }

    handleLobChange(event) {
        try {
            const selectedValue = event.detail.value;
            console.log('handleLobChange - selectedValue:', selectedValue);
            
            this.selectedLob = selectedValue;
            
            // Update labels based on new selection
            this.updateLabels();
        } catch (error) {
            console.error('Error in handleLobChange:', error);
        }
    }

    handleStateChange(event) {
        try {
            const selectedValue = event.detail.value;
            console.log('handleStateChange - selectedValue:', selectedValue);
            
            this.selectedState = selectedValue;
            
            // Update labels based on new selection
            this.updateLabels();
        } catch (error) {
            console.error('Error in handleStateChange:', error);
        }
    }

    // Keep old methods for backward compatibility
    handleUsernameChange(event) {
        try {
            this.username = (event && event.detail && event.detail.value) || '';
        } catch (error) {
            console.error('Error in handleUsernameChange:', error);
            this.username = '';
        }
    }

    handlePasswordChange(event) {
        try {
            this.password = (event && event.detail && event.detail.value) || '';
            
            // Re-validate confirm password when main password changes
            if (this.confirmPassword) {
                this.validateConfirmPassword();
            }
        } catch (error) {
            console.error('Error in handlePasswordChange:', error);
            this.password = '';
        }
    }

    handleConfirmPasswordChange(event) {
        try {
            this.confirmPassword = (event && event.detail && event.detail.value) || '';
            
            // Real-time validation for confirm password
            this.validateConfirmPassword();
        } catch (error) {
            console.error('Error in handleConfirmPasswordChange:', error);
            this.confirmPassword = '';
        }
    }

    validateConfirmPassword() {
        // Clear any existing error first
        this.clearFieldValidationError('confirmPassword');
        
        // Only validate if both fields have values
        if (this.password && this.confirmPassword) {
            if (this.password !== this.confirmPassword) {
                this.showValidationError('confirmPassword', 'Passwords do not match');
            }
        }
    }

    handleSubcodeChange(event) {
        try {
            this.subcode = (event && event.detail && event.detail.value) || '';
        } catch (error) {
            console.error('Error in handleSubcodeChange:', error);
            this.subcode = '';
        }
    }

    resetForm() {
        this.clearForm();
        this.clearEditMode();
        this.isSaving = false; // Reset saving state
    }

    handleCancel() {
        try {
            this.clearForm();
            this.clearEditMode();
            this.isSaving = false; // Reset saving state
            
            // Dispatch a cancel event to notify the parent component
            this.dispatchEvent(new CustomEvent('editcancelled', { detail: null }));
            console.log('Edit cancelled event dispatched');

        } catch (error) {
            console.error('Error in handleCancel:', error);
        }
    }

    async handleSave() {
        // Prevent multiple save clicks - guard against fast clicking
        if (this.isSaving) {
            console.log('Save operation already in progress, ignoring click');
            return;
        }

        this.isSaving = true;

        // Clear any existing errors first
        this.clearValidationErrors();
        this.dispatchEvent(new CustomEvent('helixerrorclear'));

        // Validate all required fields
        let hasErrors = false;

        // Check if we are in default mode
        const isDefault = !this.isLoginSet || this.isDefaultCredentialEditMode || (!this.hasDefaultCredentialResult && this.parent != 'quotingTool');
        const shouldShowSubcode = this.subcodeLabel && this.subcodeLabel.trim() !== '';

        // Validate basic fields
        if (!this.username || this.username.trim() === '') {
            this.showValidationError('username', 'Username is required');
            hasErrors = true;
        }

        if (!this.password || this.password.trim() === '') {
            this.showValidationError('password', 'Password is required');
            hasErrors = true;
        }

        // Validate confirm password
        if (!this.confirmPassword || this.confirmPassword.trim() === '') {
            this.showValidationError('confirmPassword', 'Confirm password is required');
            hasErrors = true;
        } else if (this.password !== this.confirmPassword) {
            this.showValidationError('confirmPassword', 'Passwords do not match');
            hasErrors = true;
        }

        // Validate LOB
        if ((!this.selectedLob || this.selectedLob === '') && !isDefault) {
            this.showValidationError('lob', 'Please select a LOB');
            hasErrors = true;
        }

        // Validate state
        if ((!this.selectedState || this.selectedState === '') && !isDefault) {
            this.showValidationError('state', 'Please select a state');
            hasErrors = true;
        }

        // Validate subcode
        if (shouldShowSubcode && (!this.subcode || this.subcode.trim() === '')) {
            this.showValidationError('subcode', 'Subcode is required');
            hasErrors = true;
        }

        // Additional system validations
        if (!this._selectedCarrier?.carrierCode || !this.agentId) {
            console.error('Carrier code and agent ID are required');
            hasErrors = true;
        }

        if (this.isEditMode && (!this._editData?.recordIds || this._editData.recordIds.length === 0)) {
            console.error('Record IDs are required for edit mode');
            hasErrors = true;
        }

        // Stop if there are validation errors
        if (hasErrors) {
            this.isSaving = false; // Re-enable save button
            return;
        }

        // Create a single credential payload
        const payload = {
            username: this.username || '',
            password: this.password || '',
            subcode: this.subcode || '',
            states: isDefault ? [] : [this.selectedState],
            policyTypes: isDefault ? [] : [this.selectedLob],
            recordIds: this.isEditMode ? (this._editData.recordIds || []) : [],
            agentId: this.agentId || '',
            carrierCode: this._selectedCarrier?.carrierCode || '',
            carrierName: this._selectedCarrier?.carrierName || '',
            isDefault: isDefault
        };

        console.log('handleSave - payload:', payload);

        try {
            if(!this.isEditMode){
                const credentialExists = await credentialExistsForStateAndLob({payload: payload});
                if(credentialExists){
                    this.showErrorMessage('Error', 'Credential already exists for this state and LOB');
                    this.isSaving = false;
                    return;
                }
            }

            const savePromise = this.isEditMode 
                ? editCredential({payload: payload}) 
                : saveCredential({payload: payload});
            
            savePromise.then(() => {
                this.isSaving = false; // Re-enable save button
                this.dispatchEvent(new CustomEvent('loginsaved', { detail: true }));
                this.clearForm(); // Clear form after successful save
                this.clearEditMode(); // Clear edit mode after successful save
            }).catch((error) => {
                console.error('Error saving login:', error);
                const message = this.extractServerErrorMessage(error);
                this.dispatchEvent(new CustomEvent('helixerror', { detail: { message } }));
            }).finally(() => {
                this.isSaving = false; // Re-enable save button
            });
        } catch (error) {
            console.error('Error in handleSave:', error);
            const message = this.extractServerErrorMessage(error);
            this.dispatchEvent(new CustomEvent('helixerror', { detail: { message } }));
            this.isSaving = false; // Re-enable save button
        }
    }

    extractServerErrorMessage(error) {
        if (!error) return 'Unable to save login. Please try again.';
        if (error.body && error.body.message) return error.body.message;
        if (Array.isArray(error.body?.pageErrors) && error.body.pageErrors.length) {
            return error.body.pageErrors.map(p => p?.message).filter(Boolean).join(' | ');
        }
        if (error.message) return error.message;
        return 'Unable to save login. Please try again.';
    }

    updateLabels() {
        // Always ensure default labels are set first
        this.setDefaultLabels();

        if (this._selectedCarrier?.carrierCode && this._selectedCarrier.carrierCode.trim() !== '') {
            console.log('updateLabels - Calling getLabels with carrierCode:', this._selectedCarrier.carrierCode);
            // Call getLabels with current carrier code and selected state/product
            getLabels({carrierCode: this._selectedCarrier.carrierCode}).then(result => {
                if (result && result.length > 0) {
                    // Find the matching label configuration based on selected state and LOB
                    const matchingLabel = this.findMatchingLabel(result);
                    if (matchingLabel) {
                        // Update the labels with the matching configuration
                        this.usernameLabel = matchingLabel.usernameLabel || 'Username';
                        this.passwordLabel = matchingLabel.passwordLabel || 'Password';
                        this.subcodeLabel = matchingLabel.subcodeLabel || '';
                        this.usernameHelperText = matchingLabel.usernameTooltip || '';
                        this.passwordHelperText = matchingLabel.passwordTooltip || '';
                        this.subcodeHelperText = matchingLabel.subcodeTooltip || '';
                    }
                }
            }).catch(error => {
                console.error('Error updating labels:', error);
            });
        } else {
            console.warn('updateLabels - carrierCode is empty or null, using default labels');
        }
    }

    setDefaultLabels() {
        console.log('setDefaultLabels called - setting default values');
        this.usernameLabel = 'Username';
        this.passwordLabel = 'Password';
        this.subcodeLabel = '';
        this.usernameHelperText = '';
        this.passwordHelperText = '';
        this.subcodeHelperText = '';
        console.log('setDefaultLabels - After setting defaults - usernameLabel:', this.usernameLabel, 'passwordLabel:', this.passwordLabel, 'subcodeLabel:', this.subcodeLabel);
    }

    findMatchingLabel(labels) {
        const defaultLabel = labels.find(label => label.isDefault);

        if(!this.isLoginSet){
            return defaultLabel;
        }

        // If no state or LOB is selected, return default label
        if (!this.selectedState || this.selectedState === '' || !this.selectedLob || this.selectedLob === '') {
            return defaultLabel;
        }
        
        // Find the first label configuration that matches the selected state and LOB
        for (const label of labels) {
            const hasMatchingState = label.states && label.states.includes(this.selectedState);
            const hasMatchingLob = label.policyTypes && label.policyTypes.includes(this.selectedLob);
            
            if (hasMatchingState && hasMatchingLob) {
                // Return the first matching label
                return label;
            }
        }
        
        // Return default label if no matching label found
        return defaultLabel;
    }

    // Validation error handling methods
    showValidationError(fieldName, message) {
        try {
            // Handle general errors
            if (fieldName === 'general') {
                this.hasGeneralError = true;
                this.generalErrorMessage = message;
                return;
            }

            // Use a small delay to ensure DOM is ready
            setTimeout(() => {
                console.log(`Showing validation error for ${fieldName}: ${message}`);
                
                // Show error message
                const errorElement = this.template.querySelector(`[data-error="${fieldName}"]`);
                console.log(`Error element found for ${fieldName}:`, errorElement);
                if (errorElement) {
                    errorElement.textContent = message;
                    errorElement.classList.remove('slds-hide');
                    console.log(`Error message displayed for ${fieldName}`);
                } else {
                    console.warn(`No error element found for ${fieldName}`);
                }

                // Add error styling to form element
                const formElement = this.template.querySelector(`[data-field="${fieldName}"]`);
                console.log(`Form element found for ${fieldName}:`, formElement);
                if (formElement) {
                    formElement.classList.add('slds-has-error');
                    console.log(`Error styling added to form element for ${fieldName}`);
                } else {
                    console.warn(`No form element found for ${fieldName}`);
                }

                // For lightning-input components, add error styling
                const inputElements = this.template.querySelectorAll('lightning-input');
                console.log(`Found ${inputElements.length} lightning-input elements`);
                inputElements.forEach(input => {
                    // Find the parent form element to check the data-field attribute
                    const parentFormElement = input.closest('[data-field]');
                    if (parentFormElement && parentFormElement.getAttribute('data-field') === fieldName) {
                        input.classList.add('slds-has-error');
                        console.log(`Error styling added to lightning-input for ${fieldName}`);
                    }
                });
            }, 0);
        } catch (error) {
            console.error(`Error showing validation error for ${fieldName}:`, error);
        }
    }

    showGeneralError(message) {
        this.hasGeneralError = true;
        this.generalErrorMessage = message;
    }

    clearFieldValidationError(fieldName) {
        try {
            setTimeout(() => {
                // Hide error message for specific field
                const errorElement = this.template.querySelector(`[data-error="${fieldName}"]`);
                if (errorElement) {
                    errorElement.classList.add('slds-hide');
                }

                // Remove error styling from form element
                const formElement = this.template.querySelector(`[data-field="${fieldName}"]`);
                if (formElement) {
                    formElement.classList.remove('slds-has-error');
                }

                // Remove error styling from lightning-input components
                const inputElements = this.template.querySelectorAll('lightning-input');
                inputElements.forEach(input => {
                    const parentFormElement = input.closest('[data-field]');
                    if (parentFormElement && parentFormElement.getAttribute('data-field') === fieldName) {
                        input.classList.remove('slds-has-error');
                    }
                });
            }, 0);
        } catch (error) {
            console.error(`Error clearing validation error for ${fieldName}:`, error);
        }
    }

    clearValidationErrors() {
        try {
            // Clear general errors
            this.hasGeneralError = false;
            this.generalErrorMessage = '';

            // Hide all error messages
            const errorElements = this.template.querySelectorAll('[data-error]');
            errorElements.forEach(element => {
                element.classList.add('slds-hide');
            });

            // Remove error styling from form elements
            const formElements = this.template.querySelectorAll('[data-field]');
            formElements.forEach(element => {
                element.classList.remove('slds-has-error');
            });

            // Remove error styling from lightning-input components
            const inputElements = this.template.querySelectorAll('lightning-input');
            inputElements.forEach(input => {
                input.classList.remove('slds-has-error');
            });
        } catch (error) {
            console.error('Error clearing validation errors:', error);
        }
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
}
