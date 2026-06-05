import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import userId from '@salesforce/user/Id';

// Core operations
import saveAutomation from '@salesforce/apex/RI_CommAutomationCoreController.saveAutomation';
import updateAutomation from '@salesforce/apex/RI_CommAutomationCoreController.updateAutomation';
import loadAutomation from '@salesforce/apex/RI_CommAutomationCoreController.loadAutomation';

// Options operations
import getEmailTemplatesByLifecycle from '@salesforce/apex/RI_CommAutomationOptionsController.getEmailTemplatesByLifecycle';
import getSMSTemplates from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplates';
import getSMSTemplatePreviewWithRecipient from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplatePreviewWithRecipient';
import getFieldOptions from '@salesforce/apex/RI_CommAutomationOptionsController.getFieldOptions';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
import getSampleRecordIdForCondition from '@salesforce/apex/RI_CommAutomationDashboardController.getSampleRecordIdForCondition';
import getQueueOptions from '@salesforce/apex/RI_CommAutomationLoadHelper.getQueueOptions';
import getTaskRecordTypeOptions from '@salesforce/apex/RI_CommAutomationTaskHelper.getTaskRecordTypeOptions';

// Validation operations
import validateCondition from '@salesforce/apex/RI_CommAutomationValidationController.validateCondition';
import checkDuplicateAutomation from '@salesforce/apex/RI_CommAutomationValidationController.checkDuplicateAutomation';
import validateEmailTemplate from '@salesforce/apex/RI_TemplateValidationHelper.validateEmailTemplate';
import validateSMSTemplate from '@salesforce/apex/RI_TemplateValidationHelper.validateSMSTemplate';
import filterCompatibleEmailTemplates from '@salesforce/apex/RI_TemplateFilterUtil.filterCompatibleEmailTemplates';

// Dashboard operations
import getRecordName from '@salesforce/apex/RI_CommAutomationDashboardController.getRecordName';

// User permissions
import getUserRolePermissions from '@salesforce/apex/RI_CommAutomationUserPermissions.getUserRolePermissions';

// Import field references
import LIFECYCLE_STAGE_FIELD from '@salesforce/schema/Communication_Automation__c.Lifecycle_Stage__c';
import PERIOD_FIELD from '@salesforce/schema/Communication_Automation__c.Period__c';
import SUB_MENU_FIELD from '@salesforce/schema/Communication_Automation__c.Sub_Menu__c';
import TARGET_OBJECT_FIELD from '@salesforce/schema/Communication_Automation__c.Target_Object__c';
import SCHEDULE_FREQUENCY_FIELD from '@salesforce/schema/Communication_Automation__c.Schedule_Frequency__c';
import SENDER_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Sender_Type__c';
import RECIPIENT_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Recipient_Type__c';
import SMS_RECIPIENT_TYPE_FIELD from '@salesforce/schema/SMS_Automation__c.Recipient_Type__c';
import TASK_PRIORITY_FIELD from '@salesforce/schema/Task_Automation__c.Task_Priority__c';
import TASK_TYPE_FIELD from '@salesforce/schema/Task.Type';
import ASSIGNEE_TYPE_FIELD from '@salesforce/schema/Task_Automation__c.Assignee_Type__c';

export default class RI_AddAutomationModal extends LightningElement {
    @api showModal = false;
    @api recordId;
    @api isEditing = false;
    @api isViewMode = false;
    @api editingAutomationId = null;
    @api defaultLifecycleStage = '';
    @api defaultPeriod = '';
    @api defaultSubMenu = '';
    @api defaultCommunicationType = '';
    @api defaultTargetObject = '';
    
    // Track if we've loaded filtered templates
    _hasLoadedFilteredTemplates = false;
    _hasSetDefaults = false;
    
