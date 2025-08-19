import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import saveAutomation from '@salesforce/apex/RI_CommunicationAutomationController.saveAutomation';
import updateAutomation from '@salesforce/apex/RI_CommunicationAutomationController.updateAutomation';
import loadAutomation from '@salesforce/apex/RI_CommunicationAutomationController.loadAutomation';
import getEmailTemplates from '@salesforce/apex/RI_CommunicationAutomationController.getEmailTemplates';
import getPolicyFieldOptions from '@salesforce/apex/RI_CommunicationAutomationController.getPolicyFieldOptions';
import validateCondition from '@salesforce/apex/RI_CommunicationAutomationController.validateCondition';
import getEmailTemplatePreview from '@salesforce/apex/RI_CommunicationAutomationController.getEmailTemplatePreview';
import checkDuplicateAutomation from '@salesforce/apex/RI_CommunicationAutomationController.checkDuplicateAutomation';
import getRecordName from '@salesforce/apex/RI_CommunicationAutomationController.getRecordName';
import getAgentOptions from '@salesforce/apex/RI_CommunicationAutomationController.getAgentOptions';
import getAgencyOptions from '@salesforce/apex/RI_CommunicationAutomationController.getAgencyOptions';

// Import field references
import LIFECYCLE_STAGE_FIELD from '@salesforce/schema/Communication_Automation__c.Lifecycle_Stage__c';
import SENDER_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Sender_Type__c';
import RECIPIENT_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Recipient_Type__c';

export default class RI_AddAutomationModal extends LightningElement {
    @api showModal = false;
    @api recordId;
    @api isEditing = false;
    @api editingAutomationId = null;
    
    // Main automation fields
    @track automationName = '';
    @track targetObject = 'VRNA__Policy__c';
    @track lifecycleStage = '';
    @track scheduleFrequency = 'Daily';
    @track executionTime = '';
    @track isActive = true;
    @track description = '';
    @track whereClause = '';
    @track conditionValidationMessage = '';
    @track conditionValidationVariant = '';
    @track isValidatingCondition = false;
    @track policyFieldOptions = [];
    @track showConditionBuilderModal = false;
    @track showTemplatePreviewModal = false;
    @track selectedTemplatePreview = null;
    @track conditionRows = [
        { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, operatorOptions: [
            { label: '=', value: '=' },
            { label: '!=', value: '!=' },
            { label: 'LIKE', value: 'LIKE' },
            { label: 'NOT LIKE', value: 'NOT LIKE' }
        ], logicalOperator: 'AND' }
    ];
    
    // Communication type toggles
    @track enableEmail = false;
    @track enableSMS = false;
    @track enableTask = false;
    
    // Email configuration
    @track emailTemplateId = '';
    @track emailSenderType = 'NoReply';
    @track emailRecipientType = 'Primary Contact';
    @track emailContactField = '';
    
    // SMS configuration
    @track smsTemplate = '';
    @track smsRecipientType = 'Primary Contact Mobile';
    @track smsPhoneField = '';
    @track smsCustomMessage = '';
    
    // Task configuration
    @track taskSubject = '';
    @track taskType = 'Call';
    @track taskPriority = 'Normal';
    @track taskAssigneeType = 'Record Owner';
    @track taskAssigneeField = '';
    @track taskDescription = '';
    
    // UI state
    @track isSaving = false;
    @track emailTemplates = [];
    @track isCheckingDuplicates = false;
    @track duplicateCheckResult = null;
    @track recordName = '';

    // Primary Producer and Agency filtering

    

    
    // User timezone
    @track userTimezone = '';
    
    // Simple accordion state
    @track expandedSections = {
        basicInfo: false,
        agentFiltering: false,
        communicationTypes: false,
        conditionBuilder: false
    };


    



    // Modal title based on mode
    get modalTitle() {
        if (this.isEditing) {
            return 'Edit Automation';
        } else if (this.editingAutomationId) {
            return 'Clone Automation';
        } else {
            return 'Add New Automation';
        }
    }

    // User record picker configuration
    get userFilters() {
        return [
            {
                fieldPath: 'IsActive',
                operator: 'eq',
                value: true
            }
        ];
    }

    // Account Manager filter
    get accountManagerFilter() {
        return [
            {
                fieldPath: 'IsActive',
                operator: 'eq',
                value: true
            },
            {
                fieldPath: 'VRNA__Account_Manager__c',
                operator: 'eq',
                value: true
            }
        ];
    }

    // Primary Producer filter
    get primaryProducerFilter() {
        return [
            {
                fieldPath: 'IsActive',
                operator: 'eq',
                value: true
            },
            {
                fieldPath: 'VRNA__Producer__c',
                operator: 'eq',
                value: true
            }
        ];
    }

    // CSR filter
    get csrFilter() {
        return [
            {
                fieldPath: 'IsActive',
                operator: 'eq',
                value: true
            },
            {
                fieldPath: 'CSR__c',
                operator: 'eq',
                value: true
            }
        ];
    }







    // Watcher for edit mode - use a more reliable approach
    renderedCallback() {
        // Check if we need to load automation data for editing
        if (this.showModal && this.isEditing && this.editingAutomationId && !this._hasLoadedForEditing) {
            console.log('Rendered callback - loading automation for editing:', this.editingAutomationId);
            this._hasLoadedForEditing = true;
            // Use setTimeout to ensure the modal is fully rendered
            setTimeout(() => {
                this.loadAutomationForEditing();
            }, 100);
        }
    }

