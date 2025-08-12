import { LightningElement, track, api, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import getLabels from '@salesforce/apex/RI_EnigmaController.getLabels';
import saveCredential from '@salesforce/apex/RI_EnigmaController.saveCredential';
import editCredential from '@salesforce/apex/RI_EnigmaController.editCredential';

export default class LoginEntry extends LightningElement {
    _selectedCarrier = null;
    @api parent; // to determine if we are in quotingTool or enigma flow
    @api agentId;
    
    @track selectedLobs = ['Homeowners', 'Personal Auto'];
    @track selectedStates = [];
    @track username = '';
    @track password = '';
    @track subcode = '';
    @track isEditMode = false; // Track if we're in edit mode
    @track lobSelectorValue = '';
    @track stateSelectorValue = '';
    
    // Watchers for combobox values
    get lobSelectorValueWatcher() {
        return this.lobSelectorValue;
    }
    
    get stateSelectorValueWatcher() {
        return this.stateSelectorValue;
    }

    @api
    get selectedCarrier() {
        return this._selectedCarrier;
    }
    
    set selectedCarrier(value) {
        console.log('selectedCarrier setter called with:', value);
        console.log('parent:', this.parent);
        this._selectedCarrier = value;
        
        // Prefill states and policy types from selectedCarrier if not in edit mode
        if (value && !this.isEditMode && this.parent === 'quotingTool') {
            this.prefillFromSelectedCarrier();
        }
    }

    // Use a setter to watch for editData changes
    _editData = null;
    
    @api
    get editData() {
        return this._editData;
    }
    
    set editData(value) {
        console.log('editData setter called with:', value);
        
        // Always clear the form when editData changes to ensure clean state
        this.clearForm();
        
        this._editData = value;
        
        // If we have edit data, prefill the form
        if (value) {
            console.log('Prefilling form with new edit data');
            // Use a small delay to ensure the form is properly cleared before prefilling
            setTimeout(() => {
                this.prefillFormWithEditData();
            }, 50);
        }
    }

    // Dynamic labels from API
    usernameLabel = 'Username';
    passwordLabel = 'Password';
    subcodeLabel = '';
    usernameHelperText = '';
    passwordHelperText = '';
    subcodeHelperText = '';
    
    // Dynamic options for LOB and states
    @track allLobOptions = [
        { label: 'Flood', value: 'Flood' },
        { label: 'Homeowners', value: 'Homeowners' },
        { label: 'Personal Auto', value: 'Personal Auto' }
    ];
    @track allStateOptions = []; // Starting with empty, will be populated from wire service
    
    // Internal properties to store picklist data
    @track _lobOptionsFromPicklist = [];
    @track _stateOptionsFromPicklist = [];

    // Loggers for picklist values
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

    // Wire service change handlers
    get statePicklistValuesChanged() {
        return this.statePicklistValues;
    }

    get policyTypePicklistValuesChanged() {
        return this.policyTypePicklistValues;
    }

    connectedCallback() {
        console.log('LoginEntry connectedCallback - carrierCode:', this._selectedCarrier?.carrierCode);
        console.log('LoginEntry connectedCallback - parent:', this.parent);
        
        // Only clear form if we're not in edit mode
        if (!this.isEditMode) {
            this.clearForm();
        }

        this.usernameLabel = 'Username';
        this.passwordLabel = 'Password';
    }

    disconnectedCallback() {
        // Clear any lingering state when component disconnects
        this.clearForm();
        this.clearEditMode();
    }

    // Method to manually refresh state options from picklist data
    refreshStateOptions() {
        if (this.statePicklistValues.data && this.statePicklistValues.data.values) {
            console.log('Manually refreshing state options from picklist data');
            this._stateOptionsFromPicklist = this.statePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
            this.allStateOptions = [...this._stateOptionsFromPicklist];
            console.log('Refreshed allStateOptions:', this.allStateOptions);
            console.log('Refreshed allStateOptions length:', this.allStateOptions.length);
        } else {
            console.warn('Cannot refresh state options - picklist data not available');
        }
    }

    // Wire service change handlers
    renderedCallback() {
        // Update tracked properties when picklist data becomes available
        if (this.statePicklistValues.data && !this.__statePicklistLogged) {
            console.log('State picklist values loaded:', this.statePicklistValues.data.values);
            this._stateOptionsFromPicklist = this.statePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
            this.allStateOptions = [...this._stateOptionsFromPicklist];
            console.log('Updated allStateOptions:', this.allStateOptions);
            console.log('allStateOptions length:', this.allStateOptions.length);
            this.__statePicklistLogged = true;
        }
        
        if (this.policyTypePicklistValues.data && !this.__policyTypePicklistLogged) {
            console.log('Policy Type picklist values loaded:', this.policyTypePicklistValues.data.values);
            this._lobOptionsFromPicklist = this.policyTypePicklistValues.data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
            this.allLobOptions = [...this._lobOptionsFromPicklist];
            console.log('Updated allLobOptions:', this.allLobOptions);
            this.__policyTypePicklistLogged = true;
        }
        
        // Log errors if any
        if (this.statePicklistError && !this.__statePicklistErrorLogged) {
            console.error('State picklist error:', this.statePicklistError);
            this.__statePicklistErrorLogged = true;
        }
        
        if (this.policyTypePicklistError && !this.__policyTypePicklistErrorLogged) {
            console.error('Policy Type picklist error:', this.policyTypePicklistError);
            this.__policyTypePicklistErrorLogged = true;
        }
        
        // Ensure comboboxes are cleared when in edit mode and form is rendered
        if (this.isEditMode) {
            this.clearComboboxSelections();
        }
        
        // Log current state for debugging
        if (this.allStateOptions && this.allStateOptions.length > 0) {
            console.log('renderedCallback - Current allStateOptions:', this.allStateOptions);
            console.log('renderedCallback - Current availableStateOptions:', this.availableStateOptions);
        }
    }

    // Method to prefill form with selectedCarrier data
    prefillFromSelectedCarrier() {
        console.log('Prefilling form from selectedCarrier:', this._selectedCarrier);
        console.log('Parent context:', this.parent);
        
        if (this._selectedCarrier && this.parent === 'quotingTool') {
            // Prefill policy types if available
            if (this._selectedCarrier.policyTypes && this._selectedCarrier.policyTypes.length > 0) {
                this.selectedLobs = [...this._selectedCarrier.policyTypes];
                console.log('Prefilled LOBs from selectedCarrier for quotingTool:', this.selectedLobs);
            }
            
            // Prefill states if available
            if (this._selectedCarrier.states && this._selectedCarrier.states.length > 0) {
                this.selectedStates = [...this._selectedCarrier.states];
                console.log('Prefilled states from selectedCarrier for quotingTool:', this.selectedStates);
            }
            
            // Update labels based on the prefilled data
            this.updateLabels();
        }
    }

    // Method to prefill form with edit data
    prefillFormWithEditData() {
        console.log('Prefilling form with edit data:', this._editData);
        
        if (this._editData) {
            this.isEditMode = true;
            
            // Prefill basic fields
            this.username = this._editData.username || '';
            this.password = this._editData.originalPassword || this._editData.password || '';
            this.subcode = this._editData.subcode || '';
            
            // Prefill states (convert comma-separated string to array)
            if (this._editData.state) {
                this.selectedStates = this._editData.state.split(',').map(s => s.trim()).filter(s => s);
            } else {
                this.selectedStates = [];
            }
            
            // Prefill LOBs (convert comma-separated string to array)
            if (this._editData.lobs) {
                this.selectedLobs = this._editData.lobs.split(',').map(l => l.trim()).filter(l => l);
            } else {
                this.selectedLobs = [];
            }
            
            console.log('Form prefilled - username:', this.username, 'states:', this.selectedStates, 'lobs:', this.selectedLobs);
        } else {
            // Set default LOBs when not in edit mode
            this.selectedLobs = ['Homeowners', 'Personal Auto'];
            this.selectedStates = [];
        }
    }

    // Method to clear edit mode
    clearEditMode() {
        this.isEditMode = false;
        this._editData = null;
    }

    // Method to clear the form completely
    clearForm() {
        // Clear basic form fields
        this.username = '';
        this.password = '';
        this.usernameLabel = 'Username';
        this.passwordLabel = 'Password';
        this.subcodeLabel = '';
        this.usernameHelperText = '';
        this.passwordHelperText = '';
        this.subcodeHelperText = '';
        this.subcode = '';
        this.isEditMode = false;
        
        // Reset LOBs and states based on parent context
        if (this.parent === 'quotingTool' && this._selectedCarrier) {
            // For quoting tool, prefill from selectedCarrier
            if (this._selectedCarrier.policyTypes && this._selectedCarrier.policyTypes.length > 0) {
                this.selectedLobs = [...this._selectedCarrier.policyTypes];
            } else {
                this.selectedLobs = [];
            }
            
            if (this._selectedCarrier.states && this._selectedCarrier.states.length > 0) {
                this.selectedStates = [...this._selectedCarrier.states];
            } else {
                this.selectedStates = [];
            }
        } else {
            // For Enigma flow, use default values
            this.selectedLobs = ['Homeowners', 'Personal Auto'];
            this.selectedStates = [];
        }
        
        // Clear combobox selections
        this.clearComboboxSelections();
        
        // Clear any validation errors
        this.clearValidationErrors();
    }

    // Method to clear combobox selections
    clearComboboxSelections() {
        const lobSelector = this.template.querySelector('[name="lobSelector"]');
        const stateSelector = this.template.querySelector('[name="stateSelector"]');
        
        if (lobSelector) {
            lobSelector.value = '';
        }
        if (stateSelector) {
            stateSelector.value = '';
        }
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
        const filtered = this.allLobOptions.filter(option => 
            !this.selectedLobs.includes(option.value)
        );
        
        console.log('availableLobOptions - current lobSelectorValue:', this.lobSelectorValue);
        console.log('availableLobOptions - selectedLobs length:', this.selectedLobs.length);
        console.log('availableLobOptions - selectedLobs contents:', JSON.stringify(this.selectedLobs));
        console.log('availableLobOptions - filtered length:', filtered.length);
        return filtered;
    }

    get availableStateOptions() {
        const filtered = this.allStateOptions.filter(option => 
            !this.selectedStates.includes(option.value)
        );
        
        console.log('availableStateOptions - current stateSelectorValue:', this.stateSelectorValue);
        console.log('availableStateOptions - selectedStates length:', this.selectedStates.length);
        console.log('availableStateOptions - selectedStates contents:', JSON.stringify(this.selectedStates));
        console.log('availableStateOptions - allStateOptions length:', this.allStateOptions.length);
        console.log('availableStateOptions - allStateOptions contents:', JSON.stringify(this.allStateOptions));
        console.log('availableStateOptions - filtered length:', filtered.length);
        console.log('availableStateOptions - filtered contents:', JSON.stringify(filtered));
        return filtered;
    }

    get saveButtonLabel() {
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

    // Getter to check if subcode field should be shown
    get shouldShowSubcode() {
        return this.subcodeLabel && this.subcodeLabel.trim() !== '';
    }

    handleLobAdd(event) {
        try {
            if (!event || !event.target) {
                console.warn('handleLobAdd: Invalid event object');
                return;
            }
            
            const selectedValue = event.target.value;
            console.log('handleLobAdd - selectedValue:', selectedValue);
            console.log('handleLobAdd - current selectedLobs length:', this.selectedLobs.length);
            console.log('handleLobAdd - current selectedLobs contents:', JSON.stringify(this.selectedLobs));
            
            if (selectedValue && selectedValue !== '' && !this.selectedLobs.includes(selectedValue)) {
                // Force reactivity
                const currentLobs = [...this.selectedLobs];
                currentLobs.push(selectedValue);
                this.selectedLobs = currentLobs;
                
                console.log('handleLobAdd - after update selectedLobs length:', this.selectedLobs.length);
                console.log('handleLobAdd - after update selectedLobs contents:', JSON.stringify(this.selectedLobs));
                
                // Update labels based on new selection
                this.updateLabels();
            }
            
            // Clear the select element
            event.target.value = '';
        } catch (error) {
            console.error('Error in handleLobAdd:', error);
        }
    }

    handleStateAdd(event) {
        try {
            if (!event || !event.target) {
                console.warn('handleStateAdd: Invalid event object');
                return;
            }
            
            const selectedValue = event.target.value;
            console.log('handleStateAdd - selectedValue:', selectedValue);
            console.log('handleStateAdd - current selectedStates length:', this.selectedStates.length);
            console.log('handleStateAdd - current selectedStates contents:', JSON.stringify(this.selectedStates));
            
            if (selectedValue && selectedValue !== '' && !this.selectedStates.includes(selectedValue)) {
                // Force reactivity by using a different approach
                const currentStates = [...this.selectedStates];
                currentStates.push(selectedValue);
                this.selectedStates = currentStates;
                
                console.log('handleStateAdd - after update selectedStates length:', this.selectedStates.length);
                console.log('handleStateAdd - after update selectedStates contents:', JSON.stringify(this.selectedStates));
                
                // Update labels based on new selection
                this.updateLabels();
            }
            
            // Clear the select element
            event.target.value = '';
        } catch (error) {
            console.error('Error in handleStateAdd:', error);
        }
    }

    handleLobRemove(event) {
        // Get the LOB name from data-name attribute
        // Handle clicks on the icon vs the button
        let lobToRemove = event.target.dataset.name;
        if (!lobToRemove) {
            // If clicking on the icon, get the button's data-name
            const button = event.target.closest('button');
            lobToRemove = button?.dataset?.name;
        }
        
        if (lobToRemove) {
            this.selectedLobs = this.selectedLobs.filter(lob => lob !== lobToRemove);
            this.updateLabels();
            
            // Clear the select element
            const selectElement = this.template.querySelector('[name="lobSelector"]');
            if (selectElement) {
                selectElement.value = '';
            }
        }
    }

    handleStateRemove(event) {
        // Get the state name from data-name attribute
        // Handle clicks on the button
        let stateToRemove = event.target.dataset.name;
        if (!stateToRemove) {
            // If clicking on the icon, get the button's data-name
            const button = event.target.closest('button');
            stateToRemove = button?.dataset?.name;
        }
        
        if (stateToRemove) {
            this.selectedStates = this.selectedStates.filter(state => state !== stateToRemove);
            this.updateLabels();
            
            // Clear the select element
            const selectElement = this.template.querySelector('[name="stateSelector"]');
            if (selectElement) {
                selectElement.value = '';
            }
        }
    }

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
        } catch (error) {
            console.error('Error in handlePasswordChange:', error);
            this.password = '';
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
    }

    handleCancel() {
        try {
            this.clearForm();
            this.clearEditMode(); 
        } catch (error) {
            console.error('Error in handleCancel:', error);
        }
    }

    handleSave() {
        console.log('handleSave - selectedCarrier:', this._selectedCarrier);
        console.log('handleSave - agentId:', this.agentId);
        console.log('handleSave - selectedLobs:', this.selectedLobs);
        console.log('handleSave - selectedStates:', this.selectedStates);
        console.log('handleSave - username:', this.username);
        console.log('handleSave - password:', this.password);
        console.log('handleSave - subcode:', this.subcode);
        console.log('handleSave - isEditMode:', this.isEditMode);

        // Clear any existing errors first
        this.clearValidationErrors();

        // Validate all required fields
        let hasErrors = false;

        // Validate username
        if (!this.username || this.username.trim() === '') {
            this.showValidationError('username', 'Username is required');
            hasErrors = true;
        }

        // Validate password
        if (!this.password || this.password.trim() === '') {
            this.showValidationError('password', 'Password is required');
            hasErrors = true;
        }

        // Validate LOBs
        if (!this.selectedLobs || this.selectedLobs.length === 0) {
            this.showValidationError('lob', 'Please select at least one LOB');
            hasErrors = true;
        }

        // Validate states
        if (!this.selectedStates || this.selectedStates.length === 0) {
            this.showValidationError('state', 'Please select at least one state');
            hasErrors = true;
        }

        // Validate subcode if shown
        if (this.shouldShowSubcode && (!this.subcode || this.subcode.trim() === '')) {
            this.showValidationError('subcode', 'This field is required');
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
            return;
        }

        // Create the payload object matching RI_EnigmaCredentialPayload Apex class structure
        const payload = {
            // Required fields from the Apex class
            username: this.username || '',
            password: this.password || '',
            states: this.selectedStates || [],
            policyTypes: this.selectedLobs || [],
            subcode: this.subcode || '',
            recordIds: this.isEditMode ? (this._editData.recordIds || []) : [], // Use recordIds for edit mode
            agentId: this.agentId || '',
            carrierCode: this._selectedCarrier?.carrierCode || '',
            carrierName: this._selectedCarrier?.carrierName || ''
        };

        console.log('handleSave - payload:', payload);

        try {
            const savePromise = this.isEditMode ? editCredential({payload: payload}) : saveCredential({payload: payload});
            
            savePromise.then(() => { 
                this.dispatchEvent(new CustomEvent('loginsaved', { detail: true }));
                this.clearForm(); // Clear form after successful save
                this.clearEditMode(); // Clear edit mode after successful save
            }).catch((error) => {
                console.error('Error saving login:', error);
                // Don't reset form on error
            });
        } catch (error) {
            console.error('Error in handleSave:', error);
        }
    }

    updateLabels() {
        // Only call getLabels if carrierCode is provided
        if (this._selectedCarrier?.carrierCode && this._selectedCarrier.carrierCode.trim() !== '') {
            console.log('updateLabels - Calling getLabels with carrierCode:', this._selectedCarrier.carrierCode);
            // Call getLabels with current carrier code and selected states/products
            getLabels({carrierCode: this._selectedCarrier.carrierCode}).then(result => {
                console.log('updateLabels - getLabels result:', result);
                if (result && result.length > 0) {
                    // Find the matching label configuration based on selected states and LOBs
                    const matchingLabel = this.findMatchingLabel(result);
                    if (matchingLabel) {
                        console.log('updateLabels - matchingLabel:', matchingLabel);
                        this.usernameLabel = matchingLabel.usernameLabel || 'Username';
                        this.passwordLabel = matchingLabel.passwordLabel || 'Password';
                        this.subcodeLabel = matchingLabel.subcodeLabel || '';
                        this.usernameHelperText = matchingLabel.usernameTooltip || '';
                        this.passwordHelperText = matchingLabel.passwordTooltip || '';
                        this.subcodeHelperText = matchingLabel.subcodeTooltip || '';
                    } else {
                        // If no matching criteria is found, set default values
                        this.setDefaultLabels();
                    }
                } else {
                    this.setDefaultLabels();
                }
            }).catch(error => {
                console.error('Error updating labels:', error);
            });
        } else {
            console.warn('updateLabels - carrierCode is empty or null, skipping getLabels call');
        }
    }

    setDefaultLabels() {
        this.usernameLabel = 'Username';
        this.passwordLabel = 'Password';
        this.subcodeLabel = '';
        this.usernameHelperText = '';
        this.passwordHelperText = '';
        this.subcodeHelperText = '';
    }

    findMatchingLabel(labels) {
        // If no states or LOBs are selected, return null to use default labels
        if (this.selectedStates.length === 0 || this.selectedLobs.length === 0) {
            return null;
        }
        
        // Find the label configuration that matches the selected states and LOBs
        for (const label of labels) {
            const hasMatchingStates = this.selectedStates.length === 0 || 
                this.selectedStates.some(state => label.states && label.states.includes(state));
            const hasMatchingLobs = this.selectedLobs.length === 0 || 
                this.selectedLobs.some(lob => label.policyTypes && label.policyTypes.includes(lob));
            
            if (hasMatchingStates && hasMatchingLobs) {
                return label;
            }
        }
        
        // Return null if no specific match found
        return null;
    }

    // Validation error handling methods
    showValidationError(fieldName, message) {
        try {
            // Show error message
            const errorElement = this.template.querySelector(`[data-error="${fieldName}"]`);
            if (errorElement) {
                errorElement.textContent = message;
                errorElement.classList.remove('slds-hide');
            }

            // Add error styling to form element
            const formElement = this.template.querySelector(`[data-field="${fieldName}"]`);
            if (formElement) {
                formElement.classList.add('slds-has-error');
            }

            // For lightning-input components, add error styling
            const inputElements = this.template.querySelectorAll('lightning-input');
            inputElements.forEach(input => {
                const fieldLabel = input.label?.toLowerCase();
                if ((fieldName === 'username' && (fieldLabel?.includes('username') || input.type === 'text')) ||
                    (fieldName === 'password' && input.type === 'password') ||
                    (fieldName === 'subcode' && fieldLabel?.includes('subcode'))) {
                    input.classList.add('slds-has-error');
                }
            });
        } catch (error) {
            console.error(`Error showing validation error for ${fieldName}:`, error);
        }
    }

    clearValidationErrors() {
        try {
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
}