import { LightningElement, track, api } from 'lwc';
//import hasGeneratedConditionAccess from "@salesforce/customPermission/Bypass_Object_Validation_Rules";

export default class RI_ConditionBuilderSection extends LightningElement {
    @api targetObject = 'VRNA__Policy__c';
    @api targetObjectOptions = [];
    @api whereClause = '';
    @api conditionValidationMessage = '';
    @api conditionValidationVariant = '';
    @api isValidatingCondition = false;
    @api policyFieldOptions = [];
    @api conditionRows = [
        { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, operatorOptions: [
            { label: '=', value: '=' },
            { label: '!=', value: '!=' },
            { label: 'LIKE', value: 'LIKE' },
            { label: 'NOT LIKE', value: 'NOT LIKE' }
        ], logicalOperator: 'AND' }
    ];
    
    @api dateLiteralOptions = [];
    @api logicalOperatorOptions = [];
    @api userFilters = [];
    
    @track isExpanded = false;
    @api isEditing = false; // Track if we're in edit/clone mode
    @api isViewMode = false;
    
    connectedCallback() {
        // Expand section if in edit/clone mode
        if (this.isEditing) {
            this.isExpanded = true;
        }
    }
    
    get accordionIcon() {
        return this.isExpanded ? 'utility:collapse_all' : 'utility:expand_all';
    }
    
    get contentClass() {
        return this.isExpanded ? 'section-content expanded' : 'section-content collapsed';
    }
    
    get conditionValidationClass() {
        return this.conditionValidationVariant === 'error' ? 'slds-text-color_error' : 'slds-text-color_success';
    }
    
    // Computed property to show/hide the Generated Condition section based on custom permission
    get showGeneratedCondition() {
        return true; //hasGeneratedConditionAccess;
    }

    // Computed property to check if validation was successful
    get isValidationSuccess() {
        return this.conditionValidationVariant === 'success';
    }
    
    handleToggle() {
        this.isExpanded = !this.isExpanded;
        
        // Scroll into view when expanding
        if (this.isExpanded) {
            this.scrollToSection();
        }
    }

    // Public method to expand and scroll to this section
    @api
    expandAndScroll() {
        this.isExpanded = true;
        this.scrollToSection();
    }

    scrollToSection() {
        setTimeout(() => {
            const section = this.template.querySelector('.modal-section-box');
            if (section) {
                section.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }, 150);
    }
    
    handleTargetObjectChange(event) {
        this.dispatchEvent(new CustomEvent('targetobjectchange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleConditionFieldChange(event) {
        this.dispatchEvent(new CustomEvent('conditionfieldchange', {
            detail: { 
                id: event.target.dataset.id,
                value: event.detail.value 
            }
        }));
    }
    
    handleConditionOperatorChange(event) {
        this.dispatchEvent(new CustomEvent('conditionoperatorchange', {
            detail: { 
                id: event.target.dataset.id,
                value: event.detail.value 
            }
        }));
    }
    
    handleConditionValueChange(event) {
        this.dispatchEvent(new CustomEvent('conditionvaluechange', {
            detail: { 
                id: event.target.dataset.id,
                value: event.detail.value,
                checked: event.detail.checked
            }
        }));
    }
    
    handleDateLiteralChange(event) {
        this.dispatchEvent(new CustomEvent('dateliteralchange', {
            detail: { 
                id: event.target.dataset.id,
                value: event.detail.value 
            }
        }));
    }
    
    handleDynamicDaysChange(event) {
        this.dispatchEvent(new CustomEvent('dynamicdayschange', {
            detail: { 
                id: event.target.dataset.id,
                value: event.detail.value 
            }
        }));
    }
    
    handleLogicalOperatorChange(event) {
        this.dispatchEvent(new CustomEvent('logicaloperatorchange', {
            detail: { 
                id: event.target.dataset.id,
                value: event.detail.value 
            }
        }));
    }
    
    handleAddPicklistValueToCondition(event) {
        const rowId = event.target.dataset.id;
        
        this.dispatchEvent(new CustomEvent('addpicklistvaluetocondition', {
            detail: { 
                id: rowId,
                value: event.detail.value 
            }
        }));
    }
    
    handleRemovePicklistValueFromCondition(event) {
        this.dispatchEvent(new CustomEvent('removepicklistvaluefromcondition', {
            detail: { 
                id: event.target.dataset.id,
                picklistValue: event.target.dataset.picklistValue 
            }
        }));
    }
    
    handleAddUserToCondition(event) {
        const rowId = event.target.dataset.id;
        
        this.dispatchEvent(new CustomEvent('addusertocondition', {
            detail: { 
                id: rowId,
                user: event.detail.value 
            }
        }));
        
        // Clear the record picker after selection using data-id
        setTimeout(() => {
            const picker = this.template.querySelector(`lightning-record-picker[data-id="${rowId}"]`);
            if (picker && picker.clearSelection) {
                picker.clearSelection();
            }
        }, 100);
    }
    
    handleRemoveUserFromCondition(event) {
        this.dispatchEvent(new CustomEvent('removeuserfromcondition', {
            detail: { 
                id: event.target.dataset.id,
                userId: event.target.dataset.userId 
            }
        }));
    }
    
    handleAddLookupRecordToCondition(event) {
        const rowId = event.target.dataset.id;
        
        this.dispatchEvent(new CustomEvent('addlookuprecordtocondition', {
            detail: { 
                id: rowId,
                recordId: event.detail.recordId,
                value: event.detail.value 
            }
        }));
        
        // Clear the record picker after selection using data-id
        setTimeout(() => {
            const picker = this.template.querySelector(`lightning-record-picker[data-id="${rowId}"]`);
            if (picker && picker.clearSelection) {
                picker.clearSelection();
            }
        }, 100);
    }
    
    handleRemoveLookupRecordFromCondition(event) {
        this.dispatchEvent(new CustomEvent('removelookuprecordfromcondition', {
            detail: { 
                id: event.target.dataset.id,
                recordId: event.target.dataset.recordId 
            }
        }));
    }
    
    addConditionRow() {
        this.dispatchEvent(new CustomEvent('addconditionrow'));
    }
    
    removeConditionRow(event) {
        this.dispatchEvent(new CustomEvent('removeconditionrow', {
            detail: { id: event.target.dataset.id }
        }));
    }
    
    handleWhereClauseChange(event) {
        const newValue = event.target.value;
        this.dispatchEvent(new CustomEvent('whereclausechange', {
            detail: { value: newValue }
        }));
    }

    handleValidateCondition() {
        // Only allow validation if user has the custom permission
        // if (!hasGeneratedConditionAccess) {
        //     console.warn('User does not have permission to validate conditions');
        //     return;
        // }
        
        this.dispatchEvent(new CustomEvent('validatecondition'));
    }

    // Handle click on condition validation message to show records
    handleConditionMessageClick() {
        // Only allow if validation was successful
        if (this.conditionValidationVariant === 'success' && this.conditionValidationMessage) {
            this.dispatchEvent(new CustomEvent('conditioncountclick'));
        }
    }

    handleBack() {
        this.dispatchEvent(new CustomEvent('navigateback'));
    }

    handleNext() {
        this.dispatchEvent(new CustomEvent('navigatenext'));
    }
}
