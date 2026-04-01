/**
 * Account Lookup with Create Component
 * 
 * Provides a searchable account lookup component with the ability to create new accounts.
 * Supports keyboard navigation, debounced search, and integration with Salesforce Flows.
 * 
 * @module ri_accountLookupWithCreate
 */

import { LightningElement, api, track } from 'lwc';
import { FlowAttributeChangeEvent, FlowNavigationNextEvent } from 'lightning/flowSupport';
import searchAccounts from '@salesforce/apex/RI_AccountLookupController.searchAccounts';
import getRecentAccounts from '@salesforce/apex/RI_AccountLookupController.getRecentAccounts';
import getAccountById from '@salesforce/apex/RI_AccountLookupController.getAccountById';

// Keyboard key constants
const ARROW_UP = 'ArrowUp';
const ARROW_DOWN = 'ArrowDown';
const ENTER = 'Enter';
const ESCAPE = 'Escape';

// Configuration constants
const DEBOUNCE_DELAY = 300;
const MIN_SEARCH_LENGTH = 2;
const BLUR_DELAY = 250;
const PAGE_SIZE = 10;
const SCROLL_THRESHOLD = 50; // Load more when within 50px of bottom

export default class ri_accountLookupWithCreate extends LightningElement {
    // ============================================================================
    // Public API Properties (Flow Inputs)
    // ============================================================================
    
    @api label = 'Select Account';
    @api placeholder = 'Search Accounts...';
    @api required = false;
    @api disabled = false;

    // ============================================================================
    // Public API Properties (Flow Outputs)
    // ============================================================================
    
    /**
     * Gets or sets the selected account record ID.
     * When set, automatically loads the account details.
     * @type {string}
     */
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

    @api createNewClicked = false;
    @api accountName = '';
    @api firstName = '';
    @api lastName = '';
    @api searchText = '';

    // ============================================================================
    // Internal State Properties
    // ============================================================================
    
    @track records = [];
    @track inputValue = '';
    @track selectedRecord = null;
    @track errorMessage = '';
    @track isSearching = false;
    @track isFocused = false;
    @track activeIndex = -1;
    @track createNewHasFocus = false;
    @track isLoadingMore = false;

    _recordId = '';
    _debounceTimer;
    _blurTimer;
    _hasSearched = false;
    _isSelecting = false; // Prevents blur from closing dropdown during selection
    _currentOffset = 0;
    _hasMoreData = false;
    _currentSearchTerm = '';

    // ============================================================================
    // Lifecycle Hooks
    // ============================================================================
    
    /**
     * Initializes component state when connected to the DOM.
     * Resets UI state and clears flow outputs to handle navigation scenarios.
     */
    connectedCallback() {
        this.resetUIState();
        this.clearFlowOutputs();
    }

    /**
     * Cleans up timers when component is disconnected from the DOM.
     */
    disconnectedCallback() {
        this.clearTimers();
    }

    // ============================================================================
    // State Management Methods
    // ============================================================================
    
    /**
     * Resets all internal UI state to initial values.
     * Called when component is connected or needs to be reset.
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
        this.isLoadingMore = false;
        this._hasSearched = false;
        this._isSelecting = false;
        this._recordId = '';
        this._currentOffset = 0;
        this._hasMoreData = false;
        this._currentSearchTerm = '';
    }

    /**
     * Clears all flow output properties and dispatches events to update flow variables.
     * Ensures previous values are cleared when navigating back in a flow.
     */
    clearFlowOutputs() {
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
    }

    /**
     * Clears all pending timers to prevent memory leaks.
     */
    clearTimers() {
        if (this._debounceTimer) {
            clearTimeout(this._debounceTimer);
            this._debounceTimer = null;
        }
        if (this._blurTimer) {
            clearTimeout(this._blurTimer);
            this._blurTimer = null;
        }
    }

    // ============================================================================
    // Computed Properties (Getters)
    // ============================================================================
    
    /**
     * Determines if the dropdown listbox should be displayed.
     * @returns {boolean} True if dropdown should be visible
     */
    get showListbox() {
        return this.isFocused && 
               !this.selectedRecord && 
               (this.records.length > 0 || this.showCreateNew || this.isSearching);
    }

