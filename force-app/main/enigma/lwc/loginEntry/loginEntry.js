import { LightningElement, track, api, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import getLabels from '@salesforce/apex/RI_EnigmaController.getLabels';
import saveMultiCredentials from '@salesforce/apex/RI_EnigmaController.saveMultiCredentials';
import editMultiCredentials from '@salesforce/apex/RI_EnigmaController.editMultiCredentials';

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
    @track usernameLabel = 'Username';
    @track passwordLabel = 'Password';
    @track subcodeLabel = '';
    @track usernameHelperText = '';
    @track passwordHelperText = '';
    @track subcodeHelperText = '';
    
    // Reactive property to force template updates when labels change
    @track _labelUpdateTrigger = 0;
    
    // Track form field values for each group
    _fieldValues = new Map();
    
    // General error handling properties
    @track hasGeneralError = false;
    @track generalErrorMessage = '';
    
    // New property to store all matching labels for display
    @track allMatchingLabels = [];
    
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
        } else {
            // If in edit mode, still ensure default labels are set
            this.setDefaultLabels();
        }
        
        // Force template update
        this._labelUpdateTrigger++;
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
            
            // Initialize field values map with edit data
            this._fieldValues.set('username_0', this.username);
            this._fieldValues.set('password_0', this.password);
            if (this.subcode) {
                this._fieldValues.set('subcode_0', this.subcode);
            }
            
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
            
            // Update labels and form fields after prefilling
            this.updateLabels();
        } else {
            // Set default LOBs when not in edit mode
            this.selectedLobs = ['Homeowners', 'Personal Auto'];
            this.selectedStates = [];
            
            // Ensure default labels are set
            this.setDefaultLabels();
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
        this.subcode = '';
        this.isEditMode = false;
        
        // Clear stored field values
        this._fieldValues.clear();
        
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
        
        // Set default labels (this will also clear allMatchingLabels and force template update)
        this.setDefaultLabels();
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

    // Getter to check if we have matching labels to display
    get hasMatchingLabels() {
        return this.allMatchingLabels && this.allMatchingLabels.length > 0;
    }

    // Getter to check if subcode field should be shown
    get shouldShowSubcode() {
        return this.subcodeLabel && this.subcodeLabel.trim() !== '';
    }

    // Getter that returns form fields grouped by label configuration
    get formFieldsByState() {
        // Access the trigger to ensure reactivity
        const trigger = this._labelUpdateTrigger;
        console.log('formFieldsByState getter called - trigger:', trigger);
        
        // If no states or LOBs are selected, return empty array
        if (!this.selectedStates || this.selectedStates.length === 0 || !this.selectedLobs || this.selectedLobs.length === 0) {
            return [];
        }
        
        const labelGroups = [];
        const statesWithLabels = new Set();
        
        // First, create groups for states with specific labels
        if (this.allMatchingLabels && this.allMatchingLabels.length > 0) {
            this.allMatchingLabels.forEach((label, index) => {
                if (label.states && Array.isArray(label.states)) {
                    // Filter states to only show those that are actually selected by the user
                    const selectedStatesForThisLabel = label.states.filter(state => 
                        this.selectedStates.includes(state)
                    );
                    
                    // Only create a group if there are selected states for this label
                    if (selectedStatesForThisLabel.length > 0) {
                        // Track which states have labels
                        selectedStatesForThisLabel.forEach(state => statesWithLabels.add(state));
                        
                        const group = {
                            key: `label_${index}`,
                            states: selectedStatesForThisLabel,
                            statesDisplay: selectedStatesForThisLabel.length > 1 
                                ? `States: ${selectedStatesForThisLabel.join(', ')}` 
                                : `State: ${selectedStatesForThisLabel[0]}`,
                            fields: []
                        };
                    
                        // Add username field if it exists
                        if (label.usernameLabel) {
                            group.fields.push({
                                key: `username_${index}`,
                                type: 'text',
                                label: label.usernameLabel,
                                value: this._fieldValues.get(`username_${index}`) || '',
                                helperText: label.usernameTooltip || '',
                                hasHelperText: !!(label.usernameTooltip && label.usernameTooltip.trim()),
                                required: true,
                                errorMessage: `${label.usernameLabel} is required`,
                                onChange: (event) => this.handleFieldChange(event, `username_${index}`)
                            });
                        }
                        
                        // Add password field if it exists
                        if (label.passwordLabel) {
                            group.fields.push({
                                key: `password_${index}`,
                                type: 'password',
                                label: label.passwordLabel,
                                value: this._fieldValues.get(`password_${index}`) || '',
                                helperText: label.passwordTooltip || '',
                                hasHelperText: !!(label.passwordTooltip && label.passwordTooltip.trim()),
                                required: true,
                                errorMessage: `${label.passwordLabel} is required`,
                                onChange: (event) => this.handleFieldChange(event, `password_${index}`)
                            });
                        }
                        
                        // Add subcode field if it exists
                        if (label.subcodeLabel && label.subcodeLabel.trim()) {
                            group.fields.push({
                                key: `subcode_${index}`,
                                type: 'text',
                                label: label.subcodeLabel,
                                value: this._fieldValues.get(`subcode_${index}`) || '',
                                helperText: label.subcodeTooltip || '',
                                hasHelperText: !!(label.subcodeTooltip && label.subcodeTooltip.trim()),
                                required: true,
                                errorMessage: `${label.subcodeLabel} is required`,
                                onChange: (event) => this.handleFieldChange(event, `subcode_${index}`)
                            });
                        }
                        
                        labelGroups.push(group);
                    }
                }
            });
        }
        
        // Now create a default group for states without labels
        const statesWithoutLabels = this.selectedStates.filter(state => !statesWithLabels.has(state));
        if (statesWithoutLabels.length > 0) {
            const defaultGroup = {
                key: 'default_labels',
                states: statesWithoutLabels,
                statesDisplay: statesWithoutLabels.length > 1 
                    ? `States: ${statesWithoutLabels.join(', ')}` 
                    : `State: ${statesWithoutLabels[0]}`,
                fields: []
            };
            
            // Add default username field
            defaultGroup.fields.push({
                key: 'username_default',
                type: 'text',
                label: this.usernameLabel || 'Username',
                value: this._fieldValues.get('username_default') || '',
                helperText: this.usernameHelperText || '',
                hasHelperText: !!(this.usernameHelperText && this.usernameHelperText.trim()),
                required: true,
                errorMessage: `${this.usernameLabel || 'Username'} is required`,
                onChange: (event) => this.handleFieldChange(event, 'username_default')
            });
            
            // Add default password field
            defaultGroup.fields.push({
                key: 'password_default',
                type: 'password',
                label: this.passwordLabel || 'Password',
                value: this._fieldValues.get('password_default') || '',
                helperText: this.passwordHelperText || '',
                hasHelperText: !!(this.passwordHelperText && this.passwordHelperText.trim()),
                required: true,
                errorMessage: `${this.passwordLabel || 'Password'} is required`,
                onChange: (event) => this.handleFieldChange(event, 'password_default')
            });
            
            // Add default subcode field if it exists
            if (this.subcodeLabel && this.subcodeLabel.trim()) {
                defaultGroup.fields.push({
                    key: 'subcode_default',
                    type: 'text',
                    label: this.subcodeLabel,
                    value: this._fieldValues.get('subcode_default') || '',
                    helperText: this.subcodeHelperText || '',
                    hasHelperText: !!(this.subcodeHelperText && this.subcodeHelperText.trim()),
                    required: true,
                    errorMessage: `${this.subcodeLabel} is required`,
                    onChange: (event) => this.handleFieldChange(event, 'subcode_default')
                });
            }
            
            labelGroups.push(defaultGroup);
        }
        
        // Sort by states for consistent ordering
        const result = labelGroups.sort((a, b) => a.states[0].localeCompare(b.states[0]));
        console.log('formFieldsByState returning:', result);
        return result;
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

    handleFieldChange(event, fieldKey) {
        try {
            const value = (event && event.detail && event.detail.value) || '';
            
            // Store the value in the field values map
            this._fieldValues.set(fieldKey, value);
            
            // Update the corresponding component property for backward compatibility
            if (fieldKey.startsWith('username_')) {
                this.username = value;
            } else if (fieldKey.startsWith('password_')) {
                this.password = value;
            } else if (fieldKey.startsWith('subcode_')) {
                this.subcode = value;
            }
            
            console.log(`Field ${fieldKey} updated to:`, value);
        } catch (error) {
            console.error(`Error in handleFieldChange for ${fieldKey}:`, error);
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
        console.log('handleSave - isEditMode:', this.isEditMode);

        // Clear any existing errors first
        this.clearValidationErrors();

        // Validate all required fields
        let hasErrors = false;

        // Get all form fields to validate
        const allFormFields = this.formFieldsByState.flatMap(group => group.fields);
        console.log('handleSave - allFormFields:', allFormFields);

        // Validate that we have at least one set of credentials
        const usernameFields = allFormFields.filter(field => field.key.startsWith('username_'));
        const passwordFields = allFormFields.filter(field => field.key.startsWith('password_'));
        const subcodeFields = allFormFields.filter(field => field.key.startsWith('subcode_'));

        // Check if we have any form fields to validate
        if (allFormFields.length === 0) {
            this.showValidationError('general', 'No credential fields available. Please select states and LOBs.');
            hasErrors = true;
        }

        // Validate username fields
        usernameFields.forEach(field => {
            if (!field.value || field.value.trim() === '') {
                this.showValidationError(field.key, `${field.label} is required`);
                hasErrors = true;
            }
        });

        // Validate password fields
        passwordFields.forEach(field => {
            if (!field.value || field.value.trim() === '') {
                this.showValidationError(field.key, `${field.label} is required`);
                hasErrors = true;
            }
        });

        // Validate subcode fields
        subcodeFields.forEach(field => {
            if (!field.value || field.value.trim() === '') {
                this.showValidationError(field.key, `${field.label} is required`);
                hasErrors = true;
            }
        });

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

        // Create a list of credential payloads, one for each label group
        const credentialPayloads = [];

        // Group fields by their label configuration
        const labelGroups = this.formFieldsByState;
        for (const labelGroup of labelGroups) {
            const usernameField = labelGroup.fields.find(f => f.key.startsWith('username_'));
            const passwordField = labelGroup.fields.find(f => f.key.startsWith('password_'));
            const subcodeField = labelGroup.fields.find(f => f.key.startsWith('subcode_'));

            if (usernameField && passwordField) {
                // Create a standard RI_EnigmaCredentialPayload for this group
                const payload = {
                    username: usernameField.value || '',
                    password: passwordField.value || '',
                    subcode: subcodeField ? subcodeField.value || '' : '',
                    states: labelGroup.states,
                    policyTypes: this.selectedLobs || [],
                    recordIds: this.isEditMode ? (this._editData.recordIds || []) : [],
                    agentId: this.agentId || '',
                    carrierCode: this._selectedCarrier?.carrierCode || '',
                    carrierName: this._selectedCarrier?.carrierName || ''
                };

                credentialPayloads.push(payload);
            }
        }

        // Log all field values for debugging
        console.log('handleSave - usernameFields values:', usernameFields.map(f => ({ key: f.key, value: f.value, label: f.label })));
        console.log('handleSave - passwordFields values:', passwordFields.map(f => ({ key: f.key, value: f.value, label: f.label })));
        console.log('handleSave - subcodeFields values:', subcodeFields.map(f => ({ key: f.key, value: f.value, label: f.label })));

        console.log('handleSave - credentialPayloads:', credentialPayloads);

        try {
            const savePromise = this.isEditMode 
                ? editMultiCredentials({payloads: credentialPayloads}) 
                : saveMultiCredentials({payloads: credentialPayloads});
            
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
        // Always ensure default labels are set first
        this.setDefaultLabels();
        
        // Only call getLabels if carrierCode is provided
        if (this._selectedCarrier?.carrierCode && this._selectedCarrier.carrierCode.trim() !== '') {
            console.log('updateLabels - Calling getLabels with carrierCode:', this._selectedCarrier.carrierCode);
            // Call getLabels with current carrier code and selected states/products
            getLabels({carrierCode: this._selectedCarrier.carrierCode}).then(result => {
                console.log('updateLabels - getLabels result:', result);
                if (result && result.length > 0) {
                    // Find the matching label configuration based on selected states and LOBs
                    this.allMatchingLabels = this.findMatchingLabel(result);
                    if (this.allMatchingLabels.length > 0) {
                        console.log('updateLabels - matchingLabel:', this.allMatchingLabels);
                        console.log('updateLabels - Before setting labels - usernameLabel:', this.usernameLabel, 'passwordLabel:', this.passwordLabel, 'subcodeLabel:', this.subcodeLabel);
                        
                        // Force template update
                        this._labelUpdateTrigger++;
                    }
                    // Note: We don't call setDefaultLabels() here anymore since defaults are already set
                }
                // Note: We don't call setDefaultLabels() here anymore since defaults are already set
            }).catch(error => {
                console.error('Error updating labels:', error);
                // Keep the default labels that were already set
            });
        } else {
            console.warn('updateLabels - carrierCode is empty or null, using default labels');
            // Default labels are already set above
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
        this.allMatchingLabels = []; // Clear specific labels when setting defaults
        console.log('setDefaultLabels - After setting defaults - usernameLabel:', this.usernameLabel, 'passwordLabel:', this.passwordLabel, 'subcodeLabel:', this.subcodeLabel);
        
        // Force template update
        this._labelUpdateTrigger++;
    }

    findMatchingLabel(labels) {
        // If no states or LOBs are selected, return empty array
        if (this.selectedStates.length === 0 || this.selectedLobs.length === 0) {
            return [];
        }
        
        // Find the label configuration that matches the selected states and LOBs
        const matchingLabels = [];
        for (const label of labels) {
            const hasMatchingStates =
            this.selectedStates.some(state => label.states && label.states.includes(state));
            const hasMatchingLobs = 
                this.selectedLobs.some(lob => label.policyTypes && label.policyTypes.includes(lob));
            
            if (hasMatchingStates && hasMatchingLobs) {
                // Check if this label configuration is already in the array to prevent duplicates
                const isDuplicate = matchingLabels.some(existingLabel => 
                    existingLabel.usernameLabel === label.usernameLabel &&
                    existingLabel.passwordLabel === label.passwordLabel &&
                    existingLabel.subcodeLabel === label.subcodeLabel &&
                    existingLabel.usernameTooltip === label.usernameTooltip &&
                    existingLabel.passwordTooltip === label.passwordTooltip &&
                    existingLabel.subcodeTooltip === label.subcodeTooltip &&
                    JSON.stringify(existingLabel.states?.sort()) === JSON.stringify(label.states?.sort()) &&
                    JSON.stringify(existingLabel.policyTypes?.sort()) === JSON.stringify(label.policyTypes?.sort())
                );
                
                if (!isDuplicate) {
                    matchingLabels.push(label);
                }
            }
        }
        
        // Return all matching labels
        return matchingLabels;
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
                // Find the parent form element to check the data-field attribute
                const parentFormElement = input.closest('[data-field]');
                if (parentFormElement && parentFormElement.getAttribute('data-field') === fieldName) {
                    input.classList.add('slds-has-error');
                }
            });
        } catch (error) {
            console.error(`Error showing validation error for ${fieldName}:`, error);
        }
    }

    showGeneralError(message) {
        this.hasGeneralError = true;
        this.generalErrorMessage = message;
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
}