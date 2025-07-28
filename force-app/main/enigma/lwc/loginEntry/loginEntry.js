import { LightningElement, track, api, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import getLabels from '@salesforce/apex/RI_EnigmaController.getLabels';
import saveCredential from '@salesforce/apex/RI_EnigmaController.saveCredential';

export default class LoginEntry extends LightningElement {
    @api selectedCarrier;
    @api agentId;
    @track selectedLobs = [];
    @track selectedStates = [];
    @track username = '';
    @track password = '';
    @track subcode = '';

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
    @track allStateOptions = [
        { label: 'AL', value: 'AL' },
        { label: 'GA', value: 'GA' },
        { label: 'FL', value: 'FL' },
        { label: 'TX', value: 'TX' }
    ];
    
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

    connectedCallback() {
        console.log('LoginEntry connectedCallback - carrierCode:', this.selectedCarrier.carrierCode);
        
        // Only call getLabels if carrierCode is provided
        if (this.selectedCarrier.carrierCode && this.selectedCarrier.carrierCode.trim() !== '') {
            console.log('Calling getLabels with carrierCode:', this.selectedCarrier.carrierCode);
            getLabels({carrierCode: this.selectedCarrier.carrierCode}).then(result => {
                console.log('getLabels result:', result);
                if (result && result.length > 0) {
                    const labels = result[0]; // Get the first element from the array
                    this.usernameLabel = labels.usernameLabel || 'Username';
                    this.passwordLabel = labels.passwordLabel || 'Password';
                    this.subcodeLabel = labels.subcodeLabel || '';
                    this.usernameHelperText = labels.usernameTooltip || '';
                    this.passwordHelperText = labels.passwordTooltip || '';
                    this.subcodeHelperText = labels.subcodeTooltip || '';
                }
            }).catch(error => {
                console.error('Error fetching labels:', error);
            });
        } else {
            console.warn('carrierCode is empty or null, skipping getLabels call');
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

    get availableLobOptions() {
        const filtered = this.allLobOptions.filter(option => 
            !this.selectedLobs.includes(option.value)
        );
        console.log('availableLobOptions - selectedLobs length:', this.selectedLobs.length);
        console.log('availableLobOptions - selectedLobs contents:', JSON.stringify(this.selectedLobs));
        console.log('availableLobOptions - filtered length:', filtered.length);
        return filtered;
    }

    get availableStateOptions() {
        const filtered = this.allStateOptions.filter(option => 
            !this.selectedStates.includes(option.value)
        );
        console.log('availableStateOptions - selectedStates length:', this.selectedStates.length);
        console.log('availableStateOptions - selectedStates contents:', JSON.stringify(this.selectedStates));
        console.log('availableStateOptions - filtered length:', filtered.length);
        return filtered;
    }

    handleLobAdd(event) {
        try {
            if (!event || !event.detail) {
                console.warn('handleLobAdd: Invalid event object');
                return;
            }
            
            const selectedValue = event.detail.value;
            console.log('handleLobAdd - selectedValue:', selectedValue);
            console.log('handleLobAdd - current selectedLobs length:', this.selectedLobs.length);
            console.log('handleLobAdd - current selectedLobs contents:', JSON.stringify(this.selectedLobs));
            
            if (selectedValue && !this.selectedLobs.includes(selectedValue)) {
                // Force reactivity by using a different approach
                const currentLobs = [...this.selectedLobs];
                currentLobs.push(selectedValue);
                this.selectedLobs = currentLobs;
                
                console.log('handleLobAdd - after update selectedLobs length:', this.selectedLobs.length);
                console.log('handleLobAdd - after update selectedLobs contents:', JSON.stringify(this.selectedLobs));
                
                // Update labels based on new selection
                this.updateLabels();
            }
            
            // Clear the combobox selection safely
            const lobSelector = this.template.querySelector('[name="lobSelector"]');
            if (lobSelector) {
                lobSelector.value = '';
            }
        } catch (error) {
            console.error('Error in handleLobAdd:', error);
        }
    }

    handleStateAdd(event) {
        try {
            if (!event || !event.detail) {
                console.warn('handleStateAdd: Invalid event object');
                return;
            }
            
            const selectedValue = event.detail.value;
            console.log('handleStateAdd - selectedValue:', selectedValue);
            console.log('handleStateAdd - current selectedStates length:', this.selectedStates.length);
            console.log('handleStateAdd - current selectedStates contents:', JSON.stringify(this.selectedStates));
            
            if (selectedValue && !this.selectedStates.includes(selectedValue)) {
                // Force reactivity by using a different approach
                const currentStates = [...this.selectedStates];
                currentStates.push(selectedValue);
                this.selectedStates = currentStates;
                
                console.log('handleStateAdd - after update selectedStates length:', this.selectedStates.length);
                console.log('handleStateAdd - after update selectedStates contents:', JSON.stringify(this.selectedStates));
                
                // Update labels based on new selection
                this.updateLabels();
            }
            
            // Clear the combobox selection safely
            const stateSelector = this.template.querySelector('[name="stateSelector"]');
            if (stateSelector) {
                stateSelector.value = '';
            }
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
        }
    }

    handleStateRemove(event) {
        // Get the state name from data-name attribute
        // Handle clicks on the icon vs the button
        let stateToRemove = event.target.dataset.name;
        if (!stateToRemove) {
            // If clicking on the icon, get the button's data-name
            const button = event.target.closest('button');
            stateToRemove = button?.dataset?.name;
        }
        
        if (stateToRemove) {
            this.selectedStates = this.selectedStates.filter(state => state !== stateToRemove);
            this.updateLabels();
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
        this.handleCancel();
    }

    handleCancel() {
        try {
            this.selectedLobs = [];
            this.selectedStates = [];
            this.username = '';
            this.password = '';
            this.subcode = '';
        } catch (error) {
            console.error('Error in handleCancel:', error);
        }
    }

    handleSave() {
        console.log('handleSave - selectedCarrier:', this.selectedCarrier);
        console.log('handleSave - agentId:', this.agentId);
        console.log('handleSave - selectedLobs:', this.selectedLobs);
        console.log('handleSave - selectedStates:', this.selectedStates);
        console.log('handleSave - username:', this.username);
        console.log('handleSave - password:', this.password);
        console.log('handleSave - subcode:', this.subcode);

        // Create the payload object matching RI_EnigmaCredentialPayload Apex class structure
        const payload = {
            // Required fields from the Apex class
            username: this.username || '',
            password: this.password || '',
            states: this.selectedStates || [],
            policyTypes: this.selectedLobs || [],
            subcode: this.subcode || '',
            recordIds: [], // Initialize as empty array as per Apex constructor
            agentId: this.agentId || '',
            carrierCode: this.selectedCarrier?.carrierCode || '',
            carrierName: this.selectedCarrier?.carrierName || ''
        };

        console.log('handleSave - payload:', payload);

        // Validate required fields
        if (!payload.username || !payload.password) {
            console.error('Username and password are required');
            return;
        }

        if (payload.states.length === 0 || payload.policyTypes.length === 0) {
            console.error('At least one state and one policy type must be selected');
            return;
        }

        if (!payload.carrierCode || !payload.agentId) {
            console.error('Carrier code and agent ID are required');
            return;
        }

        try {
            saveCredential(payload).then(() => { 
                this.dispatchEvent(new CustomEvent('loginsaved', { detail: true }));
                this.resetForm(); // Only reset after successful save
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
        if (this.selectedCarrier.carrierCode && this.selectedCarrier.carrierCode.trim() !== '') {
            console.log('updateLabels - Calling getLabels with carrierCode:', this.selectedCarrier.carrierCode);
            // Call getLabels with current carrier code and selected states/products
            getLabels({carrierCode: this.selectedCarrier.carrierCode}).then(result => {
                console.log('updateLabels - getLabels result:', result);
                if (result && result.length > 0) {
                    // Find the matching label configuration based on selected states and LOBs
                    const matchingLabel = this.findMatchingLabel(result);
                    if (matchingLabel) {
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
            console.warn('updateLabels - carrierCode is empty or null, skipping getLabels call');
        }
    }

    findMatchingLabel(labels) {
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
        
        // Return the first label if no specific match found
        return labels[0];
    }
}