    /**
     * Determines if the clear button should be displayed.
     * @returns {boolean} True if clear button should be visible
     */
    get showClear() {
        return !this.disabled && (this.selectedRecord || this.inputValue.length > 0);
    }

    /**
     * Determines if the "Create New" option should be displayed.
     * @returns {boolean} True if Create New option should be visible
     */
    get showCreateNew() {
        return this.isFocused && 
               !this.selectedRecord && 
               !this.isSearching && 
               this.inputValue.length >= MIN_SEARCH_LENGTH;
    }

    /**
     * Generates CSS classes for the Create New option based on focus state.
     * @returns {string} Space-separated CSS class names
     */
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

    /**
     * Determines if the input field should be read-only.
     * @returns {boolean} True if input should be read-only
     */
    get isReadOnly() {
        return this.disabled || !!this.selectedRecord;
    }

    /**
     * Generates CSS classes for the container element.
     * @returns {string} Space-separated CSS class names
     */
    get containerClasses() {
        const classes = ['slds-combobox_container'];
        if (this.selectedRecord) {
            classes.push('slds-has-selection');
        }
        return classes.join(' ');
    }

    /**
     * Generates CSS classes for the input element.
     * @returns {string} Space-separated CSS class names
     */
    get inputClasses() {
        const classes = ['slds-input', 'slds-combobox__input'];
        if (this.selectedRecord) {
            classes.push('slds-combobox__input-value');
        }
        return classes.join(' ');
    }

    /**
     * Generates CSS classes for the combobox element.
     * @returns {string} Space-separated CSS class names
     */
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

    /**
     * Converts input value to title case for display in Create New option.
     * @returns {string} Title-cased input value
     */
    get parsedDisplayName() {
        return this.toTitleCase(this.inputValue.trim());
    }

    // ============================================================================
    // Event Handlers
    // ============================================================================
    
