import { LightningElement, api, track } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent } from 'lightning/flowSupport';
import searchAccounts from '@salesforce/apex/RI_AccountLookupController.searchAccounts';
import getRecentAccounts from '@salesforce/apex/RI_AccountLookupController.getRecentAccounts';
import getAccountById from '@salesforce/apex/RI_AccountLookupController.getAccountById';

const ARROW_UP = 'ArrowUp';
const ARROW_DOWN = 'ArrowDown';
const ENTER = 'Enter';
const ESCAPE = 'Escape';
const DEBOUNCE_DELAY = 300;
const MIN_SEARCH_LENGTH = 2;

export default class ri_accountLookupWithCreate extends LightningElement {
    // Flow input/output properties
    @api label = 'Select Account';
    @api placeholder = 'Search Accounts...';
    @api required = false;
    @api disabled = false;
    @api showSubtitle = false;
    @api subtitleField = 'BillingCity'; // Deprecated - now always shows Email and Phone

    // Flow output - selected record Id
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            this.loadAccountById(value);
        }
    }

    // Flow outputs for Create New functionality
    @api createNewClicked = false;
    @api accountName = '';
    @api firstName = '';
    @api lastName = '';
    @api searchText = '';

    // Internal state
    @track records = [];
    @track inputValue = '';
    @track selectedRecord = null;
    @track errorMessage = '';
    @track isSearching = false;
    @track isFocused = false;
    @track activeIndex = -1;
    @track createNewHasFocus = false;

    _recordId = '';
    _debounceTimer;
    _blurTimer;
    _hasSearched = false;
    _isSelecting = false; // Flag to prevent blur from closing dropdown during selection

    connectedCallback() {
        console.log('[AccountLookup] connectedCallback fired');
        // Reset UI state when component is connected (e.g., navigating back in flow)
        this.resetUIState();
        
        // Clear flow outputs immediately and dispatch to flow
        this.clearFlowOutputs();
        console.log('[AccountLookup] State reset and flow outputs cleared');
    }

    disconnectedCallback() {
        // Clean up any pending timers
        if (this._debounceTimer) {
            clearTimeout(this._debounceTimer);
        }
        if (this._blurTimer) {
            clearTimeout(this._blurTimer);
        }
    }

    /**
     * Resets internal UI state only - called when component is connected
     */
    resetUIState() {
        this.inputValue = '';
        this.selectedRecord = null;
        this.records = [];
        this.errorMessage = '';
        this.isSearching = false;
        this.isFocused = false;
        this.activeIndex = -1;
        this.createNewHasFocus = false;
        this._hasSearched = false;
        this._isSelecting = false;
        this._recordId = '';
    }

    /**
     * Clears flow output properties and dispatches events to update flow variables
     * This ensures previous values are cleared when navigating back
     */
    clearFlowOutputs() {
        // Reset local output properties
        this.createNewClicked = false;
        this.accountName = '';
        this.firstName = '';
        this.lastName = '';
        this.searchText = '';

        // Dispatch flow events synchronously to clear flow variables
        this.dispatchFlowEvent('recordId', '');
        this.dispatchFlowEvent('createNewClicked', false);
        this.dispatchFlowEvent('accountName', '');
        this.dispatchFlowEvent('firstName', '');
        this.dispatchFlowEvent('lastName', '');
        this.dispatchFlowEvent('searchText', '');
    }

    // Computed properties
    get showListbox() {
        return this.isFocused && !this.selectedRecord && (this.records.length > 0 || this.showCreateNew || this.isSearching);
    }

    get showClear() {
        return !this.disabled && (this.selectedRecord || this.inputValue.length > 0);
    }

    get showCreateNew() {
        // Always show "Create New" option when dropdown is open, user has typed something, and not currently searching
        return this.isFocused && !this.selectedRecord && !this.isSearching && this.inputValue.length >= MIN_SEARCH_LENGTH;
    }

    get createNewOptionClass() {
        const classes = [
            'slds-media',
            'slds-listbox__option',
            'slds-listbox__option_plain',
            'slds-media_small',
            'create-new-option'
        ];
        if (this.createNewHasFocus) {
            classes.push('slds-has-focus');
        }
        return classes.join(' ');
    }

    get isReadOnly() {
        return this.disabled || !!this.selectedRecord;
    }

    get containerClasses() {
        const classes = ['slds-combobox_container'];
        if (this.selectedRecord) {
            classes.push('slds-has-selection');
        }
        return classes.join(' ');
    }

    get inputClasses() {
        const classes = ['slds-input', 'slds-combobox__input'];
        if (this.selectedRecord) {
            classes.push('slds-combobox__input-value');
        }
        return classes.join(' ');
    }

    get comboboxClasses() {
        const classes = ['slds-combobox', 'slds-dropdown-trigger', 'slds-dropdown-trigger_click'];
        if (this.showListbox) {
            classes.push('slds-is-open');
        }
        if (this.errorMessage) {
            classes.push('slds-has-error');
        }
        return classes.join(' ');
    }

    get parsedDisplayName() {
        return this.toTitleCase(this.inputValue.trim());
    }

    get createNewKey() {
        return 'create-new';
    }

    get loadingKey() {
        return 'loading';
    }

    // Event handlers
    handleInput(event) {
        this.inputValue = event.target.value;
        this.errorMessage = '';
        this._hasSearched = false;

        if (this._debounceTimer) {
            clearTimeout(this._debounceTimer);
        }

        if (this.inputValue.length >= MIN_SEARCH_LENGTH) {
            this.isSearching = true;
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            this._debounceTimer = setTimeout(() => {
                this.performSearch();
            }, DEBOUNCE_DELAY);
        } else {
            this.records = [];
            this.isSearching = false;
            if (this.inputValue.length === 0) {
                this.loadRecentAccounts();
            }
        }
    }

    handleFocus() {
        this.isFocused = true;
        if (!this.selectedRecord && this.inputValue.length === 0) {
            this.loadRecentAccounts();
        }
    }

    handleBlur() {
        // Only close dropdown if not in the middle of a selection
        if (this._isSelecting) {
            return;
        }
        // Clear any existing blur timer
        if (this._blurTimer) {
            clearTimeout(this._blurTimer);
        }
        // Delay to allow click events on dropdown items
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._blurTimer = setTimeout(() => {
            if (!this._isSelecting) {
                this.isFocused = false;
                this.activeIndex = -1;
                this.createNewHasFocus = false;
            }
        }, 250);
    }

    handleKeyDown(event) {
        if (!this.showListbox) return;

        const totalItems = this.records.length + (this.showCreateNew ? 1 : 0);

        switch (event.key) {
            case ARROW_DOWN:
                event.preventDefault();
                this.activeIndex = (this.activeIndex + 1) % totalItems;
                this.updateActiveClasses();
                this.scrollActiveItemIntoView();
                break;
            case ARROW_UP:
                event.preventDefault();
                this.activeIndex = this.activeIndex <= 0 ? totalItems - 1 : this.activeIndex - 1;
                this.updateActiveClasses();
                this.scrollActiveItemIntoView();
                break;
            case ENTER:
                event.preventDefault();
                if (this.activeIndex >= 0 && this.activeIndex < this.records.length) {
                    this.selectRecord(this.records[this.activeIndex]);
                } else if (this.activeIndex === this.records.length && this.showCreateNew) {
                    this.handleCreateNew();
                }
                break;
            case ESCAPE:
                event.preventDefault();
                this.isFocused = false;
                this.activeIndex = -1;
                this.createNewHasFocus = false;
                break;
            default:
                break;
        }
    }

    handleMouseEnter(event) {
        const recordId = event.currentTarget.dataset.id;
        const index = this.records.findIndex(r => r.Id === recordId);
        if (index !== -1) {
            this.activeIndex = index;
            this.createNewHasFocus = false;
            this.updateActiveClasses();
        }
    }

    handleCreateNewMouseEnter() {
        // Set focus on Create New option when hovered
        this.activeIndex = this.records.length;
        this.createNewHasFocus = true;
        this.updateActiveClasses();
    }

    /**
     * Handle mousedown on list items - use mousedown instead of click
     * to prevent blur from firing before the selection is made.
     * This fixes the Windows touchpad single-tap issue.
     */
    handleSelectMouseDown(event) {
        event.preventDefault(); // Prevent blur
        this._isSelecting = true;
        
        const recordId = event.currentTarget.dataset.id;
        const record = this.records.find(r => r.Id === recordId);
        if (record) {
            this.selectRecord(record);
        }
        
        this._isSelecting = false;
    }

    /**
     * Handle mousedown on Create New option
     */
    handleCreateNewMouseDown(event) {
        event.preventDefault(); // Prevent blur
        this._isSelecting = true;
        this.handleCreateNew();
        this._isSelecting = false;
    }

    // Keep handleSelect for backwards compatibility but use mousedown primarily
    handleSelect(event) {
        const recordId = event.currentTarget.dataset.id;
        const record = this.records.find(r => r.Id === recordId);
        if (record) {
            this.selectRecord(record);
        }
    }

    /**
     * Scrolls the active item into view within the dropdown
     */
    scrollActiveItemIntoView() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        requestAnimationFrame(() => {
            const listbox = this.template.querySelector('.slds-listbox');
            if (!listbox) return;

            const items = listbox.querySelectorAll('.slds-listbox__item');
            if (this.activeIndex >= 0 && this.activeIndex < items.length) {
                const activeItem = items[this.activeIndex];
                if (activeItem) {
                    activeItem.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
                }
            }
        });
    }

    handleCreateNew() {
        const parsed = this.parseSearchText(this.inputValue.trim());
        
        console.log('[AccountLookup] handleCreateNew called');
        console.log('[AccountLookup] Input value:', this.inputValue);
        console.log('[AccountLookup] Parsed values:', parsed);
        
        // Set local properties first
        this.createNewClicked = true;
        this.accountName = parsed.accountName;
        this.firstName = parsed.firstName;
        this.lastName = parsed.lastName;
        this.searchText = this.inputValue.trim();
        this.isFocused = false;

        // Dispatch flow attribute change events to update flow variables
        console.log('[AccountLookup] Dispatching flow events...');
        this.dispatchFlowEvent('createNewClicked', true);
        this.dispatchFlowEvent('accountName', parsed.accountName);
        this.dispatchFlowEvent('firstName', parsed.firstName);
        this.dispatchFlowEvent('lastName', parsed.lastName);
        this.dispatchFlowEvent('searchText', this.inputValue.trim());
        console.log('[AccountLookup] Flow events dispatched');

        // Dispatch custom event for parent components
        this.dispatchEvent(new CustomEvent('createnew', {
            detail: {
                accountName: parsed.accountName,
                firstName: parsed.firstName,
                lastName: parsed.lastName,
                searchText: this.inputValue.trim()
            }
        }));

        // Navigate to the next screen in the flow after a micro-delay to ensure attributes are committed
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        Promise.resolve().then(() => {
            const navigateNextEvent = new FlowNavigationNextEvent();
            this.dispatchEvent(navigateNextEvent);
        });
    }

    /**
     * Handle mousedown on clear button - use mousedown instead of click
     * to prevent the input from losing focus when clearing.
     */
    handleClearMouseDown(event) {
        event.preventDefault(); // Prevent input from losing focus
        this.clearSelection();
    }

    clearSelection() {
        // Cancel any pending blur timeout to prevent it from closing the dropdown
        if (this._blurTimer) {
            clearTimeout(this._blurTimer);
            this._blurTimer = null;
        }

        this.selectedRecord = null;
        this.inputValue = '';
        this._recordId = '';
        this.records = [];
        this.errorMessage = '';
        this._hasSearched = false;
        this.activeIndex = -1;
        this.createNewHasFocus = false;
        this.isFocused = true; // Keep dropdown open after clearing

        // Reset outputs
        this.createNewClicked = false;
        this.accountName = '';
        this.firstName = '';
        this.lastName = '';
        this.searchText = '';

        this.dispatchFlowEvent('recordId', '');
        this.dispatchFlowEvent('createNewClicked', false);
        this.dispatchFlowEvent('accountName', '');
        this.dispatchFlowEvent('firstName', '');
        this.dispatchFlowEvent('lastName', '');
        this.dispatchFlowEvent('searchText', '');

        this.loadRecentAccounts();

        // Focus the input and clear its DOM value directly
        // Using setTimeout to ensure LWC has re-rendered (removing readonly attribute)
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const input = this.template.querySelector('input');
            if (input) {
                input.value = '';
                input.focus();
            }
        }, 0);
    }

    // Helper methods
    selectRecord(record) {
        this.selectedRecord = record;
        this.inputValue = record.Name;
        this._recordId = record.Id;
        this.isFocused = false;
        this.createNewClicked = false;
        this.activeIndex = -1;
        this.createNewHasFocus = false;

        this.dispatchFlowEvent('recordId', record.Id);
        this.dispatchFlowEvent('createNewClicked', false);

        this.dispatchEvent(new CustomEvent('select', {
            detail: {
                recordId: record.Id,
                record: record
            }
        }));
    }

    updateActiveClasses() {
        // Update record item classes
        this.records = this.records.map((record, index) => ({
            ...record,
            itemClass: this.getItemClass(index === this.activeIndex)
        }));
        
        // Update Create New focus state
        this.createNewHasFocus = this.showCreateNew && this.activeIndex === this.records.length;
    }

    getItemClass(isActive) {
        const classes = [
            'slds-media',
            'slds-listbox__option',
            'slds-listbox__option_entity',
            'slds-media_center'
        ];
        if (isActive) {
            classes.push('slds-has-focus');
        }
        return classes.join(' ');
    }

    parseSearchText(text) {
        const trimmedText = text.trim();
        const titleCaseText = this.toTitleCase(trimmedText);
        
        // Check if text contains a space
        const spaceIndex = trimmedText.indexOf(' ');
        
        if (spaceIndex > 0) {
            // Split at first space for first name and last name
            const firstName = this.toTitleCase(trimmedText.substring(0, spaceIndex));
            const lastName = this.toTitleCase(trimmedText.substring(spaceIndex + 1));
            
            return {
                accountName: titleCaseText,
                firstName: firstName,
                lastName: lastName
            };
        }
        
        // No space - use text as account name and first name
        return {
            accountName: titleCaseText,
            firstName: titleCaseText,
            lastName: ''
        };
    }

    toTitleCase(str) {
        if (!str) return '';
        return str
            .toLowerCase()
            .split(' ')
            .map(word => word.charAt(0).toUpperCase() + word.slice(1))
            .join(' ');
    }

    getRecordTypeLabel(record) {
        // Handle both flattened and nested RecordType.Name
        const recordTypeName = record.RecordType?.Name || record['RecordType.Name'] || '';
        
        if (!recordTypeName) {
            return '';
        }
        
        // Map record type to Personal or Commercial
        const recordTypeLower = recordTypeName.toLowerCase();
        if (recordTypeLower.includes('individual') || recordTypeLower.includes('personal')) {
            return 'Personal';
        } else if (recordTypeLower.includes('business') || recordTypeLower.includes('commercial')) {
            return 'Commercial';
        }
        
        return '';
    }

    isCommercialRecordType(record) {
        const recordTypeLabel = this.getRecordTypeLabel(record);
        return recordTypeLabel === 'Commercial';
    }

    formatSubtitle(record) {
        if (!this.showSubtitle) {
            return '';
        }
        
        const parts = [];
        const recordTypeLabel = this.getRecordTypeLabel(record);
        const city = record.BillingCity;
        const state = record.BillingStateCode;
        const phone = record.Phone;
        
        // Format: "Personal/Commercial | BillingCity, StateCode | phone number"
        if (recordTypeLabel) {
            parts.push(recordTypeLabel);
        }
        
        if (city || state) {
            const location = [city, state].filter(Boolean).join(', ');
            parts.push(location);
        }
        
        if (phone) {
            parts.push(phone);
        }
        
        return parts.length > 0 ? parts.join(' | ') : '';
    }

    getSubtitleFields(record) {
        // Return individual field values for display with icons
        const recordTypeLabel = this.getRecordTypeLabel(record);
        const city = record.BillingCity;
        const state = record.BillingStateCode;
        const phone = record.Phone;
        const email = record.VRNA__Email__c;
        
        return {
            recordType: recordTypeLabel,
            location: (city || state) ? [city, state].filter(Boolean).join(', ') : null,
            phone: phone,
            email: email
        };
    }

    dispatchFlowEvent(attributeName, value) {
        const attributeChangeEvent = new FlowAttributeChangeEvent(attributeName, value);
        this.dispatchEvent(attributeChangeEvent);
    }

    // Apex calls
    async performSearch() {
        console.log('[AccountLookup] performSearch called with:', this.inputValue);
        try {
            const results = await searchAccounts({ 
                searchTerm: this.inputValue,
                subtitleField: null // Always fetch Phone and Email, subtitleField is deprecated
            });
            
            console.log('[AccountLookup] Search results:', results);
            
            this.records = results.map((record) => {
                const subtitleFields = this.getSubtitleFields(record);
                return {
                    ...record,
                    recordTypeLabel: this.getRecordTypeLabel(record),
                    subtitle: this.formatSubtitle(record),
                    subtitleFields: subtitleFields,
                    // Flatten for template access
                    recordType: subtitleFields.recordType,
                    location: subtitleFields.location,
                    phone: subtitleFields.phone,
                    email: subtitleFields.email,
                    // Helper properties for separators
                    showSeparatorAfterRecordType: !!(subtitleFields.location || subtitleFields.phone),
                    showSeparatorAfterLocation: !!subtitleFields.phone,
                    // Icon helper
                    isCommercial: this.isCommercialRecordType(record),
                    isPersonal: !this.isCommercialRecordType(record),
                    itemClass: this.getItemClass(false)
                };
            });
            
            this.activeIndex = -1;
            this.createNewHasFocus = false;
            this._hasSearched = true;
        } catch (error) {
            console.error('[AccountLookup] Error searching accounts:', error);
            console.error('[AccountLookup] Error details:', JSON.stringify(error));
            this.errorMessage = 'Error searching accounts. Please try again.';
            this.records = [];
        } finally {
            this.isSearching = false;
        }
    }

    async loadRecentAccounts() {
        console.log('[AccountLookup] loadRecentAccounts called');
        try {
            const results = await getRecentAccounts({
                subtitleField: null // Always fetch Phone and Email, subtitleField is deprecated
            });
            
            console.log('[AccountLookup] Recent accounts results:', results);
            
            this.records = results.map((record) => {
                const subtitleFields = this.getSubtitleFields(record);
                return {
                    ...record,
                    recordTypeLabel: this.getRecordTypeLabel(record),
                    subtitle: this.formatSubtitle(record),
                    subtitleFields: subtitleFields,
                    // Flatten for template access
                    recordType: subtitleFields.recordType,
                    location: subtitleFields.location,
                    phone: subtitleFields.phone,
                    email: subtitleFields.email,
                    // Helper properties for separators
                    showSeparatorAfterRecordType: !!(subtitleFields.location || subtitleFields.phone),
                    showSeparatorAfterLocation: !!subtitleFields.phone,
                    // Icon helper
                    isCommercial: this.isCommercialRecordType(record),
                    isPersonal: !this.isCommercialRecordType(record),
                    itemClass: this.getItemClass(false)
                };
            });
        } catch (error) {
            console.error('Error loading recent accounts:', error);
            this.records = [];
        }
    }

    async loadAccountById(accountId) {
        try {
            const record = await getAccountById({ accountId });
            if (record) {
                this.selectedRecord = record;
                this.inputValue = record.Name;
            }
        } catch (error) {
            console.error('Error loading account by Id:', error);
        }
    }

    // Validation for Flow
    @api
    validate() {
        if (this.required && !this._recordId && !this.createNewClicked) {
            return {
                isValid: false,
                errorMessage: 'Please select an account or create a new one.'
            };
        }
        return { isValid: true };
    }
}