    // Wire services for picklist values
    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: LIFECYCLE_STAGE_FIELD })
    lifecycleStagePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SENDER_TYPE_FIELD })
    senderTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: RECIPIENT_TYPE_FIELD })
    recipientTypePicklistValues;

    // Alternative approach: Add a method that can be called from parent
    @api
    loadAutomationData() {
        if (this.isEditing && this.editingAutomationId) {
            console.log('loadAutomationData called - loading automation for editing:', this.editingAutomationId);
            this.loadAutomationForEditing();
        }
    }

    // Load automation data for cloning (similar to editing but modifies the data)
    @api
    loadAutomationDataForCloning() {
        if (this.editingAutomationId) {
            console.log('loadAutomationDataForCloning called - loading automation for cloning:', this.editingAutomationId);
            this.loadAutomationForCloning();
        }
    }



    // Load automation data for editing
    async loadAutomationForEditing() {
        try {
            console.log('Loading automation data for ID:', this.editingAutomationId);
            const automationData = await loadAutomation({ automationId: this.editingAutomationId });
            console.log('Loaded automation data:', automationData);
            
            // Ensure field options are loaded before populating form
            await this.loadPolicyFields();
            await this.loadAgentOptions();
            await this.loadAgencyOptions();
            
            await this.populateFormWithAutomationData(automationData);
        } catch (error) {
            console.error('Error loading automation data:', error);
            this.showToast('Error', error.body?.message || 'Failed to load automation data', 'error');
        }
    }

    // Load automation data for cloning
    async loadAutomationForCloning() {
        try {
            console.log('Loading automation data for cloning ID:', this.editingAutomationId);
            const automationData = await loadAutomation({ automationId: this.editingAutomationId });
            console.log('Loaded automation data for cloning:', automationData);
            
            // Ensure field options are loaded before populating form
            await this.loadPolicyFields();
            await this.loadAgentOptions();
            await this.loadAgencyOptions();
            
            // Modify the data for cloning
            const clonedData = {
                ...automationData,
                automationName: automationData.automationName ? `${automationData.automationName} (Copy)` : 'New Automation (Copy)',
                isActive: false, // Start as inactive
                whereClause: this.removeRecordIdFromWhereClause(automationData.whereClause) // Remove record-specific conditions
            };
            
            console.log('Modified data for cloning:', clonedData);
            await this.populateFormWithAutomationData(clonedData);
        } catch (error) {
            console.error('Error loading automation data for cloning:', error);
            this.showToast('Error', error.body?.message || 'Failed to load automation data for cloning', 'error');
        }
    }

    // Remove record ID from where clause for cloning
    removeRecordIdFromWhereClause(whereClause) {
        if (!whereClause || whereClause.trim() === '') {
            return '';
        }
        
        console.log('Original where clause:', whereClause);
        
        // Remove "Id = 'recordId'" patterns
        let cleanedClause = whereClause.replace(/Id\s*=\s*'[^']*'/gi, '');
        
        // Remove "AND Id = 'recordId'" patterns
        cleanedClause = cleanedClause.replace(/\s+AND\s+Id\s*=\s*'[^']*'/gi, '');
        
        // Remove "Id = 'recordId' AND" patterns
        cleanedClause = cleanedClause.replace(/Id\s*=\s*'[^']*'\s+AND\s+/gi, '');
        
        // Clean up extra AND/OR operators
        cleanedClause = cleanedClause.replace(/^\s*(AND|OR)\s+/i, ''); // Remove leading AND/OR
        cleanedClause = cleanedClause.replace(/\s+(AND|OR)\s*$/i, ''); // Remove trailing AND/OR
        
        // Clean up extra whitespace
        cleanedClause = cleanedClause.trim();
        
        console.log('Cleaned where clause for cloning:', cleanedClause);
        return cleanedClause;
    }

    // Populate form with automation data
    async populateFormWithAutomationData(automationData) {
        console.log('Populating form with data:', automationData);
        
        // Field options should already be loaded by the calling method
        console.log('Current policyFieldOptions length:', this.policyFieldOptions?.length || 0);
        
        // Basic automation fields
        this.automationName = automationData.automationName || '';
        this.targetObject = automationData.targetObject || 'VRNA__Policy__c';
        this.lifecycleStage = automationData.lifecycleStage || '';
        this.scheduleFrequency = automationData.scheduleFrequency || 'Daily';
        this.executionTime = automationData.executionTime || '';
        this.isActive = automationData.isActive || false;
        this.description = automationData.description || '';
        this.whereClause = automationData.whereClause || '';

        // Parse whereClause into condition rows for the condition builder
        console.log('About to call parseWhereClauseToConditionRows with:', automationData.whereClause);
        console.log('Field options available:', this.policyFieldOptions?.length || 0);
        
        if (this.policyFieldOptions && this.policyFieldOptions.length > 0) {
            this.parseWhereClauseToConditionRows(automationData.whereClause);
            console.log('After parseWhereClauseToConditionRows, conditionRows:', this.conditionRows);
        } else {
            console.log('Field options not available yet, skipping parsing');
            // Set a default condition row
            this.conditionRows = [
                { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
            ];
        }
        
        // Update condition rows with proper field metadata (picklist values, etc.)
        console.log('About to call updateConditionRowsWithFieldMetadata');
        this.updateConditionRowsWithFieldMetadata();
        console.log('After updateConditionRowsWithFieldMetadata, conditionRows:', this.conditionRows);
        
        // If we skipped parsing earlier due to missing field options, try again now
        if (this.policyFieldOptions && this.policyFieldOptions.length > 0 && automationData.whereClause && this.conditionRows.length === 1 && !this.conditionRows[0].field) {
            console.log('Retrying parsing now that field options are available');
            this.parseWhereClauseToConditionRows(automationData.whereClause);
            this.updateConditionRowsWithFieldMetadata();
            console.log('After retry parsing, conditionRows:', this.conditionRows);
        }
        
        // Sync the whereClause display after parsing
        console.log('About to call syncConditionFromRows');
        this.syncConditionFromRows();
        console.log('After syncConditionFromRows, whereClause:', this.whereClause);

        // Communication type toggles
        this.enableEmail = automationData.enableEmail || false;
        this.enableSMS = automationData.enableSMS || false;
        this.enableTask = automationData.enableTask || false;

        // Email configuration
        this.emailTemplateId = automationData.emailTemplateId || '';
        this.emailSenderType = automationData.emailSenderType || 'NoReply';
        this.emailRecipientType = automationData.emailRecipientType || 'Primary Contact';
        this.emailContactField = automationData.emailContactField || '';

        // SMS configuration
        this.smsTemplate = automationData.smsTemplate || '';
        this.smsRecipientType = automationData.smsRecipientType || 'Primary Contact Mobile';
        this.smsPhoneField = automationData.smsPhoneField || '';
        this.smsCustomMessage = automationData.smsCustomMessage || '';

        // Task configuration
        this.taskSubject = automationData.taskSubject || '';
        this.taskType = automationData.taskType || 'Call';
        this.taskPriority = automationData.taskPriority || 'Normal';
        this.taskAssigneeType = automationData.taskAssigneeType || 'Record Owner';
        this.taskAssigneeField = automationData.taskAssigneeField || '';
        this.taskDescription = automationData.taskDescription || '';

        // Primary Producer and Agency filtering
        

        
        console.log('Form populated. Current values:', {
            automationName: this.automationName,
            lifecycleStage: this.lifecycleStage,
            enableEmail: this.enableEmail,
            enableSMS: this.enableSMS,
            enableTask: this.enableTask,
            whereClause: this.whereClause
        });
    }

    // Update condition rows with proper field metadata (picklist values, etc.)
    updateConditionRowsWithFieldMetadata() {
        if (!this.conditionRows || this.conditionRows.length === 0) {
            return;
        }
        
        this.conditionRows = this.conditionRows.map(row => {
            if (row.field && this.policyFieldOptions && this.policyFieldOptions.length > 0) {
                const fieldMeta = this.policyFieldOptions.find(f => f.value === row.field);
                if (fieldMeta) {
                    return {
                        ...row,
                        dataType: fieldMeta.dataType,
                        inputType: fieldMeta.inputType,
                        isBoolean: fieldMeta.dataType === 'Boolean',
                        isPicklist: fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type',
                        isUserField: fieldMeta.isUserField || false,
                        isLookup: fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference',
                        lookupObject: fieldMeta.lookupObject || fieldMeta.referenceTo,
                        picklistValues: fieldMeta.picklistValues || [],
                        isDate: fieldMeta.dataType === 'Date' || fieldMeta.dataType === 'DateTime',
                        // Preserve multi-select state based on operator
                        isMultiSelect: (row.operator === 'IN' || row.operator === 'NOT IN')
                    };
                }
            }
            return row;
        });
        
        console.log('Updated condition rows with field metadata:', this.conditionRows);
    }

    // Parse whereClause into condition rows for the condition builder
    parseWhereClauseToConditionRows(whereClause) {
        try {
            console.log('=== STARTING PARSE ===');
            console.log('Input whereClause:', whereClause);
            
            if (!whereClause || whereClause.trim() === '') {
                console.log('Empty whereClause, setting default condition row');
                // Reset to default condition row
                this.conditionRows = [
                    { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
                ];
                return;
            }

        console.log('Parsing whereClause:', whereClause);
        console.log('Available policyFieldOptions:', this.policyFieldOptions);
        console.log('policyFieldOptions length:', this.policyFieldOptions?.length || 0);
        console.log('policyFieldOptions content:', JSON.stringify(this.policyFieldOptions));
        
        // Enhanced parsing for common patterns
        const conditions = [];
        const parts = whereClause.split(' AND ');
        console.log('Split parts:', parts);
        
        parts.forEach((part, index) => {
            try {
                console.log(`Processing part ${index}:`, part);
                
                // Skip if it's just an ID condition (for record-specific automations)
                if (part.includes("Id = '") && part.includes("'")) {
                    console.log('Skipping ID condition part');
                    return;
                }
            
            // Handle different patterns
            let match = null;
            let field = '';
            let operator = '=';
            let value = '';
            let dataType = 'String';
            let inputType = 'text';
            let isBoolean = false;
            let isDate = false;
            
            // Pattern 1: field__c IN ('value1', 'value2', 'value3')
            console.log('Testing IN pattern for part:', part);
            console.log('Part contains IN:', part.includes(' IN '));
            console.log('Part contains NOT IN:', part.includes(' NOT IN '));
            console.log('Part length:', part.length);
            console.log('Part characters:', Array.from(part).map(c => c.charCodeAt(0)));
            
            // Simple string parsing approach - no regex match arrays
            if (part.includes(' IN ') || part.includes(' NOT IN ')) {
                console.log('IN/NOT IN pattern detected, parsing manually');
                
                // Find the field name (everything before " IN (" or " NOT IN (" with flexible spacing)
                const inPattern = /\s+IN\s*\(/;
                const notInPattern = /\s+NOT\s+IN\s*\(/;
                
                // Also try a more flexible pattern for NOT IN
                const notInPatternFlexible = /\s+NOT\s+IN\s*\(/i;
                
                console.log('Testing inPattern:', inPattern, 'against part:', part);
                console.log('Testing notInPattern:', notInPattern, 'against part:', part);
                
                const inMatch = part.match(inPattern);
                const notInMatch = part.match(notInPattern);
                
                console.log('inMatch result:', inMatch);
                console.log('notInMatch result:', notInMatch);
                
                if (inMatch) {
                    const inIndex = part.indexOf(inMatch[0]);
                    field = part.substring(0, inIndex).trim();
                    operator = 'IN';
                    console.log('Extracted field:', field, 'operator:', operator);
                } else if (notInMatch) {
                    const notInIndex = part.indexOf(notInMatch[0]);
                    field = part.substring(0, notInIndex).trim();
                    operator = 'NOT IN';
                    console.log('Extracted field:', field, 'operator:', operator);
                } else {
                    console.error('No IN or NOT IN pattern found in part:', part);
                    console.error('Available patterns tested:');
                    console.error('- IN pattern:', inPattern);
                    console.error('- NOT IN pattern:', notInPattern);
                    
                    // Fallback: try to extract field name manually
                    console.log('Attempting fallback parsing...');
                    const words = part.split(/\s+/);
                    console.log('Split words:', words);
                    
                    // Look for a field name pattern (ends with __c)
                    for (let i = 0; i < words.length; i++) {
                        if (words[i].endsWith('__c')) {
                            field = words[i];
                            if (i + 1 < words.length && words[i + 1] === 'IN') {
                                operator = 'IN';
                            } else if (i + 2 < words.length && words[i + 1] === 'NOT' && words[i + 2] === 'IN') {
                                operator = 'NOT IN';
                            }
                            console.log('Fallback extracted field:', field, 'operator:', operator);
                            break;
                        }
                    }
                    
                    if (!field) {
                        console.error('Could not extract field name from part:', part);
                        return;
                    }
                }
                
                // Find the values between parentheses
                const startParen = part.indexOf('(');
                const endParen = part.lastIndexOf(')');
                
                if (startParen !== -1 && endParen !== -1 && endParen > startParen) {
                    const valuesString = part.substring(startParen + 1, endParen);
                    console.log('Extracted values string:', valuesString);
                    
                    // Split by comma and clean up quotes
                    const values = valuesString.split(',').map(v => v.trim().replace(/'/g, '').replace(/"/g, ''));
                    value = values.join(',');
                    
                    console.log('Parsed values:', values);
                    console.log('Final value:', value);
                } else {
                    console.error('No parentheses found in part:', part);
                    return;
                }
                

                
                // Determine data type based on field name
                if (field.toLowerCase().includes('date') || field.toLowerCase().includes('time')) {
                    dataType = 'Date';
                    inputType = 'date';
                    isDate = true;
                }
            }
            
            // Pattern 2: field__c = 'value'
            if (!match) {
                match = part.match(/(\w+__c)\s*([=<>!]+)\s*['"]?([^'"]*)['"]?/);
                if (match) {
                    [, field, operator, value] = match;
                    
                    // Determine data type based on field name or value
                    if (field.toLowerCase().includes('date') || field.toLowerCase().includes('time')) {
                        dataType = 'Date';
                        inputType = 'date';
                        isDate = true;
                    } else if (value.toLowerCase() === 'true' || value.toLowerCase() === 'false') {
                        dataType = 'Boolean';
                        inputType = 'checkbox';
                        isBoolean = true;
                    } else if (value === 'null') {
                        dataType = 'String';
                        inputType = 'text';
                    }
                }
            }
            
            // Pattern 2: field__c != null
            if (!match) {
                match = part.match(/(\w+__c)\s*!=\s*null/);
                if (match) {
                    [, field] = match;
                    operator = '!=';
                    value = 'null';
                }
            }
            
            // Pattern 3: field__c = null
            if (!match) {
                match = part.match(/(\w+__c)\s*=\s*null/);
                if (match) {
                    [, field] = match;
                    operator = '=';
                    value = 'null';
                }
            }
            
            if (field) {
                console.log('Field found:', field, 'operator:', operator, 'value:', value);
                // Get field metadata to determine proper field type and properties
                console.log('Looking for field:', field, 'in policyFieldOptions');
                console.log('policyFieldOptions array:', this.policyFieldOptions);
                console.log('policyFieldOptions length:', this.policyFieldOptions?.length || 0);
                
                try {
                    const fieldMeta = this.policyFieldOptions.find(f => f.value === field);
                    console.log('Found fieldMeta:', fieldMeta);
                    
                    if (!fieldMeta) {
                        console.error('Field metadata not found for field:', field);
                        return; // Skip this part if field metadata is not found
                    }
                    
                    let isPicklist = false;
                    let isUserField = false;
                    let isLookup = false;
                    let lookupObject = null;
                    let picklistValues = [];
                    let selectedUsers = null;
                    let selectedLookupRecords = null;
                    let selectedPicklistValueIds = [];
                    let selectedPicklistValues = [];
                    let isMultiSelect = false;
                
                if (fieldMeta) {
                    isPicklist = fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type';
                    isUserField = fieldMeta.isUserField || false;
                    isLookup = fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference';
                    lookupObject = fieldMeta.lookupObject || fieldMeta.referenceTo;
                    picklistValues = fieldMeta.picklistValues || [];
                    
                    // Determine if it's multi-select based on operator
                    isMultiSelect = (operator === 'IN' || operator === 'NOT IN');
                    
                    // Handle different field types for value parsing
                    if (isUserField) {
                        // For user fields, parse the value as user IDs
                        if (value && value !== 'null') {
                            // For IN clauses, value is already parsed as comma-separated
                            const userIds = value.split(',').map(v => v.trim());
                            selectedUsers = userIds.map(id => ({ id: id, name: `User ${id.substring(0, 8)}...` }));
                            // Fetch actual user names asynchronously
                            userIds.forEach((userId, idx) => {
                                this.fetchUserNameForCondition(userId, conditions.length);
                            });
                        } else {
                            selectedUsers = [];
                        }
                    } else if (isLookup) {
                        // For lookup fields, parse the value as record IDs
                        if (value && value !== 'null') {
                            // For IN clauses, value is already parsed as comma-separated
                            const recordIds = value.split(',').map(v => v.trim());
                            selectedLookupRecords = recordIds.map(id => ({ id: id, name: `Record ${id.substring(0, 8)}...` }));
                            // Fetch actual record names asynchronously
                            recordIds.forEach((recordId, idx) => {
                                this.fetchLookupRecordNameForCondition(recordId, conditions.length);
                            });
                        } else {
                            selectedLookupRecords = [];
                        }
                    } else if (isPicklist) {
                        // For picklist fields, parse the value as picklist values
                        if (value && value !== 'null') {
                            // For IN clauses, value is already parsed as comma-separated
                            const picklistValues = value.split(',').map(v => v.trim());
                            console.log('Parsing picklist values for field:', field, 'values:', picklistValues);
                            selectedPicklistValueIds = picklistValues;
                            selectedPicklistValues = picklistValues.map(pv => {
                                const option = fieldMeta.picklistValues.find(opt => opt.value === pv);
                                console.log('Found option for value:', pv, 'option:', option);
                                return {
                                    value: pv,
                                    label: option ? option.label : pv
                                };
                            });
                            console.log('Final selectedPicklistValues:', selectedPicklistValues);
                        } else {
                            selectedPicklistValueIds = [];
                            selectedPicklistValues = [];
                        }
                    }
                }
                
                const conditionRow = {
                    id: Date.now() + index,
                    field: field,
                    dataType: fieldMeta ? fieldMeta.dataType : dataType,
                    inputType: fieldMeta ? fieldMeta.inputType : inputType,
                    operator: operator,
                    value: value,
                    isBoolean: isBoolean,
                    isPicklist: isPicklist,
                    picklistValues: picklistValues,
                    isDate: isDate,
                    dynamicDays: '',
                    showDynamicDays: false,
                    isMultiSelect: isMultiSelect,
                    isUserField: isUserField,
                    isLookup: isLookup,
                    lookupObject: lookupObject,
                    selectedUsers: selectedUsers,
                    selectedLookupRecords: selectedLookupRecords,
                    selectedPicklistValueIds: selectedPicklistValueIds,
                    selectedPicklistValues: selectedPicklistValues,
                    selectedPicklistValue: '',
                    operatorOptions: this.getOperatorOptionsForField(fieldMeta ? fieldMeta.dataType : dataType, isMultiSelect),
                    logicalOperator: index === 0 ? 'AND' : 'AND'
                };
                
                console.log('Created condition row for field:', field, 'conditionRow:', conditionRow);
                conditions.push(conditionRow);
                } catch (fieldError) {
                    console.error('Error processing field metadata for field:', field, 'error:', fieldError);
                }
            } else {
                console.log('No field found for part:', part);
            }

            } catch (error) {
                console.error('Error processing part:', part, 'error:', error);
                console.error('Error message:', error.message);
                console.error('Error stack:', error.stack);
            }
        });
        
        console.log('Total conditions found:', conditions.length);
        if (conditions.length > 0) {
            this.conditionRows = conditions;
            console.log('Set conditionRows to parsed conditions:', this.conditionRows);
        } else {
            // Fallback to default
            this.conditionRows = [
                { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
            ];
            console.log('Set conditionRows to default (no conditions found)');
        }
        
        console.log('Final parsed condition rows:', this.conditionRows);
    } catch (error) {
        console.error('Error in parseWhereClauseToConditionRows:', error);
        // Set default condition row on error
        this.conditionRows = [
            { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
        ];
    }
    }





    
    // Field-level error tracking
    @track fieldErrors = {
        lifecycleStage: '',
        executionTime: '',
        communicationTypes: '',
        emailTemplate: '',
        smsTemplate: '',
        taskSubject: ''
    };

    // Options for picklists
    get targetObjectOptions() {
        return [
            { label: 'Policy', value: 'VRNA__Policy__c' }
        ];
    }

    get lifecycleStageOptions() {
        const options = [{ label: 'Select Lifecycle Stage', value: '' }];
        
        if (this.lifecycleStagePicklistValues.data) {
            this.lifecycleStagePicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }
        
        return options;
    }

    get scheduleFrequencyOptions() {
        return [
            { label: 'Daily', value: 'Daily' },
            { label: 'Once', value: 'Once' }
        ];
    }

    get emailSenderTypeOptions() {
        const options = [];
        
        if (this.senderTypePicklistValues.data) {
            this.senderTypePicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }
        
        if (this.targetObject === 'VRNA__Policy__c') {
            return options;
        } else {
            // Filter to only show DoNotReply for non-Policy objects
            return options.filter(option => option.value === 'DoNotReply');
        }
    }

    get emailRecipientTypeOptions() {
        const options = [];
        
        if (this.recipientTypePicklistValues.data) {
            this.recipientTypePicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }
        
        if (this.targetObject === 'VRNA__Policy__c') {
            return options;
        } else {
            // Filter to only show Primary Contact for non-Policy objects
            return options.filter(option => 
                option.value === 'Primary Contact'
            );
        }
    }

    get smsRecipientTypeOptions() {
        return [
            { label: 'Primary Contact Mobile', value: 'Primary Contact Mobile' },
            { label: 'Secondary Contact Mobile', value: 'Secondary Contact Mobile' }
        ];
    }

    get taskTypeOptions() {
        return [
            { label: 'Call', value: 'Call' },
            { label: 'Email', value: 'Email' },
            { label: 'Meeting', value: 'Meeting' },
            { label: 'Other', value: 'Other' }
        ];
    }

    get taskPriorityOptions() {
        return [
            { label: 'Low', value: 'Low' },
            { label: 'Normal', value: 'Normal' },
            { label: 'High', value: 'High' }
        ];
    }

    get taskAssigneeTypeOptions() {
        return [
            { label: 'Record Owner', value: 'Record Owner' },
            { label: 'Specific User', value: 'Specific User' },
            { label: 'Queue', value: 'Queue' }
        ];
    }

    // Simple accordion methods
    toggleSection(sectionName) {
        this.expandedSections[sectionName] = !this.expandedSections[sectionName];
    }

    isSectionExpanded(sectionName) {
        return this.expandedSections[sectionName];
    }

    getSectionIcon(sectionName) {
        return this.expandedSections[sectionName] ? 'utility:chevrondown' : 'utility:chevronright';
    }



    get emailTemplateOptions() {
        return [
            { label: 'Select Template', value: '' },
            ...this.emailTemplates.map(template => ({
                label: template.label,
                value: template.value
            }))
        ];
    }

    get saveButtonLabel() {
        return this.isSaving ? 'Saving...' : 'Save Automation';
    }



    get isTemplateSelected() {
        return this.emailTemplateId && this.emailTemplateId.trim() !== '';
    }

    get showExecutionTime() {
        return true;
    }

    get showContactField() {
        return this.emailRecipientType === 'Custom Field';
    }

    // Error state getters
    get lifecycleStageError() {
        return this.fieldErrors.lifecycleStage;
    }

    get executionTimeError() {
        return this.fieldErrors.executionTime;
    }

    get communicationTypesError() {
        return this.fieldErrors.communicationTypes;
    }

    get emailTemplateError() {
        return this.fieldErrors.emailTemplate;
    }

    get smsTemplateError() {
        return this.fieldErrors.smsTemplate;
    }

    get taskSubjectError() {
        return this.fieldErrors.taskSubject;
    }

    // Event handlers for form fields
    handleTargetObjectChange(event) {
        this.targetObject = event.detail.value;
        this.computeAutomationName();
    }

    handleLifecycleStageChange(event) {
        this.lifecycleStage = event.detail.value;
        this.computeAutomationName();
        // Clear error when field is changed
        if (this.fieldErrors.lifecycleStage) {
            this.fieldErrors.lifecycleStage = '';
        }
    }

    handleScheduleFrequencyChange(event) {
        this.scheduleFrequency = event.detail.value;
    }

    handleExecutionTimeChange(event) {
        this.executionTime = event.detail.value;
        // Clear error when field is changed
        if (this.fieldErrors.executionTime) {
            this.fieldErrors.executionTime = '';
        }
    }

    handleIsActiveChange(event) {
        this.isActive = event.target.checked;
    }

    handleDescriptionChange(event) {
        this.description = event.detail.value;
    }

    handleWhereClauseChange(event) {
        this.whereClause = event.detail.value;
        this.conditionValidationMessage = '';
        this.conditionValidationVariant = '';
    }

    // Condition builder handlers
    handleOpenConditionBuilder() {
        this.showConditionBuilderModal = true;
        
        // Sync the whereClause from condition rows to ensure it's properly displayed
        this.syncConditionFromRows();
        
        // Add attribute to prevent body scroll and trigger animations
        this.template.host.setAttribute('data-modal-open', 'true');
        
        // Add animation class after a brief delay to trigger slide-in
        setTimeout(() => {
            const slider = this.template.querySelector('.condition-builder-slider');
            const backdrop = this.template.querySelector('.slider-backdrop');
            if (slider) slider.classList.add('show');
            if (backdrop) backdrop.classList.add('show');
        }, 10);
    }

    handleCloseConditionBuilder() {
        // Remove animation classes first
        const slider = this.template.querySelector('.condition-builder-slider');
        const backdrop = this.template.querySelector('.slider-backdrop');
        if (slider) slider.classList.remove('show');
        if (backdrop) backdrop.classList.remove('show');
        
        // Hide modal after animation completes
        setTimeout(() => {
            this.showConditionBuilderModal = false;
            
            // Remove attribute to restore body scroll
            this.template.host.removeAttribute('data-modal-open');
        }, 300);
    }

    handleApplyCondition() {
        this.syncConditionFromRows();
        this.handleCloseConditionBuilder();
    }

    // Validate condition button
    async handleValidateCondition(event) {
        // Prevent event from bubbling up to accordion header
        if (event) {
            event.stopPropagation();
        }
        
        this.conditionValidationMessage = '';
        this.conditionValidationVariant = '';
        this.isValidatingCondition = true;
        try {
            // Build the final whereClause with record ID if available (same logic as save)
            let finalWhereClause = this.whereClause;
            if (this.recordId) {
                if (finalWhereClause && finalWhereClause.trim() !== '') {
                    finalWhereClause = `Id = '${this.recordId}' AND ${finalWhereClause}`;
                } else {
                    finalWhereClause = `Id = '${this.recordId}'`;
                }
            }

            const result = await validateCondition({ 
                targetObject: this.targetObject, 
                whereClause: finalWhereClause
            });
            
            if (result && result.success) {
                this.conditionValidationVariant = 'success';
                const count = typeof result.recordCount === 'number' ? result.recordCount : 0;
                this.conditionValidationMessage = `Condition is valid. ${count} record(s) found.`;
                this.showToast('Condition Valid', `Condition is valid. ${count} record(s) found.`, 'success');
            } else {
                this.conditionValidationVariant = 'error';
                this.conditionValidationMessage = result && result.message ? result.message : 'Invalid condition.';
                this.showToast('Condition Invalid', result && result.message ? result.message : 'Invalid condition.', 'error');
            }
        } catch (e) {
            this.conditionValidationVariant = 'error';
            this.conditionValidationMessage = e.body?.message || e.message || 'Invalid condition.';
            this.showToast('Condition Error', e.body?.message || e.message || 'Invalid condition.', 'error');
        } finally {
            this.isValidatingCondition = false;
        }
    }

    // Auto-validate condition without updating UI (for save process)
    async autoValidateCondition() {
        try {
            // Build the final whereClause with record ID if available (same logic as save)
            let finalWhereClause = this.whereClause;
            if (this.recordId) {
                if (finalWhereClause && finalWhereClause.trim() !== '') {
                    finalWhereClause = `Id = '${this.recordId}' AND ${finalWhereClause}`;
                } else {
                    finalWhereClause = `Id = '${this.recordId}'`;
                }
            }

            const result = await validateCondition({ 
                targetObject: this.targetObject, 
                whereClause: finalWhereClause
            });
            
            // Update the validation message and variant for consistency
            if (result && result.success) {
                this.conditionValidationVariant = 'success';
                const count = typeof result.recordCount === 'number' ? result.recordCount : 0;
                this.conditionValidationMessage = `Condition is valid. ${count} record(s) found.`;
                return { isValid: true, message: this.conditionValidationMessage };
            } else {
                this.conditionValidationVariant = 'error';
                this.conditionValidationMessage = result && result.message ? result.message : 'Invalid condition.';
                return { isValid: false, message: this.conditionValidationMessage };
            }
        } catch (e) {
            this.conditionValidationVariant = 'error';
            this.conditionValidationMessage = e.body?.message || e.message || 'Invalid condition.';
            return { isValid: false, message: this.conditionValidationMessage };
        }
    }





    // Computed class for validation message color
    get conditionValidationClass() {
        if (!this.conditionValidationMessage) {
            return '';
        }
        return this.conditionValidationVariant === 'success'
            ? 'slds-text-color_success'
            : 'slds-text-color_error';
    }

    // Event handlers for communication type toggles
    handleEmailToggle(event) {
        // Prevent event from bubbling up to accordion header
        event.stopPropagation();
        this.enableEmail = !this.enableEmail;
        // Clear communication types error when any type is toggled
        if (this.fieldErrors.communicationTypes) {
            this.fieldErrors.communicationTypes = '';
        }
    }

    handleSMSToggle(event) {
        // Prevent event from bubbling up to accordion header
        event.stopPropagation();
        this.enableSMS = !this.enableSMS;
        // Clear communication types error when any type is toggled
        if (this.fieldErrors.communicationTypes) {
            this.fieldErrors.communicationTypes = '';
        }
    }

    handleTaskToggle(event) {
        // Prevent event from bubbling up to accordion header
        event.stopPropagation();
        this.enableTask = !this.enableTask;
        // Clear communication types error when any type is toggled
        if (this.fieldErrors.communicationTypes) {
            this.fieldErrors.communicationTypes = '';
        }
    }

    // Event handlers for email configuration
    handleEmailTemplateChange(event) {
        this.emailTemplateId = event.detail.value;
        // Clear error when field is changed
        if (this.fieldErrors.emailTemplate) {
            this.fieldErrors.emailTemplate = '';
        }
    }

    async handlePreviewTemplate(event) {
        // Prevent event from bubbling up to accordion header
        if (event) {
            event.stopPropagation();
        }
        
        if (!this.emailTemplateId) {
            this.showToast('Error', 'Please select a template first', 'error');
            return;
        }

        try {
            this.selectedTemplatePreview = await getEmailTemplatePreview({ templateId: this.emailTemplateId });
            this.showTemplatePreviewModal = true;
            
            // Add attribute to prevent body scroll and trigger animations
            this.template.host.setAttribute('data-modal-open', 'true');
            
            // Force a reflow to ensure animations work
            setTimeout(() => {
                const slider = this.template.querySelector('.template-preview-slider');
                const backdrop = this.template.querySelector('.template-preview-backdrop');
                
                if (slider) {
                    slider.classList.add('show');
                }
                if (backdrop) {
                    backdrop.classList.add('show');
                }
                
                // Set the email content HTML
                if (this.selectedTemplatePreview && this.selectedTemplatePreview.body) {
                    const emailContent = this.template.querySelector('.email-content');
                    if (emailContent) {
                        emailContent.innerHTML = this.selectedTemplatePreview.body;
                    }
                }
            }, 10);
        } catch (error) {
            console.error('Error loading template preview:', error);
            this.showToast('Error', 'Failed to load template preview', 'error');
        }
    }

    handleCloseTemplatePreview() {
        // Remove animation classes first
        const slider = this.template.querySelector('.template-preview-slider');
        const backdrop = this.template.querySelector('.template-preview-backdrop');
        if (slider) slider.classList.remove('show');
        if (backdrop) backdrop.classList.remove('show');
        
        // Hide modal after animation completes
        setTimeout(() => {
            this.showTemplatePreviewModal = false;
            this.selectedTemplatePreview = null;
            
            // Remove attribute to restore body scroll
            this.template.host.removeAttribute('data-modal-open');
        }, 300);
    }

    handleEmailSenderTypeChange(event) {
        this.emailSenderType = event.detail.value;
    }

    handleEmailRecipientTypeChange(event) {
        this.emailRecipientType = event.detail.value;
    }

    handleEmailContactFieldChange(event) {
        this.emailContactField = event.detail.value;
    }

    // Event handlers for SMS configuration
    handleSMSTemplateChange(event) {
        this.smsTemplate = event.detail.value;
        // Clear error when field is changed
        if (this.fieldErrors.smsTemplate) {
            this.fieldErrors.smsTemplate = '';
        }
    }

    handleSMSRecipientTypeChange(event) {
        this.smsRecipientType = event.detail.value;
    }

    handleSMSPhoneFieldChange(event) {
        this.smsPhoneField = event.detail.value;
    }

    handleSMSCustomMessageChange(event) {
        this.smsCustomMessage = event.detail.value;
    }

    // Event handlers for task configuration
    handleTaskSubjectChange(event) {
        this.taskSubject = event.detail.value;
        // Clear error when field is changed
        if (this.fieldErrors.taskSubject) {
            this.fieldErrors.taskSubject = '';
        }
    }

    handleTaskTypeChange(event) {
        this.taskType = event.detail.value;
    }

    handleTaskPriorityChange(event) {
        this.taskPriority = event.detail.value;
    }

    handleTaskAssigneeTypeChange(event) {
        this.taskAssigneeType = event.detail.value;
    }

    handleTaskAssigneeFieldChange(event) {
        this.taskAssigneeField = event.detail.value;
    }

    handleTaskDescriptionChange(event) {
        this.taskDescription = event.detail.value;
    }





    // Account Manager handlers
    handleAddIncludedAccountManager(event) {
        console.log('handleAddIncludedAccountManager event:', event.detail);
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            console.log('Selected userId:', userId);
            
            // Check if user is already added
            if (!this.includedAccountManagerPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.includedAccountManagerPills = [...this.includedAccountManagerPills, newPill];
                console.log('Added to includedAccountManagerPills:', this.includedAccountManagerPills);
                
                // Fetch the actual user name
                this.fetchAccountManagerName(userId, 'included');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        console.log('selectedRecords:', selectedRecords);
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                console.log('Processing user:', user);
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                console.log('userName:', userName, 'userId:', userId);
                
                if (userId && !this.includedAccountManagerPills.find(pill => pill.id === userId)) {
                    this.includedAccountManagerPills = [...this.includedAccountManagerPills, {
                        id: userId,
                        name: userName
                    }];
                    console.log('Added to includedAccountManagerPills:', this.includedAccountManagerPills);
                }
            });
        }
        
        // Clear the record picker selection
        this.selectedIncludedAccountManagers = [];
        
        // Force clear the record picker component after a brief delay to ensure DOM update
        setTimeout(() => {
            const picker = this.template.querySelector('lightning-record-picker[data-id="includedAccountManagerPicker"]');
            if (picker) {
                picker.clearSelection();
            }
        }, 100);
    }

    handleRemoveIncludedAccountManager(event) {
        const accountManagerId = event.currentTarget.dataset.id;
        console.log('Removing included account manager with ID:', accountManagerId);
        console.log('Current included account manager pills:', this.includedAccountManagerPills);
        this.includedAccountManagerPills = this.includedAccountManagerPills.filter(pill => pill.id !== accountManagerId);
        console.log('After removal:', this.includedAccountManagerPills);
    }

    handleAddExcludedAccountManager(event) {
        console.log('handleAddExcludedAccountManager event:', event.detail);
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            console.log('Selected userId:', userId);
            
            // Check if user is already added
            if (!this.excludedAccountManagerPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.excludedAccountManagerPills = [...this.excludedAccountManagerPills, newPill];
                console.log('Added to excludedAccountManagerPills:', this.excludedAccountManagerPills);
                
                // Fetch the actual user name
                this.fetchAccountManagerName(userId, 'excluded');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        console.log('selectedRecords:', selectedRecords);
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                console.log('Processing user:', user);
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                console.log('userName:', userName, 'userId:', userId);
                
                if (userId && !this.excludedAccountManagerPills.find(pill => pill.id === userId)) {
                    this.excludedAccountManagerPills = [...this.excludedAccountManagerPills, {
                        id: userId,
                        name: userName
                    }];
                    console.log('Added to excludedAccountManagerPills:', this.excludedAccountManagerPills);
                }
            });
        }
        
        // Clear the record picker selection
        this.selectedExcludedAccountManagers = [];
        
        // Force clear the record picker component after a brief delay to ensure DOM update
        setTimeout(() => {
            const picker = this.template.querySelector('lightning-record-picker[data-id="excludedAccountManagerPicker"]');
            if (picker) {
                picker.clearSelection();
            }
        }, 100);
    }

    handleRemoveExcludedAccountManager(event) {
        const accountManagerId = event.currentTarget.dataset.id;
        console.log('Removing excluded account manager with ID:', accountManagerId);
        console.log('Current excluded account manager pills:', this.excludedAccountManagerPills);
        this.excludedAccountManagerPills = this.excludedAccountManagerPills.filter(pill => pill.id !== accountManagerId);
        console.log('After removal:', this.excludedAccountManagerPills);
    }

    // CSR handlers
    handleAddIncludedCSR(event) {
        console.log('handleAddIncludedCSR event:', event.detail);
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            console.log('Selected userId:', userId);
            
            // Check if user is already added
            if (!this.includedCSRPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.includedCSRPills = [...this.includedCSRPills, newPill];
                console.log('Added to includedCSRPills:', this.includedCSRPills);
                
                // Fetch the actual user name
                this.fetchCSRName(userId, 'included');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        console.log('selectedRecords:', selectedRecords);
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                console.log('Processing user:', user);
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                console.log('userName:', userName, 'userId:', userId);
                
                if (userId && !this.includedCSRPills.find(pill => pill.id === userId)) {
                    this.includedCSRPills = [...this.includedCSRPills, {
                        id: userId,
                        name: userName
                    }];
                    console.log('Added to includedCSRPills:', this.includedCSRPills);
                }
            });
        }
        
        // Clear the record picker selection
        this.selectedIncludedCSRs = [];
        
        // Force clear the record picker component after a brief delay to ensure DOM update
        setTimeout(() => {
            const picker = this.template.querySelector('lightning-record-picker[data-id="includedCSRPicker"]');
            if (picker) {
                picker.clearSelection();
            }
        }, 100);
    }

    handleRemoveIncludedCSR(event) {
        const csrId = event.currentTarget.dataset.id;
        console.log('Removing included CSR with ID:', csrId);
        console.log('Current included CSR pills:', this.includedCSRPills);
        this.includedCSRPills = this.includedCSRPills.filter(pill => pill.id !== csrId);
        console.log('After removal:', this.includedCSRPills);
    }

    handleAddExcludedCSR(event) {
        console.log('handleAddExcludedCSR event:', event.detail);
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            console.log('Selected userId:', userId);
            
            // Check if user is already added
            if (!this.excludedCSRPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.excludedCSRPills = [...this.excludedCSRPills, newPill];
                console.log('Added to excludedCSRPills:', this.excludedCSRPills);
                
                // Fetch the actual user name
                this.fetchCSRName(userId, 'excluded');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        console.log('selectedRecords:', selectedRecords);
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                console.log('Processing user:', user);
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                console.log('userName:', userName, 'userId:', userId);
                
                if (userId && !this.excludedCSRPills.find(pill => pill.id === userId)) {
                    this.excludedCSRPills = [...this.excludedCSRPills, {
                        id: userId,
                        name: userName
                    }];
                    console.log('Added to excludedCSRPills:', this.excludedCSRPills);
                }
            });
        }
        
        // Clear the record picker selection
        this.selectedExcludedCSRs = [];
        
        // Force clear the record picker component after a brief delay to ensure DOM update
        setTimeout(() => {
            const picker = this.template.querySelector('lightning-record-picker[data-id="excludedCSRPicker"]');
            if (picker) {
                picker.clearSelection();
            }
        }, 100);
    }

    handleRemoveExcludedCSR(event) {
        const csrId = event.currentTarget.dataset.id;
        console.log('Removing excluded CSR with ID:', csrId);
        console.log('Current excluded CSR pills:', this.excludedCSRPills);
        this.excludedCSRPills = this.excludedCSRPills.filter(pill => pill.id !== csrId);
        console.log('After removal:', this.excludedCSRPills);
    }



    // Fetch account manager name from User object
    async fetchAccountManagerName(userId, type) {
        try {
            console.log(`Fetching account manager name for ${userId}, type: ${type}`);
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            console.log('Fetched account manager name:', userName);
            
            if (userName && userName.trim() !== '') {
                // Update the pill with the actual name
                if (type === 'included') {
                    const pillIndex = this.includedAccountManagerPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedAccountManagerPills[pillIndex].name = userName;
                        this.includedAccountManagerPills = [...this.includedAccountManagerPills]; // Force re-render
                        console.log('Updated included account manager pill name:', this.includedAccountManagerPills[pillIndex]);
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedAccountManagerPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedAccountManagerPills[pillIndex].name = userName;
                        this.excludedAccountManagerPills = [...this.excludedAccountManagerPills]; // Force re-render
                        console.log('Updated excluded account manager pill name:', this.excludedAccountManagerPills[pillIndex]);
                    }
                }
            } else {
                console.log(`No userName returned for account manager ${userId} - setting fallback name`);
                // Set a fallback name if no name is returned
                const fallbackName = `User (${userId.substring(0, 8)}...)`;
                if (type === 'included') {
                    const pillIndex = this.includedAccountManagerPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedAccountManagerPills[pillIndex].name = fallbackName;
                        this.includedAccountManagerPills = [...this.includedAccountManagerPills];
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedAccountManagerPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedAccountManagerPills[pillIndex].name = fallbackName;
                        this.excludedAccountManagerPills = [...this.excludedAccountManagerPills];
                    }
                }
            }
        } catch (error) {
            console.error('Error fetching account manager name:', error);
            // Set a fallback name on error
            const fallbackName = `Error (${userId.substring(0, 8)}...)`;
            if (type === 'included') {
                const pillIndex = this.includedAccountManagerPills.findIndex(pill => pill.id === userId);
                if (pillIndex !== -1) {
                    this.includedAccountManagerPills[pillIndex].name = fallbackName;
                    this.includedAccountManagerPills = [...this.includedAccountManagerPills];
                }
            } else if (type === 'excluded') {
                const pillIndex = this.excludedAccountManagerPills.findIndex(pill => pill.id === userId);
                if (pillIndex !== -1) {
                    this.excludedAccountManagerPills[pillIndex].name = fallbackName;
                    this.excludedAccountManagerPills = [...this.excludedAccountManagerPills];
                }
            }
        }
    }

    // Fetch CSR name from User object
    async fetchCSRName(userId, type) {
        try {
            console.log(`Fetching CSR name for ${userId}, type: ${type}`);
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            console.log('Fetched CSR name:', userName);
            
            if (userName && userName.trim() !== '') {
                // Update the pill with the actual name
                if (type === 'included') {
                    const pillIndex = this.includedCSRPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedCSRPills[pillIndex].name = userName;
                        this.includedCSRPills = [...this.includedCSRPills]; // Force re-render
                        console.log('Updated included CSR pill name:', this.includedCSRPills[pillIndex]);
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedCSRPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedCSRPills[pillIndex].name = userName;
                        this.excludedCSRPills = [...this.excludedCSRPills]; // Force re-render
                        console.log('Updated excluded CSR pill name:', this.excludedCSRPills[pillIndex]);
                    }
                }
            } else {
                console.log(`No userName returned for CSR ${userId} - setting fallback name`);
                // Set a fallback name if no name is returned
                const fallbackName = `User (${userId.substring(0, 8)}...)`;
                if (type === 'included') {
                    const pillIndex = this.includedCSRPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedCSRPills[pillIndex].name = fallbackName;
                        this.includedCSRPills = [...this.includedCSRPills];
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedCSRPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedCSRPills[pillIndex].name = fallbackName;
                        this.excludedCSRPills = [...this.includedCSRPills];
                    }
                }
            }
        } catch (error) {
            console.error('Error fetching CSR name:', error);
            // Set a fallback name on error
            const fallbackName = `Error (${userId.substring(0, 8)}...)`;
            if (type === 'included') {
                const pillIndex = this.includedCSRPills.findIndex(pill => pill.id === userId);
                if (pillIndex !== -1) {
                    this.includedCSRPills[pillIndex].name = fallbackName;
                    this.includedCSRPills = [...this.includedCSRPills];
                }
            } else if (type === 'excluded') {
                const pillIndex = this.excludedCSRPills.findIndex(pill => pill.id === userId);
                if (pillIndex !== -1) {
                    this.excludedCSRPills[pillIndex].name = fallbackName;
                    this.excludedCSRPills = [...this.excludedCSRPills];
                }
            }
        }
    }

    // Show toast notification
    showToast(title, message, variant = 'info') {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }

    // Form validation
    validateForm() {
        // Clear previous errors
        this.fieldErrors = {
            lifecycleStage: '',
            executionTime: '',
            communicationTypes: '',
            emailTemplate: '',
            smsTemplate: '',
            taskSubject: ''
        };

        let hasErrors = false;
        const errorMessages = [];

        if (!this.lifecycleStage) {
            this.fieldErrors.lifecycleStage = 'Lifecycle Stage is required.';
            errorMessages.push('• Lifecycle Stage is required');
            hasErrors = true;
        }

        if (this.scheduleFrequency === 'Daily' && !this.executionTime) {
            this.fieldErrors.executionTime = 'Execution Time is required for Daily frequency.';
            errorMessages.push('• Execution Time is required for Daily frequency');
            hasErrors = true;
        }

        if (!this.enableEmail && !this.enableSMS && !this.enableTask) {
            this.fieldErrors.communicationTypes = 'At least one communication type must be enabled.';
            errorMessages.push('• At least one communication type must be enabled');
            hasErrors = true;
        }

        if (this.enableEmail && !this.emailTemplateId) {
            this.fieldErrors.emailTemplate = 'Email Template is required when Email is enabled.';
            errorMessages.push('• Email Template is required when Email is enabled');
            hasErrors = true;
        }

        if (this.enableSMS && !this.smsTemplate) {
            this.fieldErrors.smsTemplate = 'SMS Template is required when SMS is enabled.';
            errorMessages.push('• SMS Template is required when SMS is enabled');
            hasErrors = true;
        }

        if (this.enableTask && !this.taskSubject) {
            this.fieldErrors.taskSubject = 'Task Subject is required when Task is enabled.';
            errorMessages.push('• Task Subject is required when Task is enabled');
            hasErrors = true;
        }

        // Show toast with all errors if there are any
        if (hasErrors) {
            const errorTitle = 'Validation Errors';
            const errorMessage = 'Please fix the following issues:\n' + errorMessages.join('\n');
            this.showToast(errorTitle, errorMessage, 'error');
        }

        return hasErrors;
    }

    // Auto-generate automation name
    async computeAutomationName() {
        if (this.lifecycleStage && this.targetObject) {
            const objectLabel = this.targetObjectOptions.find(opt => opt.value === this.targetObject)?.label || 'Policy';
            let baseName = `${this.lifecycleStage} ${objectLabel} Communication`;
            
            // Add record name if we have a record ID
            if (this.recordId && this.recordName) {
                this.automationName = `${baseName} - ${this.recordName}`;
            } else {
                this.automationName = baseName;
            }
        }
    }

    // Removed automatic lifecycle-based condition prefilling
    // Users now manually build conditions using the condition builder

    // Save automation
    async handleSave() {
        const hasErrors = this.validateForm();
        if (hasErrors) {
            // Don't show toast, errors are now displayed inline
            return;
        }

        // Auto-validate condition if it exists and hasn't been validated yet
        if (this.whereClause && this.whereClause.trim() !== '') {
            if (!this.conditionValidationMessage || this.conditionValidationVariant !== 'success') {
                // Auto-validate the condition
                const validationResult = await this.autoValidateCondition();
                if (!validationResult.isValid) {
                    this.showToast('Validation Error', 'The condition is invalid. Please fix the condition before saving.', 'error');
                    return;
                }
            }
        }

        // Ensure automation name is set
        this.computeAutomationName();

        // Set saving state early for better UX
        this.isSaving = true;

        // Check for duplicates before saving (skip for edit mode to speed up)
        if (this.whereClause && this.whereClause.trim() !== '' && !this.isEditing) {
            try {
                // Add timeout to prevent long delays
                const duplicateCheckPromise = this.checkForDuplicates();
                const timeoutPromise = new Promise((_, reject) => 
                    setTimeout(() => reject(new Error('Duplicate check timeout')), 3000)
                );
                
                const duplicateCheck = await Promise.race([duplicateCheckPromise, timeoutPromise]);
                
                if (duplicateCheck.hasDuplicates) {
                    this.isSaving = false;
                    this.duplicateCheckResult = duplicateCheck;
                    this.showDuplicateWarning(duplicateCheck);
                    return;
                }
            } catch (error) {
                console.warn('Duplicate check failed or timed out, proceeding with save:', error);
                // Continue with save even if duplicate check fails
            }
        }
        try {
            // Build the final whereClause with record ID if available
            let finalWhereClause = this.whereClause;
            if (this.recordId) {
                if (finalWhereClause && finalWhereClause.trim() !== '') {
                    finalWhereClause = `Id = '${this.recordId}' AND ${finalWhereClause}`;
                } else {
                    finalWhereClause = `Id = '${this.recordId}'`;
                }
            }

            const automationData = {
                automationName: this.automationName,
                targetObject: this.targetObject,
                lifecycleStage: this.lifecycleStage,
                scheduleFrequency: this.scheduleFrequency,
                executionTime: this.executionTime,
                isActive: this.isActive,
                description: this.description,
                whereClause: finalWhereClause,

                enableEmail: this.enableEmail,
                emailTemplateId: this.emailTemplateId,
                emailSenderType: this.emailSenderType,
                emailRecipientType: this.emailRecipientType,
                emailContactField: this.emailContactField,
                enableSMS: this.enableSMS,
                smsTemplate: this.smsTemplate,
                smsRecipientType: this.smsRecipientType,
                smsPhoneField: this.smsPhoneField,
                smsCustomMessage: this.smsCustomMessage,
                enableTask: this.enableTask,
                taskSubject: this.taskSubject,
                taskType: this.taskType,
                taskPriority: this.taskPriority,
                taskAssigneeType: this.taskAssigneeType,
                taskAssigneeField: this.taskAssigneeField,
                taskDescription: this.taskDescription
            };

            let automationId;
            if (this.isEditing && this.editingAutomationId) {
                // Update existing automation
                automationId = await updateAutomation({ 
                    automationId: this.editingAutomationId, 
                    automationData: automationData 
                });
                this.showToast('Success', 'Automation updated successfully!', 'success');
            } else {
                // Create new automation (either new or cloned)
                automationId = await saveAutomation({ automationData });
                
                // Determine the appropriate message based on context
                let message;
                if (this.editingAutomationId && !this.isEditing) {
                    // This is a clone operation
                    message = 'Automation cloned successfully!';
                } else {
                    // This is a new automation
                    message = 'Automation created successfully!';
                }
                
                this.showToast('Success', message, 'success');
            }
            
            this.dispatchEvent(new CustomEvent('automationcreated', { detail: { automationId } }));
            this.handleCancel();
        } catch (error) {
            this.showToast('Error', error.body?.message || error.message || 'Failed to create automation.', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    // Check for duplicate automations
    async checkForDuplicates() {
        this.isCheckingDuplicates = true;
        try {
            console.log('Checking for duplicates...');
            const result = await checkDuplicateAutomation({
                targetObject: this.targetObject,
                whereClause: this.whereClause,
                lifecycleStage: this.lifecycleStage,
                enableEmail: this.enableEmail,
                enableSMS: this.enableSMS,
                enableTask: this.enableTask,
                excludeAutomationId: this.isEditing ? this.editingAutomationId : null,

            });
            console.log('Duplicate check completed:', result);
            return result;
        } catch (error) {
            console.error('Error checking for duplicates:', error);
            this.showToast('Error', 'Failed to check for duplicate automations.', 'error');
            return { hasDuplicates: false, duplicates: [], duplicateCount: 0 };
        } finally {
            this.isCheckingDuplicates = false;
        }
    }

    // Show duplicate warning with details
    showDuplicateWarning(duplicateCheck) {
        const duplicateCount = duplicateCheck.duplicateCount;
        const duplicates = duplicateCheck.duplicates;
        
        let message = `Found ${duplicateCount} existing automation${duplicateCount > 1 ? 's' : ''} with the same condition and communication types:\n\n`;
        
        duplicates.forEach((duplicate, index) => {
            message += `${index + 1}. ${duplicate.name} (${duplicate.lifecycleStage})\n`;
            message += `   Status: ${duplicate.isActive ? 'Active' : 'Inactive'}\n`;
            message += `   Communication Types: ${this.getCommunicationTypesText(duplicate)}\n`;
            message += `   Created: ${new Date(duplicate.createdDate).toLocaleDateString()}\n\n`;
        });
        
        message += 'Do you want to proceed with creating this automation anyway?';
        
        // Show confirmation dialog
        if (confirm(message)) {
            // User confirmed, proceed with saving
            this.proceedWithSave();
        }
    }

    // Helper method to get communication types text
    getCommunicationTypesText(duplicate) {
        const types = [];
        if (duplicate.hasEmail) types.push('Email');
        if (duplicate.hasSMS) types.push('SMS');
        if (duplicate.hasTask) types.push('Task');
        return types.length > 0 ? types.join(', ') : 'None';
    }

    // Proceed with saving after user confirms
    async proceedWithSave() {
        this.isSaving = true;
        try {
            // Build the final whereClause with record ID if available
            let finalWhereClause = this.whereClause;
            if (this.recordId) {
                if (finalWhereClause && finalWhereClause.trim() !== '') {
                    finalWhereClause = `Id = '${this.recordId}' AND ${finalWhereClause}`;
                } else {
                    finalWhereClause = `Id = '${this.recordId}'`;
                }
            }

            const automationData = {
                automationName: this.automationName,
                targetObject: this.targetObject,
                lifecycleStage: this.lifecycleStage,
                scheduleFrequency: this.scheduleFrequency,
                executionTime: this.executionTime,
                isActive: this.isActive,
                description: this.description,
                whereClause: finalWhereClause,

                enableEmail: this.enableEmail,
                emailTemplateId: this.emailTemplateId,
                emailSenderType: this.emailSenderType,
                emailRecipientType: this.emailRecipientType,
                emailContactField: this.emailContactField,
                enableSMS: this.enableSMS,
                smsTemplate: this.smsTemplate,
                smsRecipientType: this.smsRecipientType,
                smsPhoneField: this.smsPhoneField,
                smsCustomMessage: this.smsCustomMessage,
                enableTask: this.enableTask,
                taskSubject: this.taskSubject,
                taskType: this.taskType,
                taskPriority: this.taskPriority,
                taskAssigneeType: this.taskAssigneeType,
                taskAssigneeField: this.taskAssigneeField,
                taskDescription: this.taskDescription
            };

            const automationId = await saveAutomation({ automationData });
            this.showToast('Success', 'Automation created successfully!', 'success');
            this.dispatchEvent(new CustomEvent('automationcreated', { detail: { automationId } }));
            this.handleCancel();
        } catch (error) {
            this.showToast('Error', error.body?.message || error.message || 'Failed to create automation.', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    handleCancel() {
        // Start closing animation
        const modal = this.template.querySelector('.slds-modal');
        if (modal) {
            modal.classList.remove('slds-fade-in-open');
        }
        
        // Wait for animation to complete before closing
        setTimeout(() => {
            this.resetForm();
            this._hasLoadedForEditing = false; // Reset editing flag
            this.dispatchEvent(new CustomEvent('close'));
        }, 300); // Match the CSS transition duration
    }

    // Accordion toggle methods
    toggleBasicInfo() {
        this.accordionState.basicInfo = !this.accordionState.basicInfo;
        this.toggleAccordionSection('basicInfo');
    }



    toggleCommunicationTypes() {
        this.accordionState.communicationTypes = !this.accordionState.communicationTypes;
        this.toggleAccordionSection('communicationTypes');
    }

    toggleConditionBuilder() {
        this.accordionState.conditionBuilder = !this.accordionState.conditionBuilder;
        this.toggleAccordionSection('conditionBuilder');
    }

    toggleAccordionSection(sectionName) {
        const content = this.template.querySelector(`[data-section="${sectionName}"]`);
        const header = content?.previousElementSibling;
        
        if (content && header) {
            if (this.accordionState[sectionName]) {
                content.classList.remove('collapsed');
                header.classList.remove('collapsed');
            } else {
                content.classList.add('collapsed');
                header.classList.add('collapsed');
            }
        }
    }

    resetForm() {
        this.automationName = '';
        this.targetObject = 'VRNA__Policy__c';
        this.lifecycleStage = '';
        this.scheduleFrequency = 'Daily';
        this.executionTime = '';
        this.isActive = true;
        this.description = '';
        this.whereClause = '';
        this.conditionValidationMessage = '';
        this.conditionValidationVariant = '';
        this.duplicateCheckResult = null;
        this.recordName = '';
        this.enableEmail = false;
        this.enableSMS = false;
        this.enableTask = false;
        this.emailTemplateId = '';
        this.emailSenderType = 'NoReply';
        this.emailRecipientType = 'Primary Contact';
        this.emailContactField = '';
        this.smsTemplate = '';
        this.smsRecipientType = 'Primary Contact Mobile';
        this.smsPhoneField = '';
        this.smsCustomMessage = '';
        this.taskSubject = '';
        this.taskType = 'Call';
        this.taskPriority = 'Normal';
        this.taskAssigneeType = 'Record Owner';
        this.taskAssigneeField = '';
        this.taskDescription = '';

        this.conditionRows = [
            { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
        ];
        
        // Reset accordion state
        this.accordionState = {
            basicInfo: true,
            communicationTypes: true,
            conditionBuilder: true
        };
        
        // Reset editing flag
        this._hasLoadedForEditing = false;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    // Load email templates
    async loadEmailTemplates() {
        try {
            this.emailTemplates = await getEmailTemplates();
        } catch (error) {
            console.error('Error loading email templates:', error);
        }
    }

    // Load policy field options
    async loadPolicyFields() {
        try {
            this.policyFieldOptions = await getPolicyFieldOptions();
            
            // Update existing fields that should be user fields
            const userFieldConfigs = {
                'VRNA__Account_Manager__c': {
                    label: 'Account Manager',
                    dataType: 'Lookup',
                    inputType: 'multiselect',
                    isUserField: true,
                    lookupObject: 'User'
                },
                'VRNA__Primary_Producer__c': {
                    label: 'Primary Producer',
                    dataType: 'Lookup',
                    inputType: 'multiselect',
                    isUserField: true,
                    lookupObject: 'User'
                },
                'Customer_Service_Representative__c': {
                    label: 'CSR',
                    dataType: 'Lookup',
                    inputType: 'multiselect',
                    isUserField: true,
                    lookupObject: 'User'
                }
            };
            
            // Update existing fields that should be lookup fields (non-User)
            const lookupFieldConfigs = {
                'VRNA__Account__c': {
                    label: 'Account',
                    dataType: 'Lookup',
                    inputType: 'multiselect',
                    isLookup: true,
                    lookupObject: 'Account'
                }
            };
            
            // Update existing fields that should be picklist fields
            const picklistFieldConfigs = {
                'VRNA__Agency__c': {
                    label: 'Agency',
                    dataType: 'Picklist',
                    inputType: 'multiselect',
                    isPicklist: true
                }
            };
            
            // Update existing fields with user field configuration
            this.policyFieldOptions = this.policyFieldOptions.map(field => {
                const userConfig = userFieldConfigs[field.value];
                if (userConfig) {
                    return { ...field, ...userConfig };
                }
                return field;
            });
            
            // Update existing fields with lookup field configuration
            this.policyFieldOptions = this.policyFieldOptions.map(field => {
                const lookupConfig = lookupFieldConfigs[field.value];
                if (lookupConfig) {
                    return { ...field, ...lookupConfig };
                }
                return field;
            });
            
            // Update existing fields with picklist field configuration
            this.policyFieldOptions = this.policyFieldOptions.map(field => {
                const picklistConfig = picklistFieldConfigs[field.value];
                if (picklistConfig) {
                    return { ...field, ...picklistConfig };
                }
                return field;
            });
            
            // Add any missing user fields
            const existingFieldValues = this.policyFieldOptions.map(f => f.value);
            Object.entries(userFieldConfigs).forEach(([fieldValue, config]) => {
                if (!existingFieldValues.includes(fieldValue)) {
                    this.policyFieldOptions.push({
                        value: fieldValue,
                        ...config
                    });
                }
            });
            
            // Add any missing lookup fields
            Object.entries(lookupFieldConfigs).forEach(([fieldValue, config]) => {
                if (!existingFieldValues.includes(fieldValue)) {
                    this.policyFieldOptions.push({
                        value: fieldValue,
                        ...config
                    });
                }
            });
            
            // Add any missing picklist fields
            Object.entries(picklistFieldConfigs).forEach(([fieldValue, config]) => {
                if (!existingFieldValues.includes(fieldValue)) {
                    this.policyFieldOptions.push({
                        value: fieldValue,
                        ...config
                    });
                }
            });
        } catch (error) {
            console.error('Error loading policy fields:', error);
            this.showToast('Error', 'Failed to load field options. Please refresh the page and try again.', 'error');
        }
    }

    // Load record name
    async loadRecordName() {
        try {
            if (this.recordId && this.targetObject) {
                this.recordName = await getRecordName({
                    recordId: this.recordId,
                    targetObject: this.targetObject
                });
                
                // Update automation name with record name
                await this.computeAutomationName();
            }
        } catch (error) {
            console.error('Error loading record name:', error);
            this.recordName = '';
        }
    }

    // Load agent options
    async loadAgentOptions() {
        try {
            const agents = await getAgentOptions();
            this.agentOptions = agents;
        } catch (error) {
            console.error('Error loading agent options:', error);
            this.showToast('Error', 'Failed to load agent options. Please refresh the page and try again.', 'error');
        }
    }

    // Load agency options
    async loadAgencyOptions() {
        try {
            const agencies = await getAgencyOptions();
            this.agencyOptions = agencies;
        } catch (error) {
            console.error('Error loading agency options:', error);
            this.showToast('Error', 'Failed to load agency options. Please refresh the page and try again.', 'error');
        }
    }

    // Condition builder handlers
    addConditionRow(event) {
        // Prevent event from bubbling up to accordion header
        if (event) {
            event.stopPropagation();
        }
        
        const newRow = { 
            id: Date.now() + Math.floor(Math.random() * 1000), 
            field: '', 
            dataType: 'String', 
            inputType: 'text', 
            operator: '=', 
            value: '', 
            isBoolean: false, 
            isPicklist: false, 
            picklistValues: [],
            isDate: false,
            dynamicDays: '',
            showDynamicDays: false,
            isMultiSelect: false,
            isUserField: false,
            isLookup: false,
            lookupObject: null,
            selectedUsers: null,
            selectedLookupRecords: null,
            selectedPicklistValueIds: [],
            selectedPicklistValues: [],
            selectedPicklistValue: '',
            operatorOptions: this.getOperatorOptionsForField('String', false),
            logicalOperator: 'AND'
        };
        this.conditionRows = [...this.conditionRows, newRow];
    }

    removeConditionRow(event) {
        // Prevent event from bubbling up to accordion header
        event.stopPropagation();
        
        const rowId = event.detail.id;
        const copy = this.conditionRows.filter(r => String(r.id) !== String(rowId));
        this.conditionRows = copy.length > 0 ? copy : [{ 
            id: Date.now(), 
            field: '', 
            dataType: 'String', 
            inputType: 'text', 
            operator: '=', 
            value: '', 
            isBoolean: false, 
            isPicklist: false, 
            picklistValues: [],
            isDate: false,
            dynamicDays: '',
            showDynamicDays: false,
            isMultiSelect: false,
            isUserField: false,
            isLookup: false,
            lookupObject: null,
            selectedUsers: null,
            selectedLookupRecords: null,
            operatorOptions: this.getOperatorOptionsForField('String', false),
            logicalOperator: 'AND'
        }];
        this.syncConditionFromRows();
    }

    handleConditionFieldChange(event) {
        const rowId = event.detail.id;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        if (idx !== -1) {
            const selected = event.detail.value;
            copy[idx].field = selected;
            const fieldMeta = this.policyFieldOptions.find(f => f.value === selected);
            console.log('Field selection - Selected:', selected, 'FieldMeta:', fieldMeta);
            if (fieldMeta) {
                copy[idx].dataType = fieldMeta.dataType;
                copy[idx].inputType = fieldMeta.inputType;
                copy[idx].picklistValues = fieldMeta.picklistValues || [];
                copy[idx].isBoolean = fieldMeta.dataType === 'Boolean';
                copy[idx].isPicklist = fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type';
                copy[idx].isDate = fieldMeta.dataType === 'Date';
                copy[idx].isUserField = fieldMeta.isUserField || false;
                copy[idx].isLookup = fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference';
                copy[idx].lookupObject = fieldMeta.referenceTo || fieldMeta.lookupObject;
                
                // For user fields, ensure lookupObject is set to 'User'
                if (fieldMeta.isUserField) {
                    copy[idx].lookupObject = 'User';
                }
                // For user fields, enable multi-select based on current operator
                if (fieldMeta.isUserField) {
                    copy[idx].isMultiSelect = (copy[idx].operator === 'IN' || copy[idx].operator === 'NOT IN');
                } else if (fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference') {
                    // For lookup fields, enable multi-select based on current operator
                    copy[idx].isMultiSelect = (copy[idx].operator === 'IN' || copy[idx].operator === 'NOT IN');
                } else {
                    copy[idx].isMultiSelect = fieldMeta.isMultiSelect || false;
                }
                copy[idx].selectedUsers = fieldMeta.isUserField ? [] : null;
                copy[idx].selectedLookupRecords = (fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference') ? [] : null;
                copy[idx].selectedPicklistValueIds = [];
                copy[idx].selectedPicklistValues = [];
                copy[idx].selectedPicklistValue = '';
                copy[idx].operatorOptions = this.getOperatorOptionsForField(fieldMeta.dataType, copy[idx].isMultiSelect);
                console.log('Field change - Field:', fieldMeta.label, 'DataType:', fieldMeta.dataType, 'isMultiSelect:', copy[idx].isMultiSelect, 'isUserField:', copy[idx].isUserField, 'OperatorOptions:', copy[idx].operatorOptions);
                
                // Reset operator to the first available operator
                if (copy[idx].operatorOptions && copy[idx].operatorOptions.length > 0) {
                    copy[idx].operator = copy[idx].operatorOptions[0].value;
                }
                
                // Update isMultiSelect based on the reset operator
                if (fieldMeta.isUserField) {
                    copy[idx].isMultiSelect = (copy[idx].operator === 'IN' || copy[idx].operator === 'NOT IN');
                } else if (fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference') {
                    copy[idx].isMultiSelect = (copy[idx].operator === 'IN' || copy[idx].operator === 'NOT IN');
                } else if (copy[idx].isPicklist && !copy[idx].isUserField) {
                    copy[idx].isMultiSelect = (copy[idx].operator === 'IN' || copy[idx].operator === 'NOT IN');
                } else {
                    copy[idx].isMultiSelect = false;
                }
                // Reset value when field changes
                copy[idx].value = fieldMeta.dataType === 'Boolean' ? false : '';
                copy[idx].dynamicDays = '';
                copy[idx].showDynamicDays = false;
            } else {
                copy[idx].dataType = 'String';
                copy[idx].inputType = 'text';
                copy[idx].picklistValues = [];
                copy[idx].isBoolean = false;
                copy[idx].isPicklist = false;
                copy[idx].isDate = false;
                copy[idx].isMultiSelect = false;
                copy[idx].isUserField = false;
                copy[idx].isLookup = false;
                copy[idx].lookupObject = null;
                copy[idx].selectedUsers = null;
                copy[idx].selectedLookupRecords = null;
                copy[idx].selectedPicklistValueIds = [];
                copy[idx].selectedPicklistValues = [];
                copy[idx].selectedPicklistValue = '';
                copy[idx].operatorOptions = this.getOperatorOptionsForField('String', false);
                
                // Reset operator to the first available operator
                if (copy[idx].operatorOptions && copy[idx].operatorOptions.length > 0) {
                    copy[idx].operator = copy[idx].operatorOptions[0].value;
                }
                
                // Update isMultiSelect based on the reset operator (default to false for String fields)
                copy[idx].isMultiSelect = false;
                
                copy[idx].value = '';
                copy[idx].dynamicDays = '';
                copy[idx].showDynamicDays = false;
            }
        }
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleConditionOperatorChange(event) {
        const rowId = event.detail.id;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        if (idx !== -1) {
            const newOperator = event.detail.value;
            copy[idx].operator = newOperator;
            
            // For user fields, automatically enable/disable multi-select based on operator
            if (copy[idx].isUserField) {
                if (newOperator === 'IN' || newOperator === 'NOT IN') {
                    copy[idx].isMultiSelect = true;
                    copy[idx].selectedUsers = copy[idx].selectedUsers || [];
                    copy[idx].value = '';
                } else if (newOperator === '=' || newOperator === '!=') {
                    copy[idx].isMultiSelect = false;
                    // Keep only the first user for single-select
                    if (copy[idx].selectedUsers && copy[idx].selectedUsers.length > 1) {
                        copy[idx].selectedUsers = [copy[idx].selectedUsers[0]];
                    }
                    copy[idx].value = '';
                }
            }
            // For picklist fields (but not user fields), automatically enable multi-select when IN/NOT IN operators are selected
            else if (copy[idx].isPicklist && (newOperator === 'IN' || newOperator === 'NOT IN')) {
                copy[idx].isMultiSelect = true;
                copy[idx].selectedPicklistValueIds = [];
                copy[idx].selectedPicklistValues = [];
                copy[idx].selectedPicklistValue = '';
                copy[idx].value = '';
            } else if (copy[idx].isPicklist && (newOperator === '=' || newOperator === '!=')) {
                copy[idx].isMultiSelect = false;
                copy[idx].selectedPicklistValueIds = [];
                copy[idx].selectedPicklistValues = [];
                copy[idx].selectedPicklistValue = '';
                copy[idx].value = '';
            }
            // For lookup fields (but not user fields), automatically enable multi-select when IN/NOT IN operators are selected
            else if (copy[idx].isLookup && !copy[idx].isUserField && (newOperator === 'IN' || newOperator === 'NOT IN')) {
                copy[idx].isMultiSelect = true;
                copy[idx].selectedLookupRecords = copy[idx].selectedLookupRecords || [];
                copy[idx].value = '';
            } else if (copy[idx].isLookup && !copy[idx].isUserField && (newOperator === '=' || newOperator === '!=')) {
                copy[idx].isMultiSelect = false;
                // Keep only the first record for single-select
                if (copy[idx].selectedLookupRecords && copy[idx].selectedLookupRecords.length > 1) {
                    copy[idx].selectedLookupRecords = [copy[idx].selectedLookupRecords[0]];
                }
                copy[idx].value = '';
            }
        }
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleConditionValueChange(event) {
        const rowId = event.detail.id;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        if (idx !== -1) {
            // Handle checkbox values differently
            if (copy[idx].isBoolean) {
                copy[idx].value = event.detail.checked;
                console.log('Boolean field changed:', copy[idx].field, 'Value:', copy[idx].value, 'Type:', typeof copy[idx].value);
            } else {
                copy[idx].value = event.detail.value;
            }
        }
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleDateLiteralChange(event) {
        const rowId = event.detail.id;
        const selectedValue = event.detail.value;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            copy[idx].value = selectedValue;
            // Show dynamic days input only when TODAY is selected
            copy[idx].showDynamicDays = selectedValue === 'TODAY';
            // Clear dynamic days when not showing
            if (!copy[idx].showDynamicDays) {
                copy[idx].dynamicDays = '';
            }
        }
        
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleDynamicDaysChange(event) {
        const rowId = event.detail.id;
        const days = event.detail.value;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            copy[idx].dynamicDays = days;
            
            // Automatically apply the value when a valid number is entered
            if (days && !isNaN(days) && parseInt(days) > 0 && parseInt(days) <= 3650) {
                copy[idx].value = `TODAY_PLUS_${parseInt(days)}`;
            } else if (!days) {
                // Clear the value if no days entered
                copy[idx].value = 'TODAY';
            }
        }
        
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleLogicalOperatorChange(event) {
        const rowId = event.detail.id;
        const value = event.detail.value;
        const copy = [...this.conditionRows];
        const rowIndex = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (rowIndex !== -1) {
            copy[rowIndex].logicalOperator = value;
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }

    // Multi-select user field handlers
    handleAddUserToCondition(event) {
        const rowId = event.detail.id;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            console.log('handleAddUserToCondition event:', event.detail);
            
            // Handle the recordId structure
            if (event.detail.recordId) {
                const userId = event.detail.recordId;
                console.log('Selected userId:', userId);
                
                // Check if user is already added
                if (!copy[idx].selectedUsers.find(user => user.id === userId)) {
                    // Add the user immediately with temporary name
                    const newUser = {
                        id: userId,
                        name: `User ${userId.substring(0, 8)}...`
                    };
                    
                    // For single-select mode (= or !=), replace the existing user
                    if (!copy[idx].isMultiSelect) {
                        copy[idx].selectedUsers = [newUser];
                        console.log('Single-select mode: Replaced user with:', newUser);
                    } else {
                        // For multi-select mode (IN or NOT IN), add to the list
                        copy[idx].selectedUsers = [...copy[idx].selectedUsers, newUser];
                        console.log('Multi-select mode: Added user to list:', copy[idx].selectedUsers);
                    }
                    console.log('Added to selectedUsers:', copy[idx].selectedUsers);
                    
                    // Fetch the actual user name
                    this.fetchUserNameForCondition(userId, idx);
                } else {
                    console.log('User already exists in selection');
                }
            }
            
            // Also handle the value array if it exists
            const selectedRecords = event.detail.value || [];
            console.log('selectedRecords:', selectedRecords);
            
            if (selectedRecords.length > 0) {
                selectedRecords.forEach(user => {
                    console.log('Processing user:', user);
                    
                    // Try different ways to get the user name and ID
                    const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                    const userId = user.Id || user.value || user.recordId;
                    
                    console.log('userName:', userName, 'userId:', userId);
                    
                    if (userId && !copy[idx].selectedUsers.find(user => user.id === userId)) {
                        const newUser = {
                            id: userId,
                            name: userName
                        };
                        
                        // For single-select mode (= or !=), replace the existing user
                        if (!copy[idx].isMultiSelect) {
                            copy[idx].selectedUsers = [newUser];
                            console.log('Single-select mode: Replaced user with:', newUser);
                        } else {
                            // For multi-select mode (IN or NOT IN), add to the list
                            copy[idx].selectedUsers = [...copy[idx].selectedUsers, newUser];
                            console.log('Multi-select mode: Added user to list:', copy[idx].selectedUsers);
                        }
                        console.log('Added to selectedUsers:', copy[idx].selectedUsers);
                    } else {
                        console.log('User already exists in selection');
                    }
                });
            }
            
            // Update the condition value (keep empty for user fields - IDs are handled in backend)
            copy[idx].value = '';
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }

    handleRemoveUserFromCondition(event) {
        const rowId = event.detail.id;
        const userId = event.detail.userId;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            console.log('Removing user with ID:', userId);
            copy[idx].selectedUsers = copy[idx].selectedUsers.filter(user => user.id !== userId);
            copy[idx].value = '';
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }
    
    handleAddLookupRecordToCondition(event) {
        const rowId = event.detail.id;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            
            // Handle user fields differently
            if (copy[idx].isUserField) {
                this.handleAddUserToCondition(event);
                return;
            }
            
            // Handle the recordId structure
            if (event.detail.recordId) {
                const recordId = event.detail.recordId;
                console.log('Selected recordId:', recordId);
                
                // Ensure selectedLookupRecords is initialized
                if (!copy[idx].selectedLookupRecords) {
                    copy[idx].selectedLookupRecords = [];
                }
                
                // Check if record is already added
                if (!copy[idx].selectedLookupRecords.find(record => record.id === recordId)) {
                    // Add the record immediately with temporary name
                    const newRecord = {
                        id: recordId,
                        name: `Record ${recordId.substring(0, 8)}...`
                    };
                    
                    // For single-select mode (= or !=), replace the existing record
                    if (!copy[idx].isMultiSelect) {
                        copy[idx].selectedLookupRecords = [newRecord];
                        console.log('Single-select mode: Replaced record with:', newRecord);
                    } else {
                        copy[idx].selectedLookupRecords = [...copy[idx].selectedLookupRecords, newRecord];
                        console.log('Multi-select mode: Added record:', newRecord);
                    }
                    
                    // Update the condition value
                    copy[idx].value = copy[idx].selectedLookupRecords.map(record => record.id).join(';');
                    
                    this.conditionRows = copy;
                    this.syncConditionFromRows();
                    
                    // Fetch the actual record name asynchronously
                    this.fetchLookupRecordNameForCondition(recordId, idx);
                }
            }
            
            // Also handle the value array if it exists
            const selectedRecords = event.detail.value || [];
            console.log('selectedRecords:', selectedRecords);
            
            // Ensure selectedLookupRecords is initialized
            if (!copy[idx].selectedLookupRecords) {
                copy[idx].selectedLookupRecords = [];
            }
            
            if (selectedRecords.length > 0) {
                // For single-select mode, only process the first record
                const recordsToProcess = copy[idx].isMultiSelect ? selectedRecords : [selectedRecords[0]];
                
                recordsToProcess.forEach(record => {
                    console.log('Processing record:', record);
                    
                    // Try different ways to get the record name and ID
                    const recordName = record.fields?.Name?.value || record.Name || record.label || record.displayValue || 'Unknown Record';
                    const recordId = record.Id || record.value || record.recordId;
                    
                    console.log('recordName:', recordName, 'recordId:', recordId);
                    
                    if (recordId && !copy[idx].selectedLookupRecords.find(record => record.id === recordId)) {
                        const newRecord = {
                            id: recordId,
                            name: recordName
                        };
                        
                        // For single-select mode (= or !=), replace the existing record
                        if (!copy[idx].isMultiSelect) {
                            copy[idx].selectedLookupRecords = [newRecord];
                            console.log('Single-select mode: Replaced record with:', newRecord);
                        } else {
                            // For multi-select mode (IN or NOT IN), add to the list
                            copy[idx].selectedLookupRecords = [...copy[idx].selectedLookupRecords, newRecord];
                            console.log('Multi-select mode: Added record to list:', copy[idx].selectedLookupRecords);
                        }
                        console.log('Added to selectedLookupRecords:', copy[idx].selectedLookupRecords);
                    } else {
                        console.log('Record already exists in selection');
                    }
                });
            }
            
            // Update the condition value
            copy[idx].value = copy[idx].selectedLookupRecords.map(record => record.id).join(';');
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }
    
    handleRemoveLookupRecordFromCondition(event) {
        const rowId = event.detail.id;
        const recordId = event.detail.recordId;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            console.log('Removing lookup record with ID:', recordId);
            copy[idx].selectedLookupRecords = copy[idx].selectedLookupRecords.filter(record => record.id !== recordId);
            copy[idx].value = '';
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }

    // Fetch user name for condition rows
    async fetchUserNameForCondition(userId, rowIndex) {
        try {
            console.log(`Fetching user name for ${userId} in condition row ${rowIndex}`);
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            console.log('Fetched userName:', userName);
            
            if (userName && userName.trim() !== '') {
                // Update the user with the actual name
                const copy = [...this.conditionRows];
                const userIndex = copy[rowIndex].selectedUsers.findIndex(user => user.id === userId);
                if (userIndex !== -1) {
                    copy[rowIndex].selectedUsers[userIndex].name = userName;
                    this.conditionRows = copy;
                }
            } else {
                console.log(`No userName returned for userId ${userId} - keeping fallback name`);
            }
        } catch (error) {
            console.error('Error fetching user name for condition:', error);
        }
    }
    
    // Fetch lookup record name for condition rows
    async fetchLookupRecordNameForCondition(recordId, rowIndex) {
        try {
            console.log(`Fetching lookup record name for ${recordId} in condition row ${rowIndex}`);
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Get the lookup object from the condition row
            const lookupObject = this.conditionRows[rowIndex].lookupObject;
            if (!lookupObject) {
                console.error('No lookup object found for condition row');
                return;
            }
            
            // Use the existing getRecordName method
            const recordName = await getRecordName({ recordId: recordId, targetObject: lookupObject });
            console.log('Fetched recordName:', recordName);
            
            if (recordName && recordName.trim() !== '') {
                // Update the record with the actual name
                const copy = [...this.conditionRows];
                const recordIndex = copy[rowIndex].selectedLookupRecords.findIndex(record => record.id === recordId);
                if (recordIndex !== -1) {
                    copy[rowIndex].selectedLookupRecords[recordIndex].name = recordName;
                    this.conditionRows = copy;
                }
            } else {
                console.log(`No recordName returned for recordId ${recordId} - keeping fallback name`);
            }
        } catch (error) {
            console.error('Error fetching lookup record name for condition:', error);
        }
    }

    // Handle adding picklist value to condition
    handleAddPicklistValueToCondition(event) {
        const rowId = event.detail.id;
        const selectedValue = event.detail.value;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1 && selectedValue) {
            console.log('handleAddPicklistValueToCondition event:', event.detail);
            
            // Find the picklist option
            const option = copy[idx].picklistValues.find(opt => opt.value === selectedValue);
            
            if (option && !copy[idx].selectedPicklistValues.find(pv => pv.value === selectedValue)) {
                // Add the picklist value
                const newPicklistValue = {
                    value: selectedValue,
                    label: option.label
                };
                
                copy[idx].selectedPicklistValues = [...copy[idx].selectedPicklistValues, newPicklistValue];
                copy[idx].selectedPicklistValueIds = copy[idx].selectedPicklistValues.map(pv => pv.value);
                
                // Update the condition value
                copy[idx].value = copy[idx].selectedPicklistValues.map(pv => `'${pv.value}'`).join(',');
                
                this.conditionRows = copy;
                this.syncConditionFromRows();
            }
            
            // Clear the combobox selection
            copy[idx].selectedPicklistValue = '';
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }

    // Handle removing picklist value from condition
    handleRemovePicklistValueFromCondition(event) {
        const rowId = event.detail.id;
        const picklistValue = event.detail.picklistValue;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (idx !== -1) {
            console.log('Removing picklist value:', picklistValue);
            
            // Remove from selected values
            copy[idx].selectedPicklistValueIds = copy[idx].selectedPicklistValueIds.filter(v => v !== picklistValue);
            copy[idx].selectedPicklistValues = copy[idx].selectedPicklistValues.filter(pv => pv.value !== picklistValue);
            
            // Update the condition value
            copy[idx].value = copy[idx].selectedPicklistValues.map(pv => `'${pv.value}'`).join(',');
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }



    get operatorOptions() {
        return [
            { label: '=', value: '=' },
            { label: '!=', value: '!=' },
            { label: 'IN', value: 'IN' },
            { label: 'NOT IN', value: 'NOT IN' },
            { label: 'LIKE', value: 'LIKE' },
            { label: 'NOT LIKE', value: 'NOT LIKE' },
            { label: '>', value: '>' },
            { label: '<', value: '<' },
            { label: '>=', value: '>=' },
            { label: '<=', value: '<=' }
        ];
    }

    // Get operator options based on field type
    getOperatorOptionsForField(fieldType, isMultiSelect) {
        // For lookup fields, always include = and != regardless of multi-select
        if (fieldType === 'Lookup') {
            return [
                { label: '=', value: '=' },
                { label: '!=', value: '!=' },
                { label: 'IN', value: 'IN' },
                { label: 'NOT IN', value: 'NOT IN' }
            ];
        }
        
        if (isMultiSelect) {
            return [
                { label: 'IN', value: 'IN' },
                { label: 'NOT IN', value: 'NOT IN' }
            ];
        }
        
        switch (fieldType) {
            case 'Boolean':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' }
                ];
            case 'Date':
            case 'DateTime':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' },
                    { label: '>', value: '>' },
                    { label: '<', value: '<' },
                    { label: '>=', value: '>=' },
                    { label: '<=', value: '<=' }
                ];
            case 'Number':
            case 'Currency':
            case 'Double':
            case 'Integer':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' },
                    { label: '>', value: '>' },
                    { label: '<', value: '<' },
                    { label: '>=', value: '>=' },
                    { label: '<=', value: '<=' }
                ];
            case 'Lookup':
            case 'Picklist':
            case 'Record Type':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' },
                    { label: 'IN', value: 'IN' },
                    { label: 'NOT IN', value: 'NOT IN' }
                ];
            default:
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' },
                    { label: 'LIKE', value: 'LIKE' },
                    { label: 'NOT LIKE', value: 'NOT LIKE' }
                ];
        }
    }

    get dateLiteralOptions() {
        return [
            { label: 'Today', value: 'TODAY' },
            { label: 'Yesterday', value: 'YESTERDAY' },
            { label: 'Tomorrow', value: 'TOMORROW' },
            { label: 'Last Week', value: 'LAST_WEEK' },
            { label: 'This Week', value: 'THIS_WEEK' },
            { label: 'Next Week', value: 'NEXT_WEEK' },
            { label: 'Last Month', value: 'LAST_MONTH' },
            { label: 'This Month', value: 'THIS_MONTH' },
            { label: 'Next Month', value: 'NEXT_MONTH' },
            { label: 'Last 90 Days', value: 'LAST_90_DAYS' },
            { label: 'Next 90 Days', value: 'NEXT_90_DAYS' },
            { label: 'Last 7 Days', value: 'N_DAYS_AGO:7' },
            { label: 'Last 30 Days', value: 'N_DAYS_AGO:30' },
            { label: 'Last 60 Days', value: 'N_DAYS_AGO:60' },
            { label: 'Last 1 Week', value: 'N_WEEKS_AGO:1' },
            { label: 'Last 2 Weeks', value: 'N_WEEKS_AGO:2' },
            { label: 'Last 1 Month', value: 'N_MONTHS_AGO:1' },
            { label: 'Last 3 Months', value: 'N_MONTHS_AGO:3' },
            { label: 'Last 6 Months', value: 'N_MONTHS_AGO:6' },
            { label: 'Last 1 Quarter', value: 'N_QUARTERS_AGO:1' },
            { label: 'Last 2 Quarters', value: 'N_QUARTERS_AGO:2' },
            { label: 'Last 1 Year', value: 'N_YEARS_AGO:1' },
            { label: 'Last 2 Years', value: 'N_YEARS_AGO:2' },
            { label: 'This Quarter', value: 'THIS_QUARTER' },
            { label: 'Last Quarter', value: 'LAST_QUARTER' },
            { label: 'Next Quarter', value: 'NEXT_QUARTER' },
            { label: 'This Year', value: 'THIS_YEAR' },
            { label: 'Last Year', value: 'LAST_YEAR' },
            { label: 'Next Year', value: 'NEXT_YEAR' },
            { label: 'This Fiscal Quarter', value: 'THIS_FISCAL_QUARTER' },
            { label: 'Last Fiscal Quarter', value: 'LAST_FISCAL_QUARTER' },
            { label: 'Next Fiscal Quarter', value: 'NEXT_FISCAL_QUARTER' },
            { label: 'This Fiscal Year', value: 'THIS_FISCAL_YEAR' },
            { label: 'Last Fiscal Year', value: 'LAST_FISCAL_YEAR' },
            { label: 'Next Fiscal Year', value: 'NEXT_FISCAL_YEAR' }
        ];
    }

    get logicalOperatorOptions() {
        return [
            { label: 'AND', value: 'AND' },
            { label: 'OR', value: 'OR' }
        ];
    }

    isDateLiteral(value) {
        if (!value) return false;
        
        const dateLiterals = [
            'TODAY', 'YESTERDAY', 'TOMORROW',
            'LAST_WEEK', 'THIS_WEEK', 'NEXT_WEEK',
            'LAST_MONTH', 'THIS_MONTH', 'NEXT_MONTH',
            'LAST_90_DAYS', 'NEXT_90_DAYS',
            'THIS_QUARTER', 'LAST_QUARTER', 'NEXT_QUARTER',
            'THIS_YEAR', 'LAST_YEAR', 'NEXT_YEAR',
            'THIS_FISCAL_QUARTER', 'LAST_FISCAL_QUARTER', 'NEXT_FISCAL_QUARTER',
            'THIS_FISCAL_YEAR', 'LAST_FISCAL_YEAR', 'NEXT_FISCAL_YEAR'
        ];
        
        // Check for exact matches
        if (dateLiterals.includes(value)) return true;
        
        // Check for N_DAYS_AGO:n, N_WEEKS_AGO:n, etc. (only "AGO" patterns are valid)
        const patterns = [
            /^N_DAYS_AGO:\d+$/,
            /^N_WEEKS_AGO:\d+$/,
            /^N_MONTHS_AGO:\d+$/,
            /^N_QUARTERS_AGO:\d+$/,
            /^N_YEARS_AGO:\d+$/
        ];
        
        return patterns.some(pattern => pattern.test(value));
    }

    // Build the whereClause from rows with logical operators between rows
    syncConditionFromRows() {
        const parts = [];
        
        for (let i = 0; i < this.conditionRows.length; i++) {
            const row = this.conditionRows[i];
            if (!row.field || !row.operator) continue;
            
            const op = row.operator;
            let rawVal = (row.value ?? '').toString().trim();
            // Quote string-like values for SOQL
            const selectedField = this.policyFieldOptions.find(f => f.value === row.field);
            const typeLabel = row.dataType || (selectedField ? selectedField.dataType : 'String');
            const needsQuotes = (typeLabel === 'String' || typeLabel === 'Picklist' || typeLabel === 'Record Type' || typeLabel === 'Email' || typeLabel === 'Phone');

            let valForSoql = rawVal;
            
            // Handle user fields
            if (row.isUserField) {
                if (op === 'IN' || op === 'NOT IN') {
                    if (row.selectedUsers && row.selectedUsers.length > 0) {
                        // Format user IDs for IN/NOT IN operators
                        const userIds = row.selectedUsers.map(user => `'${user.id}'`).join(',');
                        valForSoql = `(${userIds})`;
                    } else {
                        // Empty selection - for IN, this means no records match
                        // For NOT IN, this means all records match
                        if (op === 'IN') {
                            valForSoql = "('')"; // No records will match
                        } else {
                            valForSoql = "('')"; // All records will match (NOT IN empty set)
                        }
                    }
                } else if (op === '=' || op === '!=') {
                    if (row.selectedUsers && row.selectedUsers.length > 0) {
                        // Use the first user for single-select operators
                        valForSoql = `'${row.selectedUsers[0].id}'`;
                    } else {
                        valForSoql = "''"; // Empty string for no selection
                    }
                }
            } else if (row.isPicklist && (op === 'IN' || op === 'NOT IN')) {
                if (row.selectedPicklistValues && row.selectedPicklistValues.length > 0) {
                    // Format picklist values for IN/NOT IN operators
                    const picklistValues = row.selectedPicklistValues.map(pv => `'${pv.value}'`).join(',');
                    valForSoql = `(${picklistValues})`;
                } else {
                    // Empty selection - for IN, this means no records match
                    // For NOT IN, this means all records match
                    if (op === 'IN') {
                        valForSoql = "('')"; // No records will match
                    } else {
                        valForSoql = "('')"; // All records will match (NOT IN empty set)
                    }
                }
            } else if (row.isLookup && (op === 'IN' || op === 'NOT IN')) {
                if (row.selectedLookupRecords && row.selectedLookupRecords.length > 0) {
                    // Format lookup record IDs for IN/NOT IN operators
                    const recordIds = row.selectedLookupRecords.map(record => `'${record.id}'`).join(',');
                    valForSoql = `(${recordIds})`;
                } else {
                    // Empty selection - for IN, this means no records match
                    // For NOT IN, this means all records match
                    if (op === 'IN') {
                        valForSoql = "('')"; // No records will match
                    } else {
                        valForSoql = "('')"; // All records will match (NOT IN empty set)
                    }
                }
            } else if ((typeLabel === 'Lookup' || typeLabel === 'Picklist' || typeLabel === 'Record Type') && (op === 'IN' || op === 'NOT IN')) {
                if (rawVal && rawVal.trim() !== '') {
                    // For lookup/picklist fields, the value should be comma-separated quoted values
                    // If it's not already formatted as a list, treat it as a single value
                    if (rawVal.includes(',')) {
                        valForSoql = `(${rawVal})`;
                    } else {
                        valForSoql = `('${rawVal}')`;
                    }
                } else {
                    // Empty selection - for IN, this means no records match
                    // For NOT IN, this means all records match
                    if (op === 'IN') {
                        valForSoql = "('')"; // No records will match
                    } else {
                        valForSoql = "('')"; // All records will match (NOT IN empty set)
                    }
                }
            } else if (op === 'LIKE' || op === 'NOT LIKE') {
                if (needsQuotes) {
                    if (!valForSoql.includes('%')) {
                        valForSoql = `%${valForSoql}%`;
                    }
                    valForSoql = `'${valForSoql}'`;
                }
            } else if (typeLabel === 'DateTime') {
                // Expect input as YYYY-MM-DDTHH:mm; append seconds and Z
                if (valForSoql && /\d{4}-\d{2}-\d{2}T\d{2}:\d{2}/.test(valForSoql)) {
                    valForSoql = `${valForSoql}:00Z`;
                }
                valForSoql = `'${valForSoql}'`;
            } else if (typeLabel === 'Date') {
                // Handle date values - could be YYYY-MM-DD or dynamic expressions
                if (valForSoql && /\d{4}-\d{2}-\d{2}/.test(valForSoql)) {
                    // Static date - keep unquoted
                    valForSoql = valForSoql;
                } else if (valForSoql && this.isDateLiteral(valForSoql)) {
                    // Keep dynamic expressions as-is for runtime calculation
                    // The Apex controller will handle the dynamic date calculation when the automation runs
                    valForSoql = valForSoql;
                }
            } else if (needsQuotes) {
                valForSoql = `'${valForSoql}'`;
            } else if (typeLabel === 'Boolean' || typeLabel === 'Checkbox') {
                // Handle boolean values properly
                // Convert to string and normalize
                const boolValue = String(valForSoql).toLowerCase();
                valForSoql = (boolValue === 'true' || boolValue === '1' || boolValue === 'yes') ? 'true' : 'false';
            }
            // Number fields don't need quotes

            parts.push(`${row.field} ${op} ${valForSoql}`);
            
            // Add logical operator if there's a next row and current row has a logical operator
            if (i < this.conditionRows.length - 1 && row.logicalOperator) {
                const nextRow = this.conditionRows[i + 1];
                if (nextRow.field && nextRow.operator) {
                    parts.push(row.logicalOperator);
                }
            }
        }
        this.whereClause = parts.join(' ');
    }

    // Lifecycle methods
    async connectedCallback() {
        this.userTimezone = Intl.DateTimeFormat().resolvedOptions().timeZone;
        
        await Promise.all([
            this.loadEmailTemplates(),
            this.loadPolicyFields(),
            this.loadAgentOptions(),
            this.loadAgencyOptions()
        ]);
        
        // Load record name if recordId is provided
        if (this.recordId) {
            await this.loadRecordName();
        }
    }

    // Watch for modal visibility changes
    renderedCallback() {
        if (this.showModal) {
            // Load record name if we have a recordId
            if (this.recordId && !this.recordName) {
                this.loadRecordName();
            } else {
                this.computeAutomationName();
            }
            
            // Configure lifecycle settings if lifecycle stage is already set
            // Removed automatic condition prefilling based on lifecycle stage
            // if (this.lifecycleStage) {
            //     this.configureLifecycleSettings();
            // }
            
            // Add attribute to prevent body scroll and trigger animations
            this.template.host.setAttribute('data-modal-open', 'true');
            
            // Force a reflow to ensure animations work
            setTimeout(() => {
                const modal = this.template.querySelector('.slds-modal');
                if (modal) {
                    modal.classList.add('slds-fade-in-open');
                }
            }, 10);
            
            // Initialize accordion state when modal opens
            this.initializeAccordionState();
        } else {
            // Remove attribute to restore body scroll
            this.template.host.removeAttribute('data-modal-open');
        }
    }

    // Initialize accordion state
    initializeAccordionState() {
        // Ensure all sections are expanded by default
        this.accordionState = {
            basicInfo: true,
            agentFiltering: true,
            communicationTypes: true,
            conditionBuilder: true
        };
        
        // Remove any collapsed classes that might be present
        setTimeout(() => {
            const accordionContents = this.template.querySelectorAll('.accordion-content');
            const accordionHeaders = this.template.querySelectorAll('.accordion-header');
            
            accordionContents.forEach(content => {
                content.classList.remove('collapsed');
            });
            
            accordionHeaders.forEach(header => {
                header.classList.remove('collapsed');
            });
        }, 50);
    }

    calculateDateFromToday(daysToAdd) {
        const today = new Date();
        const futureDate = new Date(today);
        futureDate.setDate(today.getDate() + daysToAdd);
        
        // Format as YYYY-MM-DD for SOQL
        const year = futureDate.getFullYear();
        const month = String(futureDate.getMonth() + 1).padStart(2, '0');
        const day = String(futureDate.getDate()).padStart(2, '0');
        
        return `${year}-${month}-${day}`;
    }
}