    // Main automation fields
    @track automationName = '';
    @track targetObject = 'VRNA__Policy__c';
    @track lifecycleStage = '';
    @track period = '';
    @track subMenu = '';
    @track scheduleFrequency = 'Daily';
    @track executionTime = '';
    @track isActive = true;
    @track description = '';
    @track ownerId = userId; // Default to current user
    @track automationType = 'Custom'; // Default to Custom
    @track targetAgencies = ''; // Comma-separated agency names
    @track targetProducers = ''; // Comma-separated producer IDs
    @track whereClause = '';
    @track conditionValidationMessage = '';
    @track conditionValidationVariant = '';
    @track isValidatingCondition = false;
    @track policyFieldOptions = [];
    @track showConditionBuilderModal = false;
    @track isLoadingAutomationData = false;
    @track showTemplatePreviewModal = false;
    @track selectedTemplatePreview = null;
    @track previewType = 'email'; // 'email' or 'sms'
    @track showTemplateBuilderModal = false;
    @track templateBuilderRecipientType = 'Primary Contact';
    @track templateBuilderTargetObjectType = 'VRNA__Policy__c';
    @track isAdmin = false;
    @track conditionRows = [
        { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dateLiteralValue: '', dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, operatorOptions: [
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
    @track emailSenderType = 'DoNotReply';
    @track emailRecipientType = 'Primary Contact';
    @track emailContactField = '';
    @track emailTemplateWarning = '';
    
    // SMS configuration
    @track smsTemplate = '';
    @track smsRecipientType = '';
    @track smsCustomMessage = '';
    @track smsTemplateWarning = '';
    
    // Task configuration
    @track taskSubject = '';
    @track taskType = 'Call';
    @track taskPriority = 'Normal';
    @track taskAssigneeType = 'Record Owner';
    @track taskAssigneeQueue = '';
    @track taskDescription = '';
    @track taskDueDateValue = '';
    @track taskDueDateLiteral = '';
    @track taskDynamicDays = '';
    @track taskRecordType = '';
    
    // UI state
    @track isSaving = false;
    @track emailTemplates = [];
    @track filteredEmailTemplates = [];
    @track smsTemplates = [];
    @track isCheckingDuplicates = false;
    @track duplicateCheckResult = null;
    @track recordName = '';
    @track taskRecordTypeOptions = [];
    @track showSmsTemplateBuilderModal = false;
    @track smsTemplateBuilderRecipientType = 'Account';
    @track smsTemplateBuilderTargetObjectType = 'VRNA__Policy__c';

    // Records modal state
    @track showRecordsModal = false;
    @track recordsModalAutomationName = '';
    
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

    @track showBackToPermission = false;
    @track permissionSectionVisible = true;

    // Modal title based on mode
    get modalTitle() {
        if (this.isViewMode) {
            return 'View Automation';
        }
        if (this.isEditing) {
            return 'Edit Automation';
        }
        if (this.editingAutomationId) {
            return 'Clone Automation';
        }
        return 'Add New Automation';
    }
    
    get showOwnerField() {
        // If cloning (editingAutomationId is set but not editing), always show owner field
        const isCloning = this.editingAutomationId && !this.isEditing;
        // Otherwise, show only when not opened from lifecycle view (defaultLifecycleStage is empty)
        const shouldShow = isCloning || !this.defaultLifecycleStage;
        return shouldShow;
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
    // Note: This functionality is now handled in the main renderedCallback method

    // Wire services for picklist values
    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: LIFECYCLE_STAGE_FIELD })
    lifecycleStagePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: PERIOD_FIELD })
    periodPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SUB_MENU_FIELD })
    subMenuPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: TARGET_OBJECT_FIELD })
    targetObjectPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SCHEDULE_FREQUENCY_FIELD })
    scheduleFrequencyPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SENDER_TYPE_FIELD })
    senderTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: RECIPIENT_TYPE_FIELD })
    recipientTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SMS_RECIPIENT_TYPE_FIELD })
    smsRecipientTypePicklistValues;

    taskTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: TASK_PRIORITY_FIELD })
    taskPriorityPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: ASSIGNEE_TYPE_FIELD })
    assigneeTypePicklistValues;

    @wire(getQueueOptions)
    wiredQueueOptions;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: TASK_TYPE_FIELD })
    taskTypePicklistValues;

    // Alternative approach: Add a method that can be called from parent
    @api
    loadAutomationData() {
        if (this.isEditing && this.editingAutomationId) {
            this.loadAutomationForEditing();
        }
    }

    // Load automation data for cloning (similar to editing but modifies the data)
    @api
    loadAutomationDataForCloning() {
        if (this.editingAutomationId) {
            this.loadAutomationForCloning();
        }
    }



    // Load automation data for editing
    async loadAutomationForEditing() {
        try {
            this.isLoadingAutomationData = true;
            const automationData = await loadAutomation({ automationId: this.editingAutomationId });
            
            // Ensure field options are loaded before populating form
            await Promise.all([
                this.loadPolicyFields(),
                this.loadTaskRecordTypeOptions()
            ]);
    
            
            await this.populateFormWithAutomationData(automationData);
            this.expandAllSections();
        } catch (error) {
            console.error('Error loading automation data:', error);
            this.showToast('Error', error.body?.message || 'Failed to load automation data', 'error');
        } finally {
            this.isLoadingAutomationData = false;
        }
    }

    // Wire user permissions to detect admin status
    @wire(getUserRolePermissions)
    wiredPermissions({ error, data }) {
        if (data) {
            this.isAdmin = data.canSelectAllRoles || false;
        } else if (error) {
            console.error('Error loading user permissions:', error);
        }
    }

    // Load automation data for cloning
    async loadAutomationForCloning() {
        try {
            this.isLoadingAutomationData = true;
            const automationData = await loadAutomation({ automationId: this.editingAutomationId });
            
            // Ensure field options are loaded before populating form
            await Promise.all([
                this.loadPolicyFields(),
                this.loadTaskRecordTypeOptions()
            ]);
            
            // Modify the data for cloning
            // For admins, preserve original owner and automation type
            // For non-admins, reset to current user and Custom
            const clonedData = {
                ...automationData,
                automationName: automationData.automationName ? `${automationData.automationName} (Copy)` : 'New Automation (Copy)',
                isActive: false, // Start as inactive
                ownerId: this.isAdmin ? automationData.ownerId : userId, // Preserve owner for admins, reset for others
                automationType: this.isAdmin ? automationData.automationType : 'Custom', // Preserve type for admins, reset for others
                whereClause: this.removeRecordIdFromWhereClause(automationData.whereClause) // Remove record-specific conditions
            };
            
            await this.populateFormWithAutomationData(clonedData);
            this.expandAllSections();
        } catch (error) {
            console.error('Error loading automation data for cloning:', error);
            this.showToast('Error', error.body?.message || 'Failed to load automation data for cloning', 'error');
        } finally {
            this.isLoadingAutomationData = false;
        }
    }

    // Remove record ID from where clause for cloning
    removeRecordIdFromWhereClause(whereClause) {
        if (!whereClause || whereClause.trim() === '') {
            return '';
        }
        
        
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
        
        return cleanedClause;
    }

    // Populate form with automation data
    async populateFormWithAutomationData(automationData) {
        
        // Basic automation fields
        this.automationName = automationData.automationName || '';
        this.targetObject = automationData.targetObject || 'VRNA__Policy__c';
        this.lifecycleStage = automationData.lifecycleStage || '';
        this.period = automationData.period || '';
        this.subMenu = automationData.subMenu || '';
        this.scheduleFrequency = automationData.scheduleFrequency || 'Daily';
        this.executionTime = automationData.executionTime || '';
        this.isActive = automationData.isActive || false;
        this.description = automationData.description || '';
        this.ownerId = automationData.ownerId || userId;
        this.automationType = automationData.automationType || 'Custom';
        this.targetAgencies = automationData.targetAgencies || '';
        this.targetProducers = automationData.targetProducers || '';
        const originalWhereClause = automationData.whereClause || '';
        this.whereClause = originalWhereClause;
        
        // Reload field options for the target object (in case it's different from default)
        await this.loadPolicyFields(this.targetObject);

        // Parse whereClause into condition rows for the condition builder
        
        if (this.policyFieldOptions && this.policyFieldOptions.length > 0) {
            this.parseWhereClauseToConditionRows(automationData.whereClause);
        } else {
            // Set a default condition row
            this.conditionRows = [
                { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
            ];
        }
        
        // Update condition rows with proper field metadata (picklist values, etc.)
        this.updateConditionRowsWithFieldMetadata();
        
        // If we skipped parsing earlier due to missing field options, try again now
        if (this.policyFieldOptions && this.policyFieldOptions.length > 0 && automationData.whereClause && this.conditionRows.length === 1 && !this.conditionRows[0].field) {
            this.parseWhereClauseToConditionRows(automationData.whereClause);
            this.updateConditionRowsWithFieldMetadata();
        }
        
        // Sync the condition rows to build a whereClause from the parsed rows
        this.syncConditionFromRows();
        if (originalWhereClause && originalWhereClause.trim() !== '') {
            this.whereClause = originalWhereClause;
        }

        // Communication type toggles
        this.enableEmail = automationData.enableEmail || false;
        this.enableSMS = automationData.enableSMS || false;
        this.enableTask = automationData.enableTask || false;

        // Email configuration
        // Signal to child component that data load is starting (prevents auto-preview)
        const communicationSection = this.template.querySelector('c-ri-_-communication-types-section');
        if (communicationSection) {
            communicationSection.startDataLoad();
        }
        
        // Set email configuration properties
        this.emailSenderType = automationData.emailSenderType || 'DoNotReply';
        this.emailRecipientType = automationData.emailRecipientType || 'Primary Contact';
        this.emailContactField = automationData.emailContactField || '';
        this.emailTemplateId = automationData.emailTemplateId || '';
        
        // Use setTimeout to ensure all reactive updates complete, then set all properties atomically
        setTimeout(() => {
            const section = this.template.querySelector('c-ri-_-communication-types-section');
            if (section && this.emailTemplateId) {
                section.setEmailConfigurationAndLoadPreview(
                    this.emailTemplateId,
                    this.emailSenderType,
                    this.emailRecipientType,
                    this.emailContactField
                );
            }
        }, 200);

        // Load SMS templates filtered by lifecycle stage BEFORE setting the template value
        // This ensures the template list is properly filtered and the saved template
        // will only persist if it belongs to the current lifecycle stage folder
        await this.loadSMSTemplates();

        // SMS configuration - set AFTER templates are loaded
        this.smsTemplate = automationData.smsTemplate || '';
        this.smsRecipientType = automationData.smsRecipientType || this.defaultSmsRecipientType;
        this.smsCustomMessage = automationData.smsCustomMessage || '';

        // Validate that the selected SMS template exists in the filtered list
        // If not, clear it (this enforces lifecycle-based filtering)
        if (this.smsTemplate) {
            const templateExists = this.smsTemplates.some(t => t.value === this.smsTemplate);
            if (!templateExists) {
                this.smsTemplate = '';
            }
        }

                    // Task configuration
        this.taskSubject = automationData.taskSubject || '';
        this.taskType = automationData.taskType || 'Call';
        this.taskPriority = automationData.taskPriority || 'Normal';
        this.taskAssigneeType = automationData.taskAssigneeType || 'Record Owner';
        this.taskAssigneeQueue = automationData.taskAssigneeQueue || '';
        this.taskRecordType = automationData.taskRecordType || '';
        this.taskDescription = automationData.taskDescription || '';
        this.taskDueDateValue = automationData.taskDueDateValue || '';
        this.taskDueDateLiteral = automationData.taskDueDateLiteral || '';
        this.taskDynamicDays = automationData.taskDynamicDays || '';

        // Primary Producer and Agency filtering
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
                        isPicklist: fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type' || fieldMeta.isRecordType,
                        isUserField: fieldMeta.isUserField || false,
                        isLookup: fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference',
                        lookupObject: fieldMeta.referenceTo || fieldMeta.lookupObject,
                        picklistValues: fieldMeta.picklistValues || [],
                        isDate: fieldMeta.dataType === 'Date' || fieldMeta.dataType === 'DateTime',
                        // Preserve multi-select state based on operator
                        isMultiSelect: (row.operator === 'IN' || row.operator === 'NOT IN')
                    };
                }
            }
            return row;
        });
        
    }

    // Collapse DateTime range conditions back to simple equality for editing
    collapseDateTimeRangesToEquality(whereClause) {
        // Pattern 1: Exact date ranges - FieldName >= YYYY-MM-DDTHH:MM:SSZ AND FieldName < YYYY-MM-DDTHH:MM:SSZ
        const exactRangePattern = /(\w+)\s*>=\s*(\d{4}-\d{2}-\d{2})T00:00:00Z\s+AND\s+\1\s*<\s*(\d{4}-\d{2}-\d{2})T00:00:00Z/g;
        
        whereClause = whereClause.replace(exactRangePattern, (match, fieldName, startDate, endDate) => {
            // Verify it's a valid day range (end date should be start date + 1 day)
            const start = new Date(startDate + 'T00:00:00Z');
            const end = new Date(endDate + 'T00:00:00Z');
            const dayDiff = (end - start) / (1000 * 60 * 60 * 24);
            
            if (dayDiff === 1) {
                // Valid day range - collapse to simple equality
                return `${fieldName} = ${startDate}`;
            } else {
                // Not a standard day range, keep as-is
                return match;
            }
        });

        // Pattern 2: Date literal ranges - FieldName >= TODAY_START AND FieldName < TODAY_END
        const literalRangePattern = /(\w+)\s*>=\s*(TODAY(?:_PLUS_\d+|_MINUS_\d+)?)_START\s+AND\s+\1\s*<\s*\2_END/g;
        
        whereClause = whereClause.replace(literalRangePattern, (match, fieldName, literal) => {
            // Collapse literal range to simple equality
            return `${fieldName} = ${literal}`;
        });

        // Pattern 3: Already processed literal ranges with actual dates
        // FieldName >= YYYY-MM-DDTHH:MM:SSZ AND FieldName < YYYY-MM-DDTHH:MM:SSZ (from TODAY literals)
        // This is already handled by Pattern 1
        
        return whereClause;
    }

    // Parse whereClause into condition rows for the condition builder
    parseWhereClauseToConditionRows(whereClause) {
        try {
            
            if (!whereClause || whereClause.trim() === '') {
                // Reset to default condition row
                this.conditionRows = [
                    { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
                ];
                return;
            }

            // Collapse DateTime ranges back to simple equality for editing
            whereClause = this.collapseDateTimeRangesToEquality(whereClause);
        
        // Enhanced parsing for common patterns
        const conditions = [];
        const parts = whereClause.split(' AND ');
        
        parts.forEach((part, index) => {
            try {
                
                // Skip if it's just a primary Id condition (for record-specific automations),
                // but DO NOT skip other Id-based fields like RecordTypeId.
                const trimmedPart = part.trim();
                const idEqualityPattern = /^\(?\s*Id\s*=\s*'[^']*'\s*\)?$/;
                if (idEqualityPattern.test(trimmedPart)) {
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
            
            // Simple string parsing approach - no regex match arrays
            if (part.includes(' IN ') || part.includes(' NOT IN ')) {
                
                // Find the field name (everything before " IN (" or " NOT IN (" with flexible spacing)
                const inPattern = /\s+IN\s*\(/;
                const notInPattern = /\s+NOT\s+IN\s*\(/;
                
                const inMatch = part.match(inPattern);
                const notInMatch = part.match(notInPattern);
                
                if (inMatch) {
                    const inIndex = part.indexOf(inMatch[0]);
                    field = part.substring(0, inIndex).trim();
                    operator = 'IN';
                } else if (notInMatch) {
                    const notInIndex = part.indexOf(notInMatch[0]);
                    field = part.substring(0, notInIndex).trim();
                    operator = 'NOT IN';
                } else {
                    console.error('No IN or NOT IN pattern found in part:', part);
                    
                    // Fallback: try to extract field name manually
                    const words = part.split(/\s+/);
                    
                    // Look for a field name pattern (ends with __c)
                    for (let i = 0; i < words.length; i++) {
                        if (words[i].endsWith('__c')) {
                            field = words[i];
                            if (i + 1 < words.length && words[i + 1] === 'IN') {
                                operator = 'IN';
                            } else if (i + 2 < words.length && words[i + 1] === 'NOT' && words[i + 2] === 'IN') {
                                operator = 'NOT IN';
                            }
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
                    
                    // Split by comma and clean up quotes
                    const values = valuesString.split(',').map(v => v.trim().replace(/'/g, '').replace(/"/g, ''));
                    value = values.join(',');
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
            
            // Pattern 2: field LIKE 'value' or NOT field LIKE 'value' (with optional parentheses)
            if (!match) {
                // Match LIKE patterns: field LIKE '%value%' or (NOT field LIKE '%value%')
                // SOQL syntax is: (NOT FieldName LIKE 'Pattern%') when used with AND/OR
                // Handle both with and without parentheses
                let likeMatch = part.match(/\(?\s*(NOT\s+)?(\w+)\s+LIKE\s+['"]([^'"]*)['"]\s*\)?/i);
                if (likeMatch) {
                    field = likeMatch[2];
                    operator = likeMatch[1] ? 'NOT LIKE' : 'LIKE';
                    value = likeMatch[3];
                    match = true;
                    dataType = 'String';
                    inputType = 'text';
                }
            }
            
            // Pattern 3: field = value (handles both custom __c fields and standard fields like CreatedDate)
            if (!match) {
                // First try: Match with quotes: field = 'value'
                // Updated regex to properly match multi-character operators (>=, <=, !=) before single-char operators
                match = part.match(/(\w+)\s*(>=|<=|!=|=|>|<)\s*['"]([^'"]*)['"]/);
                if (match) {
                    [, field, operator, value] = match;
                } else {
                    // Second try: Match without quotes for dates/literals
                    // Handles: CreatedDate = 2025-11-04, CreatedDate = TODAY, CreatedDate = TODAY_PLUS_5
                    // Match any non-whitespace value after the operator
                    match = part.match(/(\w+)\s*(>=|<=|!=|=|>|<)\s*(\S+)/);
                    if (match) {
                        [, field, operator, value] = match;
                    }
                }
                
                if (match) {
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
            
            // Pattern 4: field != null (handles both custom and standard fields)
            if (!match) {
                match = part.match(/(\w+)\s*!=\s*null/);
                if (match) {
                    [, field] = match;
                    operator = '!=';
                    value = 'null';
                }
            }
            
            // Pattern 5: field = null (handles both custom and standard fields)
            if (!match) {
                match = part.match(/(\w+)\s*=\s*null/);
                if (match) {
                    [, field] = match;
                    operator = '=';
                    value = 'null';
                }
            }
            
            // Pattern 6: DateTime field with range (already collapsed, but handle just in case)
            // CreatedDate >= 2025-11-04T00:00:00Z AND CreatedDate < 2025-11-05T00:00:00Z
            if (!match) {
                match = part.match(/(\w+)\s*>=\s*(\d{4}-\d{2}-\d{2})T\d{2}:\d{2}:\d{2}Z/);
                if (match) {
                    [, field, dateValue] = match;
                    operator = '=';
                    value = dateValue; // Extract just the date part
                    dataType = 'DateTime';
                    inputType = 'date';
                    isDate = true;
                }
            }
            
            if (field) {
                // Get field metadata to determine proper field type and properties
                
                try {
                    const fieldMeta = this.policyFieldOptions.find(f => f.value === field);
                    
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
                    isPicklist = fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type' || fieldMeta.isRecordType;
                    isUserField = fieldMeta.isUserField || false;
                    isLookup = fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference';
                    lookupObject = fieldMeta.referenceTo || fieldMeta.lookupObject;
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
                            // Note: Actual user names will be fetched after all rows are created
                            // See the setTimeout block after this.conditionRows is set
                        } else {
                            selectedUsers = [];
                        }
                    } else if (isLookup) {
                        // For lookup fields, parse the value as record IDs
                        if (value && value !== 'null') {
                            // For IN clauses, value is already parsed as comma-separated
                            const recordIds = value.split(',').map(v => v.trim());
                            selectedLookupRecords = recordIds.map(id => ({ id: id, name: `Record ${id.substring(0, 8)}...` }));
                            // Note: Actual record names will be fetched after all rows are created
                            // See the setTimeout block after this.conditionRows is set
                        } else {
                            selectedLookupRecords = [];
                        }
                    } else if (isPicklist) {
                        // For picklist fields, parse the value as picklist values
                        if (value && value !== 'null') {
                            // For IN clauses, value is already parsed as comma-separated
                            const picklistValues = value.split(',').map(v => v.trim());
                            selectedPicklistValueIds = picklistValues;
                            selectedPicklistValues = picklistValues.map(pv => {
                                const option = fieldMeta.picklistValues.find(opt => opt.value === pv);
                                return {
                                    value: pv,
                                    label: option ? option.label : pv
                                };
                            });
                        } else {
                            selectedPicklistValueIds = [];
                            selectedPicklistValues = [];
                        }
                    }
                }
                
                // Properly detect Date/DateTime fields from metadata
                const actualDataType = fieldMeta ? fieldMeta.dataType : dataType;
                const actualIsDate = actualDataType === 'Date' || actualDataType === 'DateTime';
                
                // Check if the value is a date literal and extract dynamic days
                let dynamicDays = '';
                let showDynamicDays = false;
                let actualValue = value;
                let dateLiteralValue = '';
                let isLiteral = false;

                if (actualIsDate && value) {
                    // Check for BEFORE_N / AFTER_N format
                    const beforeMatch = value.match(/^BEFORE_(\d+)$/);
                    const afterMatch = value.match(/^AFTER_(\d+)$/);
                    // Backward compatible: TODAY_PLUS_N → BEFORE, TODAY_MINUS_N → AFTER
                    // BEFORE means "N days before the anchor date" → anchor = TODAY + N → PLUS
                    // AFTER  means "N days after the anchor date"  → anchor = TODAY - N → MINUS
                    const plusMatch = value.match(/^TODAY_PLUS_(\d+)$/);
                    const minusMatch = value.match(/^TODAY_MINUS_(\d+)$/);

                    if (beforeMatch) {
                        dynamicDays = beforeMatch[1];
                        dateLiteralValue = 'BEFORE';
                        actualValue = ''; // Date input stays blank
                        showDynamicDays = true;
                        isLiteral = true;
                    } else if (afterMatch) {
                        dynamicDays = afterMatch[1];
                        dateLiteralValue = 'AFTER';
                        actualValue = ''; // Date input stays blank
                        showDynamicDays = true;
                        isLiteral = true;
                    } else if (plusMatch) {
                        dynamicDays = plusMatch[1];
                        dateLiteralValue = 'BEFORE';
                        actualValue = ''; // Date input stays blank
                        showDynamicDays = true;
                        isLiteral = true;
                    } else if (minusMatch) {
                        dynamicDays = minusMatch[1];
                        dateLiteralValue = 'AFTER';
                        actualValue = ''; // Date input stays blank
                        showDynamicDays = true;
                        isLiteral = true;
                    } else if (value === 'TODAY') {
                        // Set date input to today's date
                        const today = new Date();
                        const yyyy = today.getFullYear();
                        const mm = String(today.getMonth() + 1).padStart(2, '0');
                        const dd = String(today.getDate()).padStart(2, '0');
                        actualValue = `${yyyy}-${mm}-${dd}`;
                        dateLiteralValue = 'TODAY';
                        showDynamicDays = false;
                        isLiteral = true;
                    } else if (this.isDateLiteral(value)) {
                        actualValue = value;
                        showDynamicDays = false;
                        isLiteral = true;
                    }
                }

                const conditionRow = {
                    id: Date.now() + index,
                    field: field,
                    dataType: actualDataType,
                    inputType: fieldMeta ? fieldMeta.inputType : inputType,
                    operator: operator,
                    value: actualValue,
                    isBoolean: fieldMeta ? (fieldMeta.dataType === 'Boolean') : isBoolean,
                    isPicklist: isPicklist,
                    picklistValues: picklistValues,
                    isDate: actualIsDate,
                    dateLiteralValue: dateLiteralValue,
                    dynamicDays: dynamicDays,
                    showDynamicDays: showDynamicDays,
                    isMultiSelect: isMultiSelect,
                    isUserField: isUserField,
                    isLookup: isLookup,
                    lookupObject: lookupObject,
                    selectedUsers: selectedUsers,
                    selectedLookupRecords: selectedLookupRecords,
                    selectedPicklistValueIds: selectedPicklistValueIds,
                    selectedPicklistValues: selectedPicklistValues,
                    selectedPicklistValue: '',
                    operatorOptions: this.getOperatorOptionsForField(actualDataType, isMultiSelect),
                    logicalOperator: index === 0 ? 'AND' : 'AND'
                };
                
                conditions.push(conditionRow);
                } catch (fieldError) {
                    console.error('Error processing field metadata for field:', field, 'error:', fieldError);
                }
            } else {
                // Field not found in metadata, continue with default values
            }

            } catch (error) {
                console.error('Error processing part:', part, 'error:', error);
                console.error('Error message:', error.message);
                console.error('Error stack:', error.stack);
            }
        });
        
        if (conditions.length > 0) {
            this.conditionRows = conditions;
            
            // After setting condition rows, fetch lookup record names
            // This ensures the rows exist before we try to update them
            setTimeout(() => {
                this.conditionRows.forEach((row, rowIndex) => {
                    if (row.isLookup && row.selectedLookupRecords && row.selectedLookupRecords.length > 0) {
                        row.selectedLookupRecords.forEach(record => {
                            this.fetchLookupRecordNameForCondition(record.id, rowIndex);
                        });
                    }
                    if (row.isUserField && row.selectedUsers && row.selectedUsers.length > 0) {
                        row.selectedUsers.forEach(user => {
                            this.fetchUserNameForCondition(user.id, rowIndex);
                        });
                    }
                });
            }, 200);
        } else {
            // Fallback to default
            this.conditionRows = [
                { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, selectedPicklistValueIds: [], selectedPicklistValues: [], selectedPicklistValue: '', operatorOptions: this.getOperatorOptionsForField('String', false), logicalOperator: 'AND' }
            ];
        }
        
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
        const options = [];
        
        if (this.targetObjectPicklistValues && this.targetObjectPicklistValues.data) {
            this.targetObjectPicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }
        
        return options;
    }

    get lifecycleStageOptions() {
        const options = [];
        
        if (this.lifecycleStagePicklistValues && this.lifecycleStagePicklistValues.data) {
            this.lifecycleStagePicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }
        
        return options;
    }

    get periodOptions() {
        const options = [];

        if (this.periodPicklistValues && this.periodPicklistValues.data) {
            this.periodPicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }

        return options;
    }

    get subMenuOptions() {
        const options = [];

        if (this.subMenuPicklistValues && this.subMenuPicklistValues.data) {
            this.subMenuPicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }

        return options;
    }

    get scheduleFrequencyOptions() {
        const options = [];
        
        if (this.scheduleFrequencyPicklistValues && this.scheduleFrequencyPicklistValues.data) {
            this.scheduleFrequencyPicklistValues.data.values.forEach(option => {
                options.push({
                    label: option.label,
                    value: option.value
                });
            });
        }
        
        return options;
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
        
        // If no picklist values are available, provide default options
        if (options.length === 0) {
            options.push(
                { label: 'Do Not Reply', value: 'DoNotReply' },
                { label: 'Primary Producer', value: 'PrimaryProducer' },
                { label: 'Account Manager', value: 'AccountManager' },
                { label: 'Owner', value: 'Owner' }
            );
        }
        
        return options;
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
        
        // If no picklist values are available, provide default options
        if (options.length === 0) {
            options.push(
                { label: 'Primary Contact', value: 'Primary Contact' },
                { label: 'Account Manager', value: 'Account Manager' },
                { label: 'Primary Producer', value: 'Primary Producer' },
                { label: 'CSR', value: 'CSR' },
                { label: 'Owner', value: 'Owner' },
                { label: 'Custom Field', value: 'Custom Field' }
            );
        }
        
        return options;
    }

    get smsRecipientTypeOptions() {
        if (this.smsRecipientTypePicklistValues && this.smsRecipientTypePicklistValues.data) {
            return this.smsRecipientTypePicklistValues.data.values.map(option => ({
                label: option.label,
                value: option.value
            }));
        }
        return [];
    }

    get defaultSmsRecipientType() {
        if (this.smsRecipientTypePicklistValues && this.smsRecipientTypePicklistValues.data) {
            const defaultValue = this.smsRecipientTypePicklistValues.data.defaultValue;
            if (defaultValue) {
                return defaultValue.value;
            }
            // If no default, return the first active value
            const firstActive = this.smsRecipientTypePicklistValues.data.values.find(option => option.active);
            return firstActive ? firstActive.value : '';
        }
        return '';
    }

    get taskTypeOptions() {
        if (this.taskTypePicklistValues && this.taskTypePicklistValues.data) {
            return this.taskTypePicklistValues.data.values.map(option => ({
                label: option.label,
                value: option.value
            }));
        }
        return [];
    }

    get taskPriorityOptions() {
        if (this.taskPriorityPicklistValues && this.taskPriorityPicklistValues.data) {
            return this.taskPriorityPicklistValues.data.values.map(option => ({
                label: option.label,
                value: option.value
            }));
        }
        return [];
    }

    get taskAssigneeTypeOptions() {
        if (this.assigneeTypePicklistValues && this.assigneeTypePicklistValues.data) {
            return this.assigneeTypePicklistValues.data.values.map(option => ({
                label: option.label,
                value: option.value
            }));
        }
        return [];
    }


    get taskAssigneeQueueOptions() {
        if (this.wiredQueueOptions.data) {
            return this.wiredQueueOptions.data;
        }
        // Return default option while loading
        return [{ label: 'Select Queue', value: '' }];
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
        // Return empty array if no lifecycle stage or no templates found
        if (!this.lifecycleStage || this.emailTemplates.length === 0) {
            return [];
        }
        
        // Use filtered templates if available
        const templatesToUse = this.filteredEmailTemplates.length > 0 
            ? this.filteredEmailTemplates 
            : this.emailTemplates;
        
        return templatesToUse.map(template => ({
            label: template.label,
            value: template.value
        }));
    }

    get smsTemplateOptions() {
        // Return empty array if no lifecycle stage or no templates found
        if (!this.lifecycleStage || this.smsTemplates.length === 0) {
            return [];
        }
        
        return [
            ...this.smsTemplates.map(template => ({
                label: template.label,
                value: template.value,
                body: template.body
            }))
        ];
    }

    get isSmsTemplateSelected() {
        return this.smsTemplate && this.smsTemplate !== '';
    }

    get closeButtonLabel() {
        return this.isViewMode ? 'Close' : 'Cancel';
    }

    get saveButtonLabel() {
        if (this.isLoadingAutomationData) {
            return 'Loading...';
        }
        return this.isSaving ? 'Saving...' : 'Save Automation';
    }

    get isSavingOrLoading() {
        return this.isSaving || this.isLoadingAutomationData;
    }

    get emailRecipientDisplay() {
        if (this.selectedTemplatePreview && this.selectedTemplatePreview.recipientName && this.selectedTemplatePreview.recipientEmail) {
            return `${this.selectedTemplatePreview.recipientName} (${this.selectedTemplatePreview.recipientEmail})`;
        } else if (this.selectedTemplatePreview && this.selectedTemplatePreview.recipientName) {
            return this.selectedTemplatePreview.recipientName;
        } else if (this.selectedTemplatePreview && this.selectedTemplatePreview.recipientType) {
            return this.selectedTemplatePreview.recipientType;
        }
        return 'Unknown';
    }

    get emailSenderDisplay() {
        if (this.selectedTemplatePreview && this.selectedTemplatePreview.senderName && this.selectedTemplatePreview.senderEmail) {
            return `${this.selectedTemplatePreview.senderName} (${this.selectedTemplatePreview.senderEmail})`;
        } else if (this.selectedTemplatePreview && this.selectedTemplatePreview.senderName) {
            return this.selectedTemplatePreview.senderName;
        } else if (this.selectedTemplatePreview && this.selectedTemplatePreview.senderType) {
            return this.selectedTemplatePreview.senderType;
        }
        return 'Unknown';
    }

    get isEmailPreview() {
        return this.previewType === 'email';
    }

    get isSmsPreview() {
        return this.previewType === 'sms';
    }

    get previewTitle() {
        return this.isSmsPreview ? 'SMS Template Preview' : 'Email Template Preview';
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

    get smsRecipientTypeError() {
        return this.fieldErrors.smsRecipientType;
    }

    get taskSubjectError() {
        return this.fieldErrors.taskSubject;
    }

    // Event handlers for form fields
    async handleTargetObjectChange(event) {
        this.targetObject = event.detail.value;
        this.computeAutomationName();
        
        // Reload field options for the new target object
        this.loadPolicyFields(this.targetObject);
        
        // Refilter and revalidate templates when target object changes
        await this.filterEmailTemplatesByMergeFields();
        await this.validateEmailTemplateSelection();
        await this.validateSMSTemplateSelection();
        
        // Clear conditions when target object changes
        this.conditionRows = [
            { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dateLiteralValue: '', dynamicDays: '', showDynamicDays: false, isMultiSelect: false, isUserField: false, isLookup: false, lookupObject: null, selectedUsers: null, selectedLookupRecords: null, operatorOptions: [
                { label: '=', value: '=' },
                { label: '!=', value: '!=' },
                { label: 'LIKE', value: 'LIKE' },
                { label: 'NOT LIKE', value: 'NOT LIKE' }
            ], logicalOperator: 'AND' }
        ];
        this.whereClause = '';
        this.conditionValidationMessage = '';
        this.conditionValidationVariant = '';
        
        // Reapply default condition if opened from lifecycle view
        if (this.defaultLifecycleStage) {
            this.setDefaultConditionForUser();
        }
    }

    async handleLifecycleStageChange(event) {
        this.lifecycleStage = event.detail.value;
        this.computeAutomationName();
        // Clear error when field is changed
        if (this.fieldErrors.lifecycleStage) {
            this.fieldErrors.lifecycleStage = '';
        }
        
        // Mark that we need to load filtered templates
        this._hasLoadedFilteredTemplates = false;
        
        // Reload templates when lifecycle stage changes
        await Promise.all([
            this.loadEmailTemplates(),
            this.loadSMSTemplates()
        ]);
        
        this._hasLoadedFilteredTemplates = true;
    }

    handlePeriodChange(event) {
        this.period = event.detail.value;
    }

    handleSubMenuChange(event) {
        this.subMenu = event.detail.value;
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
        
        // Validate that the execution time is not in the past
        if (this.executionTime) {
            try {
                const selectedDateTime = new Date(this.executionTime);
                const currentDateTime = new Date();
                
                // Check if the date is valid
                if (isNaN(selectedDateTime.getTime())) {
                    this.fieldErrors.executionTime = 'Please enter a valid date and time';
                    return;
                }
                
                const minimumBuffer = 5 * 60 * 1000; // 5 minutes in milliseconds
                
                if (selectedDateTime <= currentDateTime) {
                    this.fieldErrors.executionTime = 'Execution time must be in the future';
                } else if (selectedDateTime.getTime() - currentDateTime.getTime() < minimumBuffer) {
                    this.fieldErrors.executionTime = 'Execution time must be at least 5 minutes in the future';
                }
            } catch (error) {
                console.error('Error validating execution time:', error);
                this.fieldErrors.executionTime = 'Please enter a valid date and time';
            }
        }
    }

    handleIsActiveChange(event) {
        this.isActive = event.detail.value;
    }

    handleDescriptionChange(event) {
        this.description = event.detail.value;
    }
    
    handleOwnerChange(event) {
        const newOwnerId = event.detail.value || event.detail.recordId;
        if (newOwnerId) {
            this.ownerId = newOwnerId;
        }
    }

    handleAutomationTypeChange(event) {
        this.automationType = event.detail.value;
    }

    handleTargetAgenciesChange(event) {
        this.targetAgencies = event.detail.value;
    }

    handleTargetProducersChange(event) {
        this.targetProducers = event.detail.value;
    }

    handleNavigateFromPermission() {
        // Expand and scroll the basic info section (if component exposes method)
        const basicSectionCmp = this.template.querySelector('c-ri-_-basic-info-section');
        if (basicSectionCmp && basicSectionCmp.expandAndScroll) {
            basicSectionCmp.expandAndScroll();
        } else if (basicSectionCmp) {
            // Fallback: find DOM section manually
            const basicInfoSection = basicSectionCmp.template?.querySelector('[data-section="basicInfo"]');
            if (basicInfoSection) {
                basicInfoSection.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }
    }

    handleNavigateToPermission() {
        // Scroll back to Permission section
        const permissionSectionCmp = this.template.querySelector('c-ri-_-permission-section');
        if (permissionSectionCmp) {
            const section = permissionSectionCmp.template?.querySelector('[data-section="permission"]');
            if (section) {
                section.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }
    }

    handleAutomationNameChange(event) {
        this.automationName = event.detail.value;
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
                whereClause: finalWhereClause,
                targetAgencies: this.targetAgencies || null,
                targetProducers: this.targetProducers || null,
                ownerId: this.ownerId || null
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

    // Handle click on condition validation count to show records
    handleConditionCountClick() {
        if (this.conditionValidationVariant !== 'success') {
            return; // Only show records if validation was successful
        }

        // Don't open modal if there's no whereClause or it's empty
        if (!this.whereClause || this.whereClause.trim() === '') {
            this.showToast('Warning', 'Please build a condition first before viewing records.', 'warning');
            return;
        }

        this.recordsModalAutomationName = `Records Matching Condition: ${this.targetObject}`;
        this.showRecordsModal = true;
    }

    // Close records modal
    handleCloseRecordsModal() {
        this.showRecordsModal = false;
        this.recordsModalAutomationName = '';
    }

    // Navigation handlers
    handleNavigateFromBasicInfo() {
        // Collapse Basic Info and expand Condition Builder
        const basicInfoSection = this.template.querySelector('c-ri-_-basic-info-section');
        const conditionBuilderSection = this.template.querySelector('c-ri-_-condition-builder-section');
        
        if (basicInfoSection) {
            basicInfoSection.isExpanded = false;
        }
        if (conditionBuilderSection && conditionBuilderSection.expandAndScroll) {
            conditionBuilderSection.expandAndScroll();
        }
    }

    handleNavigateToBasicInfo() {
        // Collapse Condition Builder and expand Basic Info
        const basicInfoSection = this.template.querySelector('c-ri-_-basic-info-section');
        const conditionBuilderSection = this.template.querySelector('c-ri-_-condition-builder-section');
        
        if (conditionBuilderSection) {
            conditionBuilderSection.isExpanded = false;
        }
        if (basicInfoSection && basicInfoSection.expandAndScroll) {
            basicInfoSection.expandAndScroll();
        }
    }

    handleNavigateFromConditionBuilder() {
        // Collapse Condition Builder and expand Communication Types
        const conditionBuilderSection = this.template.querySelector('c-ri-_-condition-builder-section');
        const communicationSection = this.template.querySelector('c-ri-_-communication-types-section');
        
        if (conditionBuilderSection) {
            conditionBuilderSection.isExpanded = false;
        }
        if (communicationSection && communicationSection.expandAndScroll) {
            communicationSection.expandAndScroll();
        }
    }

    handleNavigateToConditionBuilder() {
        // Collapse Communication Types and expand Condition Builder
        const conditionBuilderSection = this.template.querySelector('c-ri-_-condition-builder-section');
        const communicationSection = this.template.querySelector('c-ri-_-communication-types-section');
        
        if (communicationSection) {
            communicationSection.isExpanded = false;
        }
        if (conditionBuilderSection && conditionBuilderSection.expandAndScroll) {
            conditionBuilderSection.expandAndScroll();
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
                whereClause: finalWhereClause,
                targetAgencies: this.targetAgencies || null,
                targetProducers: this.targetProducers || null,
                ownerId: this.ownerId || null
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
    async handleEmailTemplateChange(event) {
        this.emailTemplateId = event.detail.value;
        // Clear error when field is changed
        if (this.fieldErrors.emailTemplate) {
            this.fieldErrors.emailTemplate = '';
        }
        
        // Validate template against recipient type and target object
        await this.validateEmailTemplateSelection();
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
            // Prefer explicit recordId when provided (e.g., onboarding-style entry).
            // Otherwise, use a sample record that matches the current condition + targeting
            // so merge fields are resolved against a real record.
            let previewRecordId = this.recordId;
            if (!previewRecordId && this.targetObject && this.whereClause) {
                try {
                    previewRecordId = await getSampleRecordIdForCondition({
                        targetObject: this.targetObject,
                        whereClause: this.whereClause,
                        targetAgencies: this.targetAgencies,
                        targetProducers: this.targetProducers,
                        ownerId: this.ownerId
                    });
                } catch (e) {
                    // Fallback silently if no sample record can be found
                }
            }

            this.selectedTemplatePreview = await getEmailTemplatePreview({ 
                templateId: this.emailTemplateId,
                recordId: previewRecordId,
                recipientType: this.emailRecipientType || 'Primary Contact',
                senderType: this.emailSenderType || 'DoNotReply'
            });
            this.previewType = 'email';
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
            }, 10);
        } catch (error) {
            console.error('Error loading template preview:', error);
            this.showToast('Error', 'Failed to load template preview', 'error');
        } finally {
            // Clear the loading state in the communication types section
            this.clearPreviewLoadingState();
        }
    }

    clearPreviewLoadingState() {
        // Find the communication types section and clear its loading state
        const communicationSection = this.template.querySelector('[data-communication-section]');
        if (communicationSection && communicationSection.clearPreviewLoading) {
            communicationSection.clearPreviewLoading();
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

    async handleEmailSenderTypeChange(event) {
        this.emailSenderType = event.detail.value;
        
        // Refresh preview if it's currently showing
        if (this.showTemplatePreviewModal && this.previewType === 'email' && this.emailTemplateId) {
            try {
                this.selectedTemplatePreview = await getEmailTemplatePreview({ 
                    templateId: this.emailTemplateId,
                    recordId: this.recordId,
                    recipientType: this.emailRecipientType || 'Primary Contact',
                    senderType: this.emailSenderType || 'DoNotReply'
                });
            } catch (error) {
                console.error('Error refreshing preview after sender change:', error);
            }
        }
    }

    async handleEmailRecipientTypeChange(event) {
        this.emailRecipientType = event.detail.value;
        // Refilter templates and revalidate when recipient type changes
        await this.filterEmailTemplatesByMergeFields();
        await this.validateEmailTemplateSelection();
        
        // Refresh preview if it's currently showing
        if (this.showTemplatePreviewModal && this.previewType === 'email' && this.emailTemplateId) {
            try {
                this.selectedTemplatePreview = await getEmailTemplatePreview({ 
                    templateId: this.emailTemplateId,
                    recordId: this.recordId,
                    recipientType: this.emailRecipientType || 'Primary Contact',
                    senderType: this.emailSenderType || 'DoNotReply'
                });
            } catch (error) {
                console.error('Error refreshing preview after recipient change:', error);
            }
        }
    }

    handleEmailContactFieldChange(event) {
        this.emailContactField = event.detail.value;
    }

    handleCreateTemplate(event) {
        // Get the values from the CommunicationTypesSection
        const { recipientType, targetObjectType } = event.detail || {};
        
        // Set the values for the template builder modal
        this.templateBuilderRecipientType = recipientType || this.emailRecipientType;
        this.templateBuilderTargetObjectType = targetObjectType || this.targetObject;
        
        // Clear any previous email template validation error while user is creating a new one
        if (this.fieldErrors.emailTemplate) {
            this.fieldErrors.emailTemplate = '';
        }

        this.showTemplateBuilderModal = true;
    }

    handleCloseTemplateBuilder() {
        this.showTemplateBuilderModal = false;
    }

    async handleTemplateRefreshed(event) {
        // Refresh the email template options when a new template is created
        await this.loadEmailTemplates();
        
        // Optionally select the newly created template
        if (event.detail && event.detail.templateId) {
            this.emailTemplateId = event.detail.templateId;
            // Clear validation error when template is auto-selected
            if (this.fieldErrors.emailTemplate) {
                this.fieldErrors.emailTemplate = '';
            }
            // Also clear Lightning combobox validity state
            const commSection = this.template.querySelector(
                'c-ri-_-communication-types-section[data-communication-section]'
            );
            if (commSection && commSection.resetEmailTemplateValidity) {
                commSection.resetEmailTemplateValidity();
            }
        }
    }

    // Event handlers for SMS configuration
    async handleSMSTemplateChange(event) {
        this.smsTemplate = event.detail.value;
        // Clear error when field is changed
        if (this.fieldErrors.smsTemplate) {
            this.fieldErrors.smsTemplate = '';
        }
        
        // Validate template against recipient type and target object
        await this.validateSMSTemplateSelection();
    }

    async handleSMSRecipientTypeChange(event) {
        this.smsRecipientType = event.detail.value;
        // Clear error when user makes a selection
        if (this.fieldErrors.smsRecipientType) {
            this.fieldErrors.smsRecipientType = '';
        }
        // Revalidate template when recipient type changes
        await this.validateSMSTemplateSelection();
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
        // Clear queue selection if not Queue type
        if (this.taskAssigneeType !== 'Queue') {
            this.taskAssigneeQueue = '';
        }
    }

    handleTaskAssigneeQueueChange(event) {
        this.taskAssigneeQueue = event.detail.value;
    }

    handleTaskRecordTypeChange(event) {
        this.taskRecordType = event.detail.value;
    }

    handleTaskDescriptionChange(event) {
        this.taskDescription = event.detail.value;
    }

    handleTaskDueDateChange(event) {
        this.taskDueDateValue = event.detail.value;
        // Clear date literal when specific date is selected
        if (this.taskDueDateValue) {
            this.taskDueDateLiteral = '';
        }
    }

    handleTaskDueDateLiteralChange(event) {
        this.taskDueDateLiteral = event.detail.value;
        // Clear specific date when date literal is selected
        if (this.taskDueDateLiteral) {
            this.taskDueDateValue = '';
        }
        // Clear dynamic days if not TODAY
        if (this.taskDueDateLiteral !== 'TODAY') {
            this.taskDynamicDays = '';
        }
    }

    handleTaskDynamicDaysChange(event) {
        this.taskDynamicDays = event.detail.value;
    }





    // Account Manager handlers
    handleAddIncludedAccountManager(event) {
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            
            // Check if user is already added
            if (!this.includedAccountManagerPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.includedAccountManagerPills = [...this.includedAccountManagerPills, newPill];
                
                // Fetch the actual user name
                this.fetchAccountManagerName(userId, 'included');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                
                if (userId && !this.includedAccountManagerPills.find(pill => pill.id === userId)) {
                    this.includedAccountManagerPills = [...this.includedAccountManagerPills, {
                        id: userId,
                        name: userName
                    }];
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
        this.includedAccountManagerPills = this.includedAccountManagerPills.filter(pill => pill.id !== accountManagerId);
    }

    handleAddExcludedAccountManager(event) {
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            
            // Check if user is already added
            if (!this.excludedAccountManagerPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.excludedAccountManagerPills = [...this.excludedAccountManagerPills, newPill];
                
                // Fetch the actual user name
                this.fetchAccountManagerName(userId, 'excluded');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                
                if (userId && !this.excludedAccountManagerPills.find(pill => pill.id === userId)) {
                    this.excludedAccountManagerPills = [...this.excludedAccountManagerPills, {
                        id: userId,
                        name: userName
                    }];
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
        this.excludedAccountManagerPills = this.excludedAccountManagerPills.filter(pill => pill.id !== accountManagerId);
    }

    // CSR handlers
    handleAddIncludedCSR(event) {
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            
            // Check if user is already added
            if (!this.includedCSRPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.includedCSRPills = [...this.includedCSRPills, newPill];
                
                // Fetch the actual user name
                this.fetchCSRName(userId, 'included');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                
                if (userId && !this.includedCSRPills.find(pill => pill.id === userId)) {
                    this.includedCSRPills = [...this.includedCSRPills, {
                        id: userId,
                        name: userName
                    }];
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
        this.includedCSRPills = this.includedCSRPills.filter(pill => pill.id !== csrId);
    }

    handleAddExcludedCSR(event) {
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            
            // Check if user is already added
            if (!this.excludedCSRPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.excludedCSRPills = [...this.excludedCSRPills, newPill];
                
                // Fetch the actual user name
                this.fetchCSRName(userId, 'excluded');
            }
        }
        
        // Also handle the value array if it exists
        const selectedRecords = event.detail.value || [];
        
        if (selectedRecords.length > 0) {
            selectedRecords.forEach(user => {
                
                // Try different ways to get the user name and ID
                const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                const userId = user.Id || user.value || user.recordId;
                
                
                if (userId && !this.excludedCSRPills.find(pill => pill.id === userId)) {
                    this.excludedCSRPills = [...this.excludedCSRPills, {
                        id: userId,
                        name: userName
                    }];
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
        this.excludedCSRPills = this.excludedCSRPills.filter(pill => pill.id !== csrId);
    }



    // Fetch account manager name from User object
    async fetchAccountManagerName(userId, type) {
        try {
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            
            if (userName && userName.trim() !== '') {
                // Update the pill with the actual name
                if (type === 'included') {
                    const pillIndex = this.includedAccountManagerPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedAccountManagerPills[pillIndex].name = userName;
                        this.includedAccountManagerPills = [...this.includedAccountManagerPills]; // Force re-render
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedAccountManagerPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedAccountManagerPills[pillIndex].name = userName;
                        this.excludedAccountManagerPills = [...this.excludedAccountManagerPills]; // Force re-render
                    }
                }
            } else {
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
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            
            if (userName && userName.trim() !== '') {
                // Update the pill with the actual name
                if (type === 'included') {
                    const pillIndex = this.includedCSRPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedCSRPills[pillIndex].name = userName;
                        this.includedCSRPills = [...this.includedCSRPills]; // Force re-render
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedCSRPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedCSRPills[pillIndex].name = userName;
                        this.excludedCSRPills = [...this.excludedCSRPills]; // Force re-render
                    }
                }
            } else {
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
                        this.excludedCSRPills = [...this.excludedCSRPills];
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
            smsRecipientType: '',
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

        // Validate that execution time is not in the past
        if (this.executionTime) {
            try {
                const selectedDateTime = new Date(this.executionTime);
                const currentDateTime = new Date();
                
                // Check if the date is valid
                if (isNaN(selectedDateTime.getTime())) {
                    this.fieldErrors.executionTime = 'Please enter a valid date and time';
                    errorMessages.push('• Please enter a valid date and time');
                    hasErrors = true;
                } 
                /* Commented out because we don't want to validate the execution time
                /*else {
                    const minimumBuffer = 5 * 60 * 1000; // 5 minutes in milliseconds
                    
                    if (selectedDateTime <= currentDateTime) {
                        this.fieldErrors.executionTime = 'Execution time must be in the future';
                        errorMessages.push('• Execution time must be in the future');
                        hasErrors = true;
                    } else if (selectedDateTime.getTime() - currentDateTime.getTime() < minimumBuffer) {
                        this.fieldErrors.executionTime = 'Execution time must be at least 5 minutes in the future';
                        errorMessages.push('• Execution time must be at least 5 minutes in the future');
                        hasErrors = true;
                    }
                }
                    */
            } catch (error) {
                console.error('Error validating execution time:', error);
                this.fieldErrors.executionTime = 'Please enter a valid date and time';
                errorMessages.push('• Please enter a valid date and time');
                hasErrors = true;
            }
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

        if (this.enableSMS && !this.smsRecipientType) {
            this.fieldErrors.smsRecipientType = 'Recipient Type is required when SMS is enabled.';
            errorMessages.push('• Recipient Type is required when SMS is enabled');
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
            
            // Expand and scroll to sections with errors
            this.expandErrorSections();
        }

        return hasErrors;
    }

    // Expand and scroll to the first section that has errors
    expandErrorSections() {
        setTimeout(() => {
            // Check which section has the first error and expand it
            let firstErrorSection = null;

            // Check Basic Info Section (lifecycleStage, executionTime)
            if (this.fieldErrors.lifecycleStage || this.fieldErrors.executionTime) {
                firstErrorSection = this.template.querySelector('c-ri-_-basic-info-section');
                if (firstErrorSection && firstErrorSection.expandAndScroll) {
                    firstErrorSection.expandAndScroll();
                }
                return; // Exit after handling first section
            }

            // Check Communication Types Section (communicationTypes, emailTemplate, smsTemplate, smsRecipientType, taskSubject)
            if (this.fieldErrors.communicationTypes || this.fieldErrors.emailTemplate || 
                this.fieldErrors.smsTemplate || this.fieldErrors.smsRecipientType || this.fieldErrors.taskSubject) {
                firstErrorSection = this.template.querySelector('c-ri-_-communication-types-section');
                if (firstErrorSection && firstErrorSection.expandAndScroll) {
                    firstErrorSection.expandAndScroll();
                }
                return; // Exit after handling first section
            }
        }, 100);
    }

    // Auto-generate automation name (only if not manually provided)
    async computeAutomationName() {
        // Only auto-generate if automation name is not manually provided
        if (!this.automationName || this.automationName.trim() === '') {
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
    }

    // Removed automatic lifecycle-based condition prefilling
    // Users now manually build conditions using the condition builder

    // Save automation
    async handleSave() {
        this.isSaving = true;

        const hasErrors = this.validateForm();
        if (hasErrors) {
            this.isSaving = false;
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
                period: this.period,
                subMenu: this.subMenu,
                scheduleFrequency: this.scheduleFrequency,
                executionTime: this.executionTime,
                isActive: this.isActive,
                description: this.description,
                ownerId: this.ownerId,
                automationType: this.automationType,
                targetAgencies: this.targetAgencies,
                targetProducers: this.targetProducers,
                whereClause: finalWhereClause,

                enableEmail: this.enableEmail,
                emailTemplateId: this.emailTemplateId,
                emailSenderType: this.emailSenderType,
                emailRecipientType: this.emailRecipientType,
                emailContactField: this.emailContactField,
                enableSMS: this.enableSMS,
                smsTemplate: this.smsTemplate,
                smsRecipientType: this.smsRecipientType,
                smsCustomMessage: this.smsCustomMessage,
                enableTask: this.enableTask,
                taskSubject: this.taskSubject,
                taskType: this.taskType,
                taskPriority: this.taskPriority,
                taskAssigneeType: this.taskAssigneeType,
                taskAssigneeQueue: this.taskAssigneeQueue,
                taskRecordType: this.taskRecordType,
                taskDescription: this.taskDescription,
                taskDueDateValue: this.taskDueDateValue,
                taskDueDateLiteral: this.taskDueDateLiteral,
                taskDynamicDays: this.taskDynamicDays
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
            const result = await checkDuplicateAutomation({
                targetObject: this.targetObject,
                whereClause: this.whereClause,
                lifecycleStage: this.lifecycleStage,
                enableEmail: this.enableEmail,
                enableSMS: this.enableSMS,
                enableTask: this.enableTask,
                excludeAutomationId: this.isEditing ? this.editingAutomationId : null,
                targetAgencies: this.targetAgencies?.length ? this.targetAgencies : null,
                targetProducers: this.targetProducers?.length ? this.targetProducers : null,
                ownerId: this.ownerId || null
            });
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
            message += `   Created: ${new Date(duplicate.createdDate).toLocaleDateString('en-US', { timeZone: 'America/New_York' })} EST\n\n`;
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
                period: this.period,
                subMenu: this.subMenu,
                scheduleFrequency: this.scheduleFrequency,
                executionTime: this.executionTime,
                isActive: this.isActive,
                description: this.description,
                ownerId: this.ownerId,
                automationType: this.automationType,
                targetAgencies: this.targetAgencies,
                targetProducers: this.targetProducers,
                whereClause: finalWhereClause,

                enableEmail: this.enableEmail,
                emailTemplateId: this.emailTemplateId,
                emailSenderType: this.emailSenderType,
                emailRecipientType: this.emailRecipientType,
                emailContactField: this.emailContactField,
                enableSMS: this.enableSMS,
                smsTemplate: this.smsTemplate,
                smsRecipientType: this.smsRecipientType,
                smsCustomMessage: this.smsCustomMessage,
                enableTask: this.enableTask,
                taskSubject: this.taskSubject,
                taskType: this.taskType,
                taskPriority: this.taskPriority,
                taskAssigneeType: this.taskAssigneeType,
                taskAssigneeQueue: this.taskAssigneeQueue,
                taskDescription: this.taskDescription,
                taskDueDateValue: this.taskDueDateValue,
                taskDueDateLiteral: this.taskDueDateLiteral,
                taskDynamicDays: this.taskDynamicDays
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
        this.period = '';
        this.subMenu = '';
        this.scheduleFrequency = 'Daily';
        this.executionTime = '';
        this.isActive = true;
        this.description = '';
        this.ownerId = userId; // Reset to current user
        
        // Reset template loading flag
        this._hasLoadedFilteredTemplates = false;
        this.whereClause = '';
        this.conditionValidationMessage = '';
        this.conditionValidationVariant = '';
        this.duplicateCheckResult = null;
        this.recordName = '';
        this.enableEmail = false;
        this.enableSMS = false;
        this.enableTask = false;
        this.emailTemplateId = '';
        this.emailSenderType = 'DoNotReply';
        this.emailRecipientType = 'Primary Contact';
        this.emailContactField = '';
        this.smsTemplate = '';
        this.smsRecipientType = this.defaultSmsRecipientType;
        this.smsCustomMessage = '';
        this.taskSubject = '';
        this.taskType = 'Call';
        this.taskPriority = 'Normal';
        this.taskDueDateValue = '';
        this.taskDueDateLiteral = '';
        this.taskDynamicDays = '';
        this.taskAssigneeType = 'Record Owner';
        this.taskAssigneeQueue = '';
        this.taskRecordType = '';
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

    // Load email templates
    async loadEmailTemplates() {
        try {
            console.log('%c=== LOADING EMAIL TEMPLATES ===', 'color: blue; font-weight: bold');
            console.log('Lifecycle Stage:', this.lifecycleStage);
            
            // Use lifecycle filtering when provided; otherwise fallback to public templates
            if (this.lifecycleStage) {
                console.log('%cFiltering templates by lifecycle stage:', 'color: green', this.lifecycleStage);
                this.emailTemplates = await getEmailTemplatesByLifecycle({ lifecycleStage: this.lifecycleStage });
                console.log('%c✓ Loaded filtered templates:', 'color: green; font-weight: bold', this.emailTemplates.length);
                console.log('Template names:', this.emailTemplates.map(t => t.label).join(', '));
                
                // Apply merge field filtering
                await this.filterEmailTemplatesByMergeFields();
            }
        } catch (error) {
            console.error('%c✗ Error loading email templates:', 'color: red; font-weight: bold', error);
        }
    }

    // Load SMS templates filtered by lifecycle stage
    async loadSMSTemplates() {
        try {
            // Filter SMS templates by lifecycle stage (folder)
            // Use 'Custom' as default if lifecycle stage is empty
            const folder = this.lifecycleStage || 'Custom';
            const templates = await getSMSTemplates({ folder: folder });
            
            // Force reactivity update
            this.smsTemplates = [...templates];
            
            // Clear the selected template if it's not in the new list
            if (this.smsTemplate) {
                const templateExists = this.smsTemplates.some(t => t.value === this.smsTemplate);
                if (!templateExists) {
                    this.smsTemplate = '';
                }
            }
        } catch (error) {
            console.error('Error loading SMS templates:', error);
            this.smsTemplates = [];
        }
    }

    // Open SMS Template Builder Modal
    handleOpenSmsTemplateBuilder() {
        this.smsTemplateBuilderRecipientType = this.smsRecipientType || 'Account';
        this.smsTemplateBuilderTargetObjectType = this.targetObject || 'VRNA__Policy__c';
        // Clear any previous SMS template validation error while user is creating a new one
        if (this.fieldErrors.smsTemplate) {
            this.fieldErrors.smsTemplate = '';
        }
        this.showSmsTemplateBuilderModal = true;
    }

    // Close SMS Template Builder Modal
    handleCloseSmsTemplateBuilder() {
        this.showSmsTemplateBuilderModal = false;
    }

    // Handle SMS template created/updated
    async handleSmsTemplateRefreshed(event) {
        
        // Close the modal first
        this.showSmsTemplateBuilderModal = false;
        
        // If a new template was created, add it to the list immediately
        if (event.detail && event.detail.templateId && event.detail.templateName) {
            const newTemplate = {
                value: event.detail.templateId,
                label: event.detail.templateName,
                body: event.detail.body || '' // Include body if available
            };
            
            
            // Check if template already exists in the list
            const existingIndex = this.smsTemplates.findIndex(t => t.value === newTemplate.value);
            
            if (existingIndex >= 0) {
                // Update existing template
                this.smsTemplates[existingIndex] = newTemplate;
            } else {
                // Add new template to the list
                this.smsTemplates = [...this.smsTemplates, newTemplate];
            }
            
            // Sort templates alphabetically by label
            this.smsTemplates.sort((a, b) => a.label.localeCompare(b.label));
            
            // Select the newly created template
            this.smsTemplate = event.detail.templateId;
            // Clear validation error when template is auto-selected
            if (this.fieldErrors.smsTemplate) {
                this.fieldErrors.smsTemplate = '';
            }
            // Also clear Lightning combobox validity state
            const commSection = this.template.querySelector(
                'c-ri-_-communication-types-section[data-communication-section]'
            );
            if (commSection && commSection.resetSmsTemplateValidity) {
                commSection.resetSmsTemplateValidity();
            }
        }
    }

    // Handle SMS template preview
    async handlePreviewSmsTemplate() {
        // Prevent event from bubbling up to accordion header
        if (event) {
            event.stopPropagation();
        }
        
        if (!this.smsTemplate) {
            this.showToast('Error', 'Please select an SMS template to preview', 'error');
            return;
        }

        try {
            // Prefer explicit recordId when provided; otherwise, use a sample record
            // based on the current condition + targeting, similar to email preview.
            let previewRecordId = this.recordId;
            if (!previewRecordId && this.targetObject && this.whereClause) {
                try {
                    previewRecordId = await getSampleRecordIdForCondition({
                        targetObject: this.targetObject,
                        whereClause: this.whereClause,
                        targetAgencies: this.targetAgencies,
                        targetProducers: this.targetProducers,
                        ownerId: this.ownerId
                    });
                } catch (e) {
                    // Fallback silently if no sample record can be found
                }
            }

            const preview = await getSMSTemplatePreviewWithRecipient({ 
                templateId: this.smsTemplate,
                recordId: previewRecordId,
                recipientType: this.smsRecipientType || 'Primary Contact'
            });
            
            // Store the preview data in the same structure as email
            const selectedTemplate = this.smsTemplates.find(t => t.value === this.smsTemplate);
            this.selectedTemplatePreview = {
                templateName: selectedTemplate ? selectedTemplate.label : 'SMS Template',
                subject: 'SMS Message', // For consistency with email template
                body: preview,
                recipientType: this.smsRecipientType || 'Primary Contact',
                recipientName: '', // Will be populated if needed
                recipientEmail: '' // Will be populated if needed
            };
            
            this.previewType = 'sms';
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
            }, 10);
            
        } catch (error) {
            console.error('Error previewing SMS template:', error);
            this.showToast('Error', 'Failed to preview SMS template', 'error');
        } finally {
            // Clear the loading state in the communication types section
            this.clearSmsPreviewLoadingState();
        }
    }

    clearSmsPreviewLoadingState() {
        // Find the communication types section and clear its SMS loading state
        const communicationSection = this.template.querySelector('[data-communication-section]');
        if (communicationSection && communicationSection.clearSmsPreviewLoading) {
            communicationSection.clearSmsPreviewLoading();
        }
    }

    // Load field options for the target object
    async loadPolicyFields(targetObject = 'VRNA__Policy__c') {
        try {
            
            // Clear existing options first to ensure fresh data
            this.policyFieldOptions = [];
            
            // Call the Apex method with the target object
            const fieldOptions = await getFieldOptions({ targetObject: targetObject });
            
            this.policyFieldOptions = fieldOptions;
            
            // The server now provides all field information dynamically
            // We only need to add specific configurations for special field types
            
            // Update existing fields that should be user fields (lookup to User object)
            const userFieldConfigs = {
                'VRNA__Account_Manager__c': {
                    isUserField: true,
                    lookupObject: 'User'
                },
                'VRNA__Primary_Producer__c': {
                    isUserField: true,
                    lookupObject: 'User'
                },
                'Customer_Service_Representative__c': {
                    isUserField: true,
                    lookupObject: 'User'
                },
                'CL_Account_Manager__c': {
                    isUserField: true,
                    lookupObject: 'User'
                },
                'Trucking_Account_Manager__c': {
                    isUserField: true,
                    lookupObject: 'User'
                },
                'VRNA__Primary_EB_Producer__c': {
                    isUserField: true,
                    lookupObject: 'User'
                },
                'OwnerId': {
                    isUserField: true,
                    lookupObject: 'User'
                }
            };
            
            // Update existing fields that should be lookup fields (non-User)
            const lookupFieldConfigs = {
                'VRNA__Account__c': {
                    isLookup: true,
                    lookupObject: 'Account'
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
            
            // Log specific field configurations for debugging
            this.logFieldConfigurations();
        } catch (error) {
            console.error('Error loading policy field options:', error);
            this.showToast('Error', 'Failed to load field options', 'error');
        }
    }

    // Debug method to log field configurations
    logFieldConfigurations() {
        
        // Check for specific fields mentioned in the user's issues
        const fieldsToCheck = [
            'VRNA__Branch__c',
            'VRNA__Department__c', 
            'VRNA__Policy_Type__c',
            'CCV_Policy__c',
            'VRNA__House__c',
            'VRNA__Effective_Date__c',
            'VRNA__Risk_State__c',
            'VRNA__Status__c',
            'VRNA__Policy_Number__c'
        ];
        
        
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
            if (fieldMeta) {
                copy[idx].dataType = fieldMeta.dataType;
                copy[idx].inputType = fieldMeta.inputType;
                copy[idx].picklistValues = fieldMeta.picklistValues || [];
                copy[idx].isBoolean = fieldMeta.dataType === 'Boolean';
                copy[idx].isPicklist = fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type' || fieldMeta.isRecordType;
                copy[idx].isDate = fieldMeta.dataType === 'Date' || fieldMeta.dataType === 'DateTime';
                copy[idx].isUserField = fieldMeta.isUserField || false;
                copy[idx].isLookup = fieldMeta.dataType === 'Lookup' || fieldMeta.dataType === 'Reference';
                copy[idx].lookupObject = fieldMeta.referenceTo || fieldMeta.lookupObject;
                copy[idx].isRecordType = fieldMeta.isRecordType || false;
                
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
            } else {
                copy[idx].value = event.detail.value;
            }
            // When user manually changes the date input, clear the literal combobox
            if (copy[idx].isDate) {
                copy[idx].dateLiteralValue = '';
                copy[idx].showDynamicDays = false;
                copy[idx].dynamicDays = '';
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
            copy[idx].dateLiteralValue = selectedValue;
            if (selectedValue === 'TODAY') {
                // Set the date input to today's date
                const today = new Date();
                const yyyy = today.getFullYear();
                const mm = String(today.getMonth() + 1).padStart(2, '0');
                const dd = String(today.getDate()).padStart(2, '0');
                copy[idx].value = `${yyyy}-${mm}-${dd}`;
                copy[idx].showDynamicDays = false;
                copy[idx].dynamicDays = '';
            } else if (selectedValue === 'BEFORE' || selectedValue === 'AFTER') {
                // Clear the date input; days input will set the WHERE clause value
                copy[idx].value = '';
                copy[idx].showDynamicDays = true;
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
            // Only update dynamicDays — don't touch row.value (date input stays blank)
            copy[idx].dynamicDays = days;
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
            
            // Handle the recordId structure
            if (event.detail.recordId) {
                const userId = event.detail.recordId;
                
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
                    } else {
                        // For multi-select mode (IN or NOT IN), add to the list
                        copy[idx].selectedUsers = [...copy[idx].selectedUsers, newUser];
                    }
                    
                    // Fetch the actual user name
                    this.fetchUserNameForCondition(userId, idx);
                } else {
                    // User already exists in the list, skip
                }
            }
            
            // Also handle the value array if it exists
            const selectedRecords = event.detail.value || [];
            
            if (selectedRecords.length > 0) {
                selectedRecords.forEach(user => {
                    
                    // Try different ways to get the user name and ID
                    const userName = user.fields?.Name?.value || user.Name || user.label || user.displayValue || 'Unknown User';
                    const userId = user.Id || user.value || user.recordId;
                    
                    
                    if (userId && !copy[idx].selectedUsers.find(user => user.id === userId)) {
                        const newUser = {
                            id: userId,
                            name: userName
                        };
                        
                        // For single-select mode (= or !=), replace the existing user
                        if (!copy[idx].isMultiSelect) {
                            copy[idx].selectedUsers = [newUser];
                        } else {
                            // For multi-select mode (IN or NOT IN), add to the list
                            copy[idx].selectedUsers = [...copy[idx].selectedUsers, newUser];
                        }
                    } else {
                        // User already exists in the list, skip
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
                    } else {
                        copy[idx].selectedLookupRecords = [...copy[idx].selectedLookupRecords, newRecord];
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
            
            // Ensure selectedLookupRecords is initialized
            if (!copy[idx].selectedLookupRecords) {
                copy[idx].selectedLookupRecords = [];
            }
            
            if (selectedRecords.length > 0) {
                // For single-select mode, only process the first record
                const recordsToProcess = copy[idx].isMultiSelect ? selectedRecords : [selectedRecords[0]];
                
                recordsToProcess.forEach(record => {
                    
                    // Try different ways to get the record name and ID
                    const recordName = record.fields?.Name?.value || record.Name || record.label || record.displayValue || 'Unknown Record';
                    const recordId = record.Id || record.value || record.recordId;
                    
                    
                    if (recordId && !copy[idx].selectedLookupRecords.find(record => record.id === recordId)) {
                        const newRecord = {
                            id: recordId,
                            name: recordName
                        };
                        
                        // For single-select mode (= or !=), replace the existing record
                        if (!copy[idx].isMultiSelect) {
                            copy[idx].selectedLookupRecords = [newRecord];
                        } else {
                            // For multi-select mode (IN or NOT IN), add to the list
                            copy[idx].selectedLookupRecords = [...copy[idx].selectedLookupRecords, newRecord];
                        }
                    } else {
                        // Record already exists in the list, skip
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
            copy[idx].selectedLookupRecords = copy[idx].selectedLookupRecords.filter(record => record.id !== recordId);
            copy[idx].value = '';
            
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }

    // Fetch user name for condition rows
    async fetchUserNameForCondition(userId, rowIndex) {
        try {
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            
            if (userName && userName.trim() !== '') {
                // Update the user with the actual name
                const copy = [...this.conditionRows];
                const userIndex = copy[rowIndex].selectedUsers.findIndex(user => user.id === userId);
                if (userIndex !== -1) {
                    copy[rowIndex].selectedUsers[userIndex].name = userName;
                    this.conditionRows = copy;
                }
            } else {
                // User name not found or empty, keep existing name
            }
        } catch (error) {
            console.error('Error fetching user name for condition:', error);
        }
    }
    
    // Fetch lookup record name for condition rows
    async fetchLookupRecordNameForCondition(recordId, rowIndex) {
        try {
            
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
            
            if (recordName && recordName.trim() !== '') {
                // Update the record with the actual name
                const copy = [...this.conditionRows];
                const recordIndex = copy[rowIndex].selectedLookupRecords.findIndex(record => record.id === recordId);
                if (recordIndex !== -1) {
                    copy[rowIndex].selectedLookupRecords[recordIndex].name = recordName;
                    this.conditionRows = copy;
                }
            } else {
                // Record name not found or empty, keep existing name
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
        if (fieldType === 'Lookup' || fieldType === 'Reference' || 
            fieldType === 'LOOKUP' || fieldType === 'REFERENCE') {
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
            case 'BOOLEAN':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' }
                ];
            case 'Date':
            case 'DATE':
            case 'DateTime':
            case 'DATETIME':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' },
                    { label: '>', value: '>' },
                    { label: '<', value: '<' },
                    { label: '>=', value: '>=' },
                    { label: '<=', value: '<=' }
                ];
            case 'Number':
            case 'NUMBER':
            case 'Currency':
            case 'CURRENCY':
            case 'Double':
            case 'DOUBLE':
            case 'Integer':
            case 'INTEGER':
            case 'Percent':
            case 'PERCENT':
                return [
                    { label: '=', value: '=' },
                    { label: '!=', value: '!=' },
                    { label: '>', value: '>' },
                    { label: '<', value: '<' },
                    { label: '>=', value: '>=' },
                    { label: '<=', value: '<=' }
                ];
            case 'Lookup':
            case 'LOOKUP':
            case 'Reference':
            case 'REFERENCE':
            case 'Picklist':
            case 'PICKLIST':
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
            { label: 'Before', value: 'BEFORE' },
            { label: 'After', value: 'AFTER' }
            // { label: 'Yesterday', value: 'YESTERDAY' },
            // { label: 'Tomorrow', value: 'TOMORROW' },
            // { label: 'Last Week', value: 'LAST_WEEK' },
            // { label: 'This Week', value: 'THIS_WEEK' },
            // { label: 'Next Week', value: 'NEXT_WEEK' },
            // { label: 'Last Month', value: 'LAST_MONTH' },
            // { label: 'This Month', value: 'THIS_MONTH' },
            // { label: 'Next Month', value: 'NEXT_MONTH' },
            // { label: 'Last 90 Days', value: 'LAST_90_DAYS' },
            // { label: 'Next 90 Days', value: 'NEXT_90_DAYS' },
            // { label: 'Last 7 Days', value: 'N_DAYS_AGO:7' },
            // { label: 'Last 30 Days', value: 'N_DAYS_AGO:30' },
            // { label: 'Last 60 Days', value: 'N_DAYS_AGO:60' },
            // { label: 'Last 1 Week', value: 'N_WEEKS_AGO:1' },
            // { label: 'Last 2 Weeks', value: 'N_WEEKS_AGO:2' },
            // { label: 'Last 1 Month', value: 'N_MONTHS_AGO:1' },
            // { label: 'Last 3 Months', value: 'N_MONTHS_AGO:3' },
            // { label: 'Last 6 Months', value: 'N_MONTHS_AGO:6' },
            // { label: 'Last 1 Quarter', value: 'N_QUARTERS_AGO:1' },
            // { label: 'Last 2 Quarters', value: 'N_QUARTERS_AGO:2' },
            // { label: 'Last 1 Year', value: 'N_YEARS_AGO:1' },
            // { label: 'Last 2 Years', value: 'N_YEARS_AGO:2' },
            // { label: 'This Quarter', value: 'THIS_QUARTER' },
            // { label: 'Last Quarter', value: 'LAST_QUARTER' },
            // { label: 'Next Quarter', value: 'NEXT_QUARTER' },
            // { label: 'This Year', value: 'THIS_YEAR' },
            // { label: 'Last Year', value: 'LAST_YEAR' },
            // { label: 'Next Year', value: 'NEXT_YEAR' },
            // { label: 'This Fiscal Quarter', value: 'THIS_FISCAL_QUARTER' },
            // { label: 'Last Fiscal Quarter', value: 'LAST_FISCAL_QUARTER' },
            // { label: 'Next Fiscal Quarter', value: 'NEXT_FISCAL_QUARTER' },
            // { label: 'This Fiscal Year', value: 'THIS_FISCAL_YEAR' },
            // { label: 'Last Fiscal Year', value: 'LAST_FISCAL_YEAR' },
            // { label: 'Next Fiscal Year', value: 'NEXT_FISCAL_YEAR' }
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
        
        // Check for dynamic date patterns
        const patterns = [
            /^TODAY_PLUS_\d+$/,       // TODAY_PLUS_5
            /^TODAY_MINUS_\d+$/,      // TODAY_MINUS_5
            /^BEFORE_\d+$/,           // BEFORE_60
            /^AFTER_\d+$/,            // AFTER_3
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
            const needsQuotes = (typeLabel === 'String' || typeLabel === 'STRING' || typeLabel === 'Picklist' || typeLabel === 'PICKLIST' || typeLabel === 'Record Type' || typeLabel === 'Email' || typeLabel === 'EMAIL' || typeLabel === 'Phone' || typeLabel === 'PHONE' || row.isRecordType);

            let valForSoql = rawVal;
            
            // Special handling for RecordTypeId field
            if (row.field === 'RecordTypeId' || row.isRecordType) {
                if (op === 'IN' || op === 'NOT IN') {
                    if (rawVal && rawVal.trim() !== '') {
                        // For RecordTypeId, the value should be comma-separated quoted values
                        // Strip any existing quotes first to avoid double-quoting
                        const cleanedVal = rawVal.replace(/['"]/g, '');
                        if (cleanedVal.includes(',')) {
                            // Split by comma, trim each value, quote each, and rejoin
                            const quotedValues = cleanedVal.split(',').map(v => `'${v.trim()}'`).join(',');
                            valForSoql = `(${quotedValues})`;
                        } else {
                            valForSoql = `('${cleanedVal.trim()}')`;
                        }
                    } else {
                        // Empty selection
                        if (op === 'IN') {
                            valForSoql = "('')"; // No records will match
                        } else {
                            valForSoql = "('')"; // All records will match (NOT IN empty set)
                        }
                    }
                } else if (op === '=' || op === '!=') {
                    // For single value operators, always quote RecordTypeId
                    // Strip any existing quotes first to avoid double-quoting
                    const cleanedVal = rawVal.replace(/['"]/g, '');
                    valForSoql = `'${cleanedVal}'`;
                }
            } else if (row.isUserField) {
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
            } else if (row.isLookup && (op === '=' || op === '!=')) {
                if (row.selectedLookupRecords && row.selectedLookupRecords.length > 0) {
                    // Use the first record for single-select operators
                    valForSoql = `'${row.selectedLookupRecords[0].id}'`;
                } else {
                    valForSoql = "''"; // Empty string for no selection
                }
            } else if ((typeLabel === 'Lookup' || typeLabel === 'Picklist' || typeLabel === 'Record Type') && (op === 'IN' || op === 'NOT IN')) {
                if (rawVal && rawVal.trim() !== '') {
                    // For lookup/picklist fields, the value should be comma-separated quoted values
                    // Strip any existing quotes first to avoid double-quoting
                    const cleanedVal = rawVal.replace(/['"]/g, '');
                    if (cleanedVal.includes(',')) {
                        // Split by comma, trim each value, quote each, and rejoin
                        const quotedValues = cleanedVal.split(',').map(v => `'${v.trim()}'`).join(',');
                        valForSoql = `(${quotedValues})`;
                    } else {
                        valForSoql = `('${cleanedVal.trim()}')`;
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
                // Handle DateTime values - SOQL DateTime fields are NEVER quoted
                
                // Build WHERE value from BEFORE/AFTER + dynamicDays, or keep literal as-is
                if ((row.dateLiteralValue === 'BEFORE' || row.dateLiteralValue === 'AFTER') && row.dynamicDays) {
                    const days = Math.abs(parseInt(row.dynamicDays, 10));
                    if (!isNaN(days) && days > 0) {
                        valForSoql = `${row.dateLiteralValue}_${days}`;
                    } else {
                        valForSoql = 'TODAY';
                    }
                } else if (valForSoql && this.isDateLiteral(valForSoql)) {
                    // Date literal (TODAY, BEFORE_60, AFTER_3, etc.) - keep as-is, Apex will handle
                    valForSoql = valForSoql;
                } else if (valForSoql && /^\d{4}-\d{2}-\d{2}$/.test(valForSoql)) {
                    // Exact date selected for DateTime field
                    if (op === '=') {
                        // Convert to day range (start of day to start of next day)
                        const startOfDay = `${valForSoql}T00:00:00Z`;
                        const date = new Date(valForSoql + 'T00:00:00Z');
                        date.setUTCDate(date.getUTCDate() + 1);
                        const nextDay = date.toISOString().split('T')[0];
                        const startOfNextDay = `${nextDay}T00:00:00Z`;
                        
                        // Create range condition
                        const rangeCondition = `${row.field} >= ${startOfDay} AND ${row.field} < ${startOfNextDay}`;
                        parts.push(rangeCondition);
                        
                        // Add logical operator if needed
                        if (i < this.conditionRows.length - 1 && row.logicalOperator) {
                            const nextRow = this.conditionRows[i + 1];
                            if (nextRow.field && nextRow.operator) {
                                parts.push(row.logicalOperator);
                            }
                        }
                        continue; // Skip normal push
                    } else {
                        // For other operators (>, <, >=, <=), use start of day
                        valForSoql = `${valForSoql}T00:00:00Z`;
                    }
                } else if (valForSoql && /\d{4}-\d{2}-\d{2}T\d{2}:\d{2}/.test(valForSoql)) {
                    // Exact datetime with time - format properly
                    if (!valForSoql.includes(':00:')) {
                        valForSoql = `${valForSoql}:00`;
                    }
                    if (!valForSoql.endsWith('Z')) {
                        valForSoql = `${valForSoql}Z`;
                    }
                    valForSoql = valForSoql;
                } else if (valForSoql) {
                    // Other format
                    valForSoql = valForSoql;
                }
            } else if (typeLabel === 'Date') {
                // Handle Date values - same as DateTime for dynamic days
                
                // Build WHERE value from BEFORE/AFTER + dynamicDays, or keep literal as-is
                if ((row.dateLiteralValue === 'BEFORE' || row.dateLiteralValue === 'AFTER') && row.dynamicDays) {
                    const days = Math.abs(parseInt(row.dynamicDays, 10));
                    if (!isNaN(days) && days > 0) {
                        valForSoql = `${row.dateLiteralValue}_${days}`;
                    } else {
                        valForSoql = 'TODAY';
                    }
                } else if (valForSoql && this.isDateLiteral(valForSoql)) {
                    // Date literal (TODAY, BEFORE_60, AFTER_3, etc.) - keep as-is
                    valForSoql = valForSoql;
                } else {
                    // Regular date value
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

            console.log(`Row ${i} - Final valForSoql: ${valForSoql}`);
            console.log(`Row ${i} - Building part: ${row.field} ${op} ${valForSoql}`);

            // Build the condition part
            let conditionPart;
            if (op === 'NOT LIKE') {
                // Special handling for NOT LIKE - must wrap in parentheses for SOQL
                conditionPart = `(NOT ${row.field} LIKE ${valForSoql})`;
            } else {
                conditionPart = `${row.field} ${op} ${valForSoql}`;
            }
            
            parts.push(conditionPart);
            
            // Add logical operator if there's a next row and current row has a logical operator
            if (i < this.conditionRows.length - 1 && row.logicalOperator) {
                const nextRow = this.conditionRows[i + 1];
                if (nextRow.field && nextRow.operator) {
                    parts.push(row.logicalOperator);
                }
            }
        }
        
        // Join all parts with spaces
        this.whereClause = parts.join(' ');
        
        console.log('=== syncConditionFromRows END ===');
        console.log('Built whereClause:', this.whereClause);
        console.log('=== END ===');
    }

    // Lifecycle methods
    async connectedCallback() {
        this.userTimezone = Intl.DateTimeFormat().resolvedOptions().timeZone;
        
        // Only load non-template data initially
        await Promise.all([
            this.loadPolicyFields(this.targetObject),
            this.loadTaskRecordTypeOptions()
        ]);
        
        // Load record name if recordId is provided
        if (this.recordId) {
            await this.loadRecordName();
        }
    }
    
    /**
     * @description Sets default values from lifecycle view and preloads templates
     */
    async setDefaultsFromLifecycleView() {
        // Prefill communication type toggle if selected from dropdown
        if (this.defaultCommunicationType) {
            this.enableEmail = this.defaultCommunicationType === 'Email';
            this.enableSMS = this.defaultCommunicationType === 'SMS';
            this.enableTask = this.defaultCommunicationType === 'Task';
        }

        // Only set remaining defaults if we have lifecycle stage
        if (!this.defaultLifecycleStage) {
            return;
        }
        
        // Set lifecycle stage
        this.lifecycleStage = this.defaultLifecycleStage;

        // Set period if provided from sidebar path
        if (this.defaultPeriod) {
            this.period = this.defaultPeriod;
        }

        // Set sub-menu if provided from sidebar path
        if (this.defaultSubMenu) {
            this.subMenu = this.defaultSubMenu;
        }
        
        // When coming from lifecycle view, immediately load lifecycle-filtered templates
        // so email/SMS template picklists are populated on first open.
        this._hasLoadedFilteredTemplates = false;
        await Promise.all([
            this.loadEmailTemplates(),
            this.loadSMSTemplates()
        ]);
        this._hasLoadedFilteredTemplates = true;
    }

    async loadTaskRecordTypeOptions() {
        try {
            const options = await getTaskRecordTypeOptions();
            this.taskRecordTypeOptions = options.map(opt => ({
                label: opt.label,
                value: opt.value
            }));
        } catch (error) {
            console.error('Error loading task record type options:', error);
            this.taskRecordTypeOptions = [];
        }
    }

    // Watch for modal visibility changes and apply defaults from lifecycle view
    renderedCallback() {
        if (this.showModal) {
            // Apply lifecycle defaults once each time the modal is opened for a new automation
            if (!this.isEditing && !this.editingAutomationId && (this.defaultLifecycleStage || this.defaultCommunicationType) && !this._hasSetDefaults) {
                this.setDefaultsFromLifecycleView();
                this._hasSetDefaults = true;
            }

            if (!this._modalRenderedOnce) {
                this._modalRenderedOnce = true;
            }

            this.template.host.setAttribute('data-modal-open', 'true');
            setTimeout(() => {
                const modal = this.template.querySelector('.slds-modal');
                if (modal) {
                    modal.classList.add('slds-fade-in-open');
                }
            }, 10);

            this.initializeAccordionState();
        } else {
            this.template.host.removeAttribute('data-modal-open');
            // Allow defaults to be reapplied next time the modal is opened from lifecycle
            this._hasSetDefaults = false;
        }

        if (this.showRecordsModal) {
            // Add the show class after a brief delay to trigger the animation
            setTimeout(() => {
                const slidingPanel = this.template.querySelector('.sliding-panel-right');
                if (slidingPanel) {
                    slidingPanel.classList.add('show');
                }
            }, 10);
        }
    }

    // Initialize accordion state
    initializeAccordionState() {
        this.accordionState = {
            basicInfo: false,
            agentFiltering: false,
            communicationTypes: false,
            conditionBuilder: false
        };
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

    // Template validation methods
    async validateEmailTemplateSelection() {
        try {
            if (!this.emailTemplateId || !this.targetObject) {
                this.emailTemplateWarning = '';
                return;
            }

            const warning = await validateEmailTemplate({
                templateId: this.emailTemplateId,
                recipientType: this.emailRecipientType || 'Primary Contact',
                targetObject: this.targetObject
            });

            this.emailTemplateWarning = warning || '';
        } catch (error) {
            console.error('Error validating email template:', error);
            this.emailTemplateWarning = '';
        }
    }

    async validateSMSTemplateSelection() {
        try {
            if (!this.smsTemplate || !this.targetObject) {
                this.smsTemplateWarning = '';
                return;
            }

            const warning = await validateSMSTemplate({
                templateId: this.smsTemplate,
                recipientType: this.smsRecipientType || 'Contact Mobile',
                targetObject: this.targetObject
            });

            this.smsTemplateWarning = warning || '';
        } catch (error) {
            console.error('Error validating SMS template:', error);
            this.smsTemplateWarning = '';
        }
    }

    // Filter email templates based on merge field compatibility
    async filterEmailTemplatesByMergeFields() {
        try {
            if (!this.targetObject || !this.emailRecipientType || this.emailTemplates.length === 0) {
                // No filtering criteria, show all templates
                this.filteredEmailTemplates = [...this.emailTemplates];
                return;
            }

            console.log('Filtering email templates - Recipient:', this.emailRecipientType, 'Target:', this.targetObject);

            // Convert template list to the format expected by Apex
            const templateList = this.emailTemplates.map(template => ({
                label: template.label,
                value: template.value
            }));

            // Call Apex method to filter templates
            const filtered = await filterCompatibleEmailTemplates({
                templates: templateList,
                recipientType: this.emailRecipientType,
                targetObject: this.targetObject
            });

            this.filteredEmailTemplates = this.emailTemplates.filter(template => 
                filtered.some(f => f.value === template.value)
            );

            console.log('Filtered templates:', this.filteredEmailTemplates.length, 'of', this.emailTemplates.length);

            // If current selected template is filtered out, clear it and show warning
            if (this.emailTemplateId && !this.filteredEmailTemplates.some(t => t.value === this.emailTemplateId)) {
                this.emailTemplateWarning = '⚠️ The currently selected template is incompatible with the current recipient type or target object. Please select a compatible template.';
                this.emailTemplateId = '';
            }
        } catch (error) {
            console.error('Error filtering email templates:', error);
            // On error, show all templates
            this.filteredEmailTemplates = [...this.emailTemplates];
        }
    }

    handlePermissionSettings(event) {
        if (event && event.detail) {
            const showSection = event.detail.showPermissionSection !== undefined
                ? !!event.detail.showPermissionSection
                : true;
            this.permissionSectionVisible = showSection;
            this.showBackToPermission = showSection && !!event.detail.showBackButton;
        }
    }

    expandAllSections() {
        requestAnimationFrame(() => {
            const permissionSection = this.template.querySelector('c-ri-_-permission-section');
            if (permissionSection && permissionSection.expandAndScroll) {
                permissionSection.expandAndScroll();
            }

            const basicInfoSection = this.template.querySelector('c-ri-_-basic-info-section');
            if (basicInfoSection && basicInfoSection.expandAndScroll) {
                basicInfoSection.expandAndScroll();
            }

            const conditionBuilderSection = this.template.querySelector('c-ri-_-condition-builder-section');
            if (conditionBuilderSection && conditionBuilderSection.expandAndScroll) {
                conditionBuilderSection.expandAndScroll();
            }

            const communicationSection = this.template.querySelector('c-ri-_-communication-types-section');
            if (communicationSection && communicationSection.expandAndScroll) {
                communicationSection.expandAndScroll();
            }
        });
    }

}