    /**
     * Handles input changes in the search field.
     * Implements debounced search and manages search state.
     * @param {Event} event - Input event
     */
    handleInput(event) {
        this.inputValue = event.target.value;
        this.errorMessage = '';
        this._hasSearched = false;
        this._currentOffset = 0;
        this._hasMoreData = false;
        this._currentSearchTerm = '';

        this.clearDebounceTimer();

        if (this.inputValue.length >= MIN_SEARCH_LENGTH) {
            this.isSearching = true;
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

    /**
     * Handles focus events on the input field.
     * Loads recent accounts if input is empty.
     */
    handleFocus() {
        this.isFocused = true;
        if (!this.selectedRecord && this.inputValue.length === 0) {
            this.loadRecentAccounts();
        }
    }

    /**
     * Handles blur events on the input field.
     * Delays closing the dropdown to allow click events on dropdown items.
     * This prevents the dropdown from closing before selection is made.
     */
    handleBlur() {
        if (this._isSelecting) {
            return;
        }

        this.clearBlurTimer();
        this._blurTimer = setTimeout(() => {
            if (!this._isSelecting) {
                this.isFocused = false;
                this.activeIndex = -1;
                this.createNewHasFocus = false;
            }
        }, BLUR_DELAY);
    }

    /**
     * Handles keyboard navigation within the dropdown.
     * Supports arrow keys, Enter, and Escape.
     * @param {KeyboardEvent} event - Keyboard event
     */
    handleKeyDown(event) {
        if (!this.showListbox) {
            return;
        }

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

    /**
     * Handles mouse enter events on record items.
     * Updates active index and focus state.
     * @param {Event} event - Mouse enter event
     */
    handleMouseEnter(event) {
        const recordId = event.currentTarget.dataset.id;
        const index = this.records.findIndex(r => r.Id === recordId);
        if (index !== -1) {
            this.activeIndex = index;
            this.createNewHasFocus = false;
            this.updateActiveClasses();
        }
    }

    /**
     * Handles mouse enter events on the Create New option.
     * Sets focus state for the Create New option.
     */
    handleCreateNewMouseEnter() {
        this.activeIndex = this.records.length;
        this.createNewHasFocus = true;
        this.updateActiveClasses();
    }

    /**
     * Handles mousedown events on record items.
     * Uses mousedown instead of click to prevent blur from firing before selection.
     * This fixes issues with Windows touchpad single-tap interactions.
     * @param {Event} event - Mouse down event
     */
    handleSelectMouseDown(event) {
        event.preventDefault();
        this._isSelecting = true;
        
        const recordId = event.currentTarget.dataset.id;
        const record = this.records.find(r => r.Id === recordId);
        if (record) {
            this.selectRecord(record);
        }
        
        this._isSelecting = false;
    }

    /**
     * Handles mousedown events on the Create New option.
     * @param {Event} event - Mouse down event
     */
    handleCreateNewMouseDown(event) {
        event.preventDefault();
        this._isSelecting = true;
        this.handleCreateNew();
        this._isSelecting = false;
    }


    /**
     * Handles mousedown events on the clear button.
     * Prevents input from losing focus when clearing.
     * @param {Event} event - Mouse down event
     */
    handleClearMouseDown(event) {
        event.preventDefault();
        this.clearSelection();
    }

    // ============================================================================
    // Selection and Navigation Methods
    // ============================================================================
    
    /**
     * Selects a record and updates component state.
     * Dispatches flow events and custom events for parent components.
     * @param {Object} record - Account record to select
     */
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

    /**
     * Handles the Create New account action.
     * Parses search text, sets flow outputs, and navigates to next flow screen.
     */
    handleCreateNew() {
        const parsed = this.parseSearchText(this.inputValue.trim());
        
        this.createNewClicked = true;
        this.accountName = parsed.accountName;
        this.firstName = parsed.firstName;
        this.lastName = parsed.lastName;
        this.searchText = this.inputValue.trim();
        this.isFocused = false;

        this.dispatchFlowEvent('createNewClicked', true);
        this.dispatchFlowEvent('accountName', parsed.accountName);
        this.dispatchFlowEvent('firstName', parsed.firstName);
        this.dispatchFlowEvent('lastName', parsed.lastName);
        this.dispatchFlowEvent('searchText', this.inputValue.trim());

        this.dispatchEvent(new CustomEvent('createnew', {
            detail: {
                accountName: parsed.accountName,
                firstName: parsed.firstName,
                lastName: parsed.lastName,
                searchText: this.inputValue.trim()
            }
        }));

        Promise.resolve().then(() => {
            const navigateNextEvent = new FlowNavigationNextEvent();
            this.dispatchEvent(navigateNextEvent);
        });
    }

    /**
     * Clears the current selection and resets component state.
     * Keeps dropdown open and loads recent accounts.
     */
    clearSelection() {
        this.clearBlurTimer();

        this.selectedRecord = null;
        this.inputValue = '';
        this._recordId = '';
        this.records = [];
        this.errorMessage = '';
        this._hasSearched = false;
        this.activeIndex = -1;
        this.createNewHasFocus = false;
        this.isFocused = true;
        this._currentOffset = 0;
        this._hasMoreData = false;
        this._currentSearchTerm = '';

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

        setTimeout(() => {
            const input = this.template.querySelector('input');
            if (input) {
                input.value = '';
                input.focus();
            }
        }, 0);
    }

    /**
     * Updates active classes for record items based on current focus state.
     */
    updateActiveClasses() {
        this.records = this.records.map((record, index) => ({
            ...record,
            itemClass: this.getItemClass(index === this.activeIndex)
        }));
        
        this.createNewHasFocus = this.showCreateNew && this.activeIndex === this.records.length;
    }

    /**
     * Scrolls the currently active item into view within the dropdown.
     */
    scrollActiveItemIntoView() {
        requestAnimationFrame(() => {
            const listbox = this.template.querySelector('.slds-listbox');
            if (!listbox) {
                return;
            }

            const items = listbox.querySelectorAll('.slds-listbox__item');
            if (this.activeIndex >= 0 && this.activeIndex < items.length) {
                const activeItem = items[this.activeIndex];
                if (activeItem) {
                    activeItem.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
                }
            }
        });
    }

    // ============================================================================
    // Utility Methods
    // ============================================================================
    
    /**
     * Generates CSS classes for a list item based on active state.
     * @param {boolean} isActive - Whether the item is currently active/focused
     * @returns {string} Space-separated CSS class names
     */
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

    /**
     * Parses search text into account name, first name, and last name.
     * If text contains a space, splits at first space. Otherwise uses text as both.
     * @param {string} text - Search text to parse
     * @returns {Object} Object with accountName, firstName, and lastName properties
     */
    parseSearchText(text) {
        const trimmedText = text.trim();
        const titleCaseText = this.toTitleCase(trimmedText);
        const spaceIndex = trimmedText.indexOf(' ');
        
        if (spaceIndex > 0) {
            return {
                accountName: titleCaseText,
                firstName: this.toTitleCase(trimmedText.substring(0, spaceIndex)),
                lastName: this.toTitleCase(trimmedText.substring(spaceIndex + 1))
            };
        }
        
        return {
            accountName: titleCaseText,
            firstName: titleCaseText,
            lastName: ''
        };
    }

    /**
     * Converts a string to title case (first letter of each word capitalized).
     * @param {string} str - String to convert
     * @returns {string} Title-cased string
     */
    toTitleCase(str) {
        if (!str) {
            return '';
        }
        return str
            .toLowerCase()
            .split(' ')
            .map(word => word.charAt(0).toUpperCase() + word.slice(1))
            .join(' ');
    }

    /**
     * Extracts and formats record type label from account record.
     * Maps record types to "Personal" or "Commercial".
     * @param {Object} record - Account record
     * @returns {string} Record type label or empty string
     */
    getRecordTypeLabel(record) {
        const recordTypeName = record.RecordType?.DeveloperName || record['RecordType.DeveloperName'] || '';
        
        if (!recordTypeName) {
            return '';
        }
        
        const recordTypeLower = recordTypeName.toLowerCase();
        if (recordTypeLower.includes('individual') || recordTypeLower.includes('personal')) {
            return 'Personal';
        }
        if (recordTypeLower.includes('business') || recordTypeLower.includes('commercial')) {
            return 'Commercial';
        }
        
        return '';
    }

    /**
     * Checks if a record is a Commercial account type.
     * @param {Object} record - Account record
     * @returns {boolean} True if record is Commercial type
     */
    isCommercialRecordType(record) {
        return this.getRecordTypeLabel(record) === 'Commercial';
    }

    /**
     * Extracts subtitle field values from account record.
     * Returns structured data for template rendering with icons.
     * @param {Object} record - Account record
     * @returns {Object} Object with recordType, location, phone, and email properties
     */
    getSubtitleFields(record) {
        const recordTypeLabel = this.getRecordTypeLabel(record);
        const city = record.BillingCity;
        const state = record.BillingStateCode;
        
        return {
            recordType: recordTypeLabel,
            location: (city || state) ? [city, state].filter(Boolean).join(', ') : null,
            phone: record.Phone,
            email: record.VRNA__Email__c
        };
    }

    /**
     * Transforms a raw account record into a formatted record for template rendering.
     * Adds computed properties for display, icons, and separators.
     * @param {Object} record - Raw account record from Apex
     * @returns {Object} Formatted record with additional display properties
     */
    transformRecord(record) {
        const subtitleFields = this.getSubtitleFields(record);
        
        // Determine if subtitle section should be shown (if any subtitle field has a value)
        const hasSubtitle = !!(subtitleFields.recordType || subtitleFields.location || subtitleFields.phone);
        
        return {
            ...record,
            subtitle: hasSubtitle, // Used as boolean to show/hide subtitle section in template
            subtitleFields,
            recordType: subtitleFields.recordType,
            location: subtitleFields.location,
            phone: subtitleFields.phone,
            email: subtitleFields.email,
            showSeparatorAfterRecordType: !!(subtitleFields.location || subtitleFields.phone),
            showSeparatorAfterLocation: !!subtitleFields.phone,
            isCommercial: this.isCommercialRecordType(record),
            isPersonal: !this.isCommercialRecordType(record),
            itemClass: this.getItemClass(false)
        };
    }

    /**
     * Dispatches a Flow attribute change event.
     * @param {string} attributeName - Name of the flow attribute
     * @param {*} value - Value to set
     */
    dispatchFlowEvent(attributeName, value) {
        const attributeChangeEvent = new FlowAttributeChangeEvent(attributeName, value);
        this.dispatchEvent(attributeChangeEvent);
    }

    /**
     * Clears the debounce timer if it exists.
     */
    clearDebounceTimer() {
        if (this._debounceTimer) {
            clearTimeout(this._debounceTimer);
            this._debounceTimer = null;
        }
    }

    /**
     * Clears the blur timer if it exists.
     */
    clearBlurTimer() {
        if (this._blurTimer) {
            clearTimeout(this._blurTimer);
            this._blurTimer = null;
        }
    }

    /**
     * Handles scroll events on the dropdown to trigger loading more results.
     * @param {Event} event - Scroll event
     */
    handleScroll(event) {
        if (!this.showListbox || this.isLoadingMore || !this._hasMoreData || this.isSearching) {
            return;
        }

        const dropdown = event.target || event.currentTarget;
        if (!dropdown) {
            return;
        }

        const scrollTop = dropdown.scrollTop;
        const scrollHeight = dropdown.scrollHeight;
        const clientHeight = dropdown.clientHeight;
        const distanceFromBottom = scrollHeight - (scrollTop + clientHeight);

        // Load more when user scrolls within threshold of bottom
        if (distanceFromBottom <= SCROLL_THRESHOLD) {
            this.loadMoreResults();
        }
    }

    /**
     * Loads more search results by appending to existing records.
     */
    async loadMoreResults() {
        if (this.isLoadingMore || !this._hasMoreData || !this._currentSearchTerm) {
            return;
        }

        // Ensure we're searching with the same term
        if (this.inputValue !== this._currentSearchTerm) {
            return;
        }

        this.isLoadingMore = true;
        await this.performSearch(true);
    }

    // ============================================================================
    // Apex Method Calls
    // ============================================================================
    
    /**
     * Performs a search for accounts matching the current input value.
     * Transforms results for template rendering and handles errors.
     * @param {boolean} appendResults - If true, appends results to existing records. If false, replaces them.
     */
    async performSearch(appendResults = false) {
        try {
            const searchTerm = this.inputValue;
            const offset = appendResults ? this._currentOffset : 0;
            
            const results = await searchAccounts({ 
                searchTerm: searchTerm,
                offset: offset
            });
            
            const transformedResults = results.map(record => this.transformRecord(record));
            
            if (appendResults) {
                this.records = [...this.records, ...transformedResults];
                // Update offset for next load
                this._currentOffset += results.length;
            } else {
                this.records = transformedResults;
                this._currentSearchTerm = searchTerm;
                // Set offset to number of results for next load
                this._currentOffset = results.length;
            }
            
            // Check if there are more results available
            this._hasMoreData = results.length === PAGE_SIZE;
            
            this.activeIndex = -1;
            this.createNewHasFocus = false;
            this._hasSearched = true;
        } catch (error) {
            // Log error details for debugging
            const errorMessage = error?.body?.message || error?.message || 'Unknown error';
            const errorType = error?.body?.errorCode || error?.name || 'Unknown';
            
            // Show user-friendly error message
            this.errorMessage = `Error searching accounts: ${errorMessage}`;
            if (!appendResults) {
                this.records = [];
            }
            
            // Log to console for debugging (remove in production if needed)
            console.error('Account search error:', {
                type: errorType,
                message: errorMessage,
                body: error?.body,
                stack: error?.stack
            });
        } finally {
            this.isSearching = false;
            this.isLoadingMore = false;
        }
    }

    /**
     * Loads recently viewed accounts for the current user.
     * Transforms results for template rendering.
     */
    async loadRecentAccounts() {
        try {
            const results = await getRecentAccounts();
            this.records = results.map(record => this.transformRecord(record));
        } catch (error) {
            this.records = [];
        }
    }

    /**
     * Loads an account by ID and sets it as the selected record.
     * @param {string} accountId - Account ID to load
     */
    async loadAccountById(accountId) {
        try {
            const record = await getAccountById({ accountId });
            if (record) {
                this.selectedRecord = record;
                this.inputValue = record.Name;
            }
        } catch (error) {
            // Silently handle error - account may not exist or user may not have access
        }
    }

    // ============================================================================
    // Flow Validation
    // ============================================================================
    
    /**
     * Validates component state for Flow requirements.
     * @returns {Object} Validation result with isValid and optional errorMessage
     */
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
