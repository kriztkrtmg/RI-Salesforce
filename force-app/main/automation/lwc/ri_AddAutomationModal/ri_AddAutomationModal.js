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
        { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, logicalOperator: 'AND' }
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

    // Agent and Agency filtering
    @track includedAgentPills = [];
    
    // User timezone
    @track userTimezone = '';
    @track excludedAgentPills = [];
    @track includedAgencyPills = [];
    @track excludedAgencyPills = [];
    @track agentOptions = [];
    @track agencyOptions = [];
    @track selectedIncludedAgents = [];
    @track selectedExcludedAgents = [];
    @track selectedIncludedAgency = '';
    @track selectedExcludedAgency = '';
    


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
        
        // Load field options first to ensure picklist values are available
        await this.loadPolicyFields();
        await this.loadAgentOptions();
        await this.loadAgencyOptions();
        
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
        this.parseWhereClauseToConditionRows(automationData.whereClause);
        
        // Update condition rows with proper field metadata (picklist values, etc.)
        this.updateConditionRowsWithFieldMetadata();
        
        // Sync the whereClause display after parsing
        this.syncConditionFromRows();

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

        // Agent and Agency filtering
        await this.populateAgentAgencyFilters(automationData);
        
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
                        isPicklist: fieldMeta.dataType === 'Picklist',
                        picklistValues: fieldMeta.picklistValues || [],
                        isDate: fieldMeta.dataType === 'Date' || fieldMeta.dataType === 'DateTime'
                    };
                }
            }
            return row;
        });
        
        console.log('Updated condition rows with field metadata:', this.conditionRows);
    }

    // Parse whereClause into condition rows for the condition builder
    parseWhereClauseToConditionRows(whereClause) {
        if (!whereClause || whereClause.trim() === '') {
            // Reset to default condition row
            this.conditionRows = [
                { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, logicalOperator: 'AND' }
            ];
            return;
        }

        console.log('Parsing whereClause:', whereClause);
        
        // Enhanced parsing for common patterns
        const conditions = [];
        const parts = whereClause.split(' AND ');
        
        parts.forEach((part, index) => {
            // Skip if it's just an ID condition (for record-specific automations)
            if (part.includes("Id = '") && part.includes("'")) {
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
            
            // Pattern 1: field__c = 'value'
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
                conditions.push({
                    id: Date.now() + index,
                    field: field,
                    dataType: dataType,
                    inputType: inputType,
                    operator: operator,
                    value: value,
                    isBoolean: isBoolean,
                    isPicklist: false,
                    picklistValues: [],
                    isDate: isDate,
                    dynamicDays: '',
                    showDynamicDays: false,
                    logicalOperator: index === 0 ? 'AND' : 'AND'
                });
            }
        });
        
        if (conditions.length > 0) {
            this.conditionRows = conditions;
        } else {
            // Fallback to default
            this.conditionRows = [
                { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, logicalOperator: 'AND' }
            ];
        }
        
        console.log('Parsed condition rows:', this.conditionRows);
    }

    // Populate agent and agency filters
    async populateAgentAgencyFilters(automationData) {
        console.log('Populating agent/agency filters with data:', {
            includedAgents: automationData.includedAgents,
            excludedAgents: automationData.excludedAgents,
            includedAgencies: automationData.includedAgencies,
            excludedAgencies: automationData.excludedAgencies
        });
        
        // Parse included agents and fetch names
        if (automationData.includedAgents) {
            // Parse comma-separated values, handling single quotes
            const agentIds = automationData.includedAgents
                .split(',')
                .map(agent => agent.trim().replace(/^'|'$/g, '')) // Remove leading/trailing single quotes
                .filter(agent => agent && agent.length > 0);
            
            console.log('Parsed included agent IDs:', agentIds);
            
            this.includedAgentPills = agentIds.map(agentId => ({
                id: agentId,
                name: `Loading...` // Show loading state initially
            }));
            // Fetch agent names immediately and wait for completion
            await this.fetchAgentNames(agentIds, 'included');
            // Small delay to ensure UI updates
            await new Promise(resolve => setTimeout(resolve, 100));
        }

        // Parse excluded agents and fetch names
        if (automationData.excludedAgents) {
            // Parse comma-separated values, handling single quotes
            const agentIds = automationData.excludedAgents
                .split(',')
                .map(agent => agent.trim().replace(/^'|'$/g, '')) // Remove leading/trailing single quotes
                .filter(agent => agent && agent.length > 0);
            
            console.log('Parsed excluded agent IDs:', agentIds);
            
            this.excludedAgentPills = agentIds.map(agentId => ({
                id: agentId,
                name: `Loading...` // Show loading state initially
            }));
            // Fetch agent names immediately and wait for completion
            await this.fetchAgentNames(agentIds, 'excluded');
            // Small delay to ensure UI updates
            await new Promise(resolve => setTimeout(resolve, 100));
        }

        // Parse included agencies (stored as names, not IDs)
        if (automationData.includedAgencies) {
            const agencyNames = automationData.includedAgencies
                .split(',')
                .map(agency => agency.trim().replace(/^'|'$/g, '')) // Remove leading/trailing single quotes
                .filter(agency => agency && agency.length > 0);
            
            console.log('Parsed included agency names:', agencyNames);
            
            this.includedAgencyPills = agencyNames.map((agencyName, index) => ({
                id: `agency_${Date.now()}_${index}`,
                name: agencyName
            }));
        }

        // Parse excluded agencies (stored as names, not IDs)
        if (automationData.excludedAgencies) {
            const agencyNames = automationData.excludedAgencies
                .split(',')
                .map(agency => agency.trim().replace(/^'|'$/g, '')) // Remove leading/trailing single quotes
                .filter(agency => agency && agency.length > 0);
            
            console.log('Parsed excluded agency names:', agencyNames);
            
            this.excludedAgencyPills = agencyNames.map((agencyName, index) => ({
                id: `agency_${Date.now()}_${index}`,
                name: agencyName
            }));
        }
        
        console.log('Agent/Agency filters populated:', {
            includedAgentPills: this.includedAgentPills,
            excludedAgentPills: this.excludedAgentPills,
            includedAgencyPills: this.includedAgencyPills,
            excludedAgencyPills: this.excludedAgencyPills
        });
    }

    // Fetch agent names using existing method
    async fetchAgentNames(agentIds, type) {
        console.log(`Fetching agent names for ${type} agents:`, agentIds);
        
        // Use the existing fetchUserName method for each agent ID
        for (const agentId of agentIds) {
            console.log(`About to fetch userName for ${agentId} in ${type}`);
            try {
                await this.fetchUserName(agentId, type);
                console.log(`Successfully fetched userName for ${agentId}`);
            } catch (error) {
                console.error(`Error fetching userName for ${agentId}:`, error);
            }
        }
        
        console.log(`Completed fetching names for ${type} agents`);
        console.log(`Final ${type} pills:`, type === 'included' ? this.includedAgentPills : this.excludedAgentPills);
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

    // Communication type button classes
    get emailButtonClass() {
        return this.enableEmail ? 'comm-button email-button active' : 'comm-button email-button';
    }

    get smsButtonClass() {
        return this.enableSMS ? 'comm-button sms-button active' : 'comm-button sms-button';
    }

    get taskButtonClass() {
        return this.enableTask ? 'comm-button task-button active' : 'comm-button task-button';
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
    async handleValidateCondition() {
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

            // Get the formatted agent and agency strings (already formatted with quotes)
            const includedAgents = this.getFormattedIncludedAgents();
            const excludedAgents = this.getFormattedExcludedAgents();
            const includedAgencies = this.getFormattedIncludedAgencies();
            const excludedAgencies = this.getFormattedExcludedAgencies();

            const result = await validateCondition({ 
                targetObject: this.targetObject, 
                whereClause: finalWhereClause,
                includedAgents: includedAgents,
                excludedAgents: excludedAgents,
                includedAgencies: includedAgencies,
                excludedAgencies: excludedAgencies
            });
            
            if (result && result.success) {
                this.conditionValidationVariant = 'success';
                const count = typeof result.recordCount === 'number' ? result.recordCount : 0;
                this.conditionValidationMessage = `Condition is valid. ${count} record(s) found.`;
            } else {
                this.conditionValidationVariant = 'error';
                this.conditionValidationMessage = result && result.message ? result.message : 'Invalid condition.';
            }
        } catch (e) {
            this.conditionValidationVariant = 'error';
            this.conditionValidationMessage = e.body?.message || e.message || 'Invalid condition.';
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

            // Get the formatted agent and agency strings (already formatted with quotes)
            const includedAgents = this.getFormattedIncludedAgents();
            const excludedAgents = this.getFormattedExcludedAgents();
            const includedAgencies = this.getFormattedIncludedAgencies();
            const excludedAgencies = this.getFormattedExcludedAgencies();

            const result = await validateCondition({ 
                targetObject: this.targetObject, 
                whereClause: finalWhereClause,
                includedAgents: includedAgents,
                excludedAgents: excludedAgents,
                includedAgencies: includedAgencies,
                excludedAgencies: excludedAgencies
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

    // Helper methods to get formatted agent and agency strings
    getFormattedIncludedAgents() {
        return this.includedAgentPills.map(pill => `'${pill.id}'`).join(',');
    }

    getFormattedExcludedAgents() {
        return this.excludedAgentPills.map(pill => `'${pill.id}'`).join(',');
    }

    getFormattedIncludedAgencies() {
        return this.includedAgencyPills.map(pill => `'${pill.name}'`).join(',');
    }

    getFormattedExcludedAgencies() {
        return this.excludedAgencyPills.map(pill => `'${pill.name}'`).join(',');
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
        this.enableEmail = !this.enableEmail;
        // Clear communication types error when any type is toggled
        if (this.fieldErrors.communicationTypes) {
            this.fieldErrors.communicationTypes = '';
        }
    }

    handleSMSToggle(event) {
        this.enableSMS = !this.enableSMS;
        // Clear communication types error when any type is toggled
        if (this.fieldErrors.communicationTypes) {
            this.fieldErrors.communicationTypes = '';
        }
    }

    handleTaskToggle(event) {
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

    async handlePreviewTemplate() {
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

    // Agent and Agency handling methods
    handleAddIncludedAgent(event) {
        console.log('handleAddIncludedAgent event:', event.detail);
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            console.log('Selected userId:', userId);
            
            // Check if user is already added
            if (!this.includedAgentPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.includedAgentPills = [...this.includedAgentPills, newPill];
                console.log('Added to includedAgentPills:', this.includedAgentPills);
                
                // Fetch the actual user name
                this.fetchUserName(userId, 'included');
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
                
                if (userId && !this.includedAgentPills.find(pill => pill.id === userId)) {
                    this.includedAgentPills = [...this.includedAgentPills, {
                        id: userId,
                        name: userName
                    }];
                    console.log('Added to includedAgentPills:', this.includedAgentPills);
                }
            });
        }
        
        // Clear the record picker selection
        this.selectedIncludedAgents = [];
        
        // Force clear the record picker component after a brief delay to ensure DOM update
        setTimeout(() => {
            const picker = this.template.querySelector('lightning-record-picker[data-id="includedAgentPicker"]');
            if (picker) {
                picker.clearSelection();
            }
        }, 100);
    }

    handleRemoveIncludedAgent(event) {
        const agentId = event.currentTarget.dataset.id;
        console.log('Removing included agent with ID:', agentId);
        console.log('Current included agent pills:', this.includedAgentPills);
        this.includedAgentPills = this.includedAgentPills.filter(pill => pill.id !== agentId);
        console.log('After removal:', this.includedAgentPills);
    }

    handleAddExcludedAgent(event) {
        console.log('handleAddExcludedAgent event:', event.detail);
        
        // Handle the recordId structure
        if (event.detail.recordId) {
            const userId = event.detail.recordId;
            console.log('Selected userId:', userId);
            
            // Check if user is already added
            if (!this.excludedAgentPills.find(pill => pill.id === userId)) {
                // Add the pill immediately with temporary name
                const newPill = {
                    id: userId,
                    name: `User ${userId.substring(0, 8)}...`
                };
                
                this.excludedAgentPills = [...this.excludedAgentPills, newPill];
                console.log('Added to excludedAgentPills:', this.excludedAgentPills);
                
                // Fetch the actual user name
                this.fetchUserName(userId, 'excluded');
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
                
                if (userId && !this.excludedAgentPills.find(pill => pill.id === userId)) {
                    this.excludedAgentPills = [...this.excludedAgentPills, {
                        id: userId,
                        name: userName
                    }];
                    console.log('Added to excludedAgentPills:', this.excludedAgentPills);
                }
            });
        }
        
        // Clear the record picker selection
        this.selectedExcludedAgents = [];
        
        // Force clear the record picker component after a brief delay to ensure DOM update
        setTimeout(() => {
            const picker = this.template.querySelector('lightning-record-picker[data-id="excludedAgentPicker"]');
            if (picker) {
                picker.clearSelection();
            }
        }, 100);
    }

    handleRemoveExcludedAgent(event) {
        const agentId = event.currentTarget.dataset.id;
        console.log('Removing excluded agent with ID:', agentId);
        console.log('Current excluded agent pills:', this.excludedAgentPills);
        this.excludedAgentPills = this.excludedAgentPills.filter(pill => pill.id !== agentId);
        console.log('After removal:', this.excludedAgentPills);
    }

    handleAddIncludedAgency(event) {
        const selectedAgency = event.detail.value;
        if (selectedAgency && !this.includedAgencyPills.find(pill => pill.name === selectedAgency)) {
            this.includedAgencyPills = [...this.includedAgencyPills, {
                id: `agency_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
                name: selectedAgency
            }];
        }
        
        // Clear the picklist field
        this.selectedIncludedAgency = '';
        
        // Force clear the combobox component after a brief delay to ensure DOM update
        setTimeout(() => {
            const combobox = this.template.querySelector('lightning-combobox[data-id="includedAgencyCombobox"]');
            if (combobox) {
                combobox.value = '';
            }
        }, 100);
    }

    handleRemoveIncludedAgency(event) {
        const agencyId = event.currentTarget.dataset.id;
        console.log('Removing included agency with ID:', agencyId);
        console.log('Current included agency pills:', this.includedAgencyPills);
        this.includedAgencyPills = this.includedAgencyPills.filter(pill => pill.id !== agencyId);
        console.log('After removal:', this.includedAgencyPills);
    }

    handleAddExcludedAgency(event) {
        const selectedAgency = event.detail.value;
        if (selectedAgency && !this.excludedAgencyPills.find(pill => pill.name === selectedAgency)) {
            this.excludedAgencyPills = [...this.excludedAgencyPills, {
                id: `agency_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
                name: selectedAgency
            }];
        }
        
        // Clear the picklist field
        this.selectedExcludedAgency = '';
        
        // Force clear the combobox component after a brief delay to ensure DOM update
        setTimeout(() => {
            const combobox = this.template.querySelector('lightning-combobox[data-id="excludedAgencyCombobox"]');
            if (combobox) {
                combobox.value = '';
            }
        }, 100);
    }

    handleRemoveExcludedAgency(event) {
        const agencyId = event.currentTarget.dataset.id;
        console.log('Removing excluded agency with ID:', agencyId);
        console.log('Current excluded agency pills:', this.excludedAgencyPills);
        this.excludedAgencyPills = this.excludedAgencyPills.filter(pill => pill.id !== agencyId);
        console.log('After removal:', this.excludedAgencyPills);
    }

    // Fetch user name from User object
    async fetchUserName(userId, type) {
        try {
            console.log(`Fetching user name for ${userId}, type: ${type}`);
            
            // Check if getRecordName is available
            if (typeof getRecordName !== 'function') {
                console.error('getRecordName is not available');
                return;
            }
            
            // Test with a simple call first
            console.log('About to call getRecordName with:', { recordId: userId, targetObject: 'User' });
            
            // Use the existing getRecordName method
            const userName = await getRecordName({ recordId: userId, targetObject: 'User' });
            console.log('Fetched userName:', userName);
            
            if (userName && userName.trim() !== '') {
                // Update the pill with the actual name
                if (type === 'included') {
                    const pillIndex = this.includedAgentPills.findIndex(pill => pill.id === userId);
                    console.log(`Looking for pill with id ${userId} in included pills:`, this.includedAgentPills);
                    if (pillIndex !== -1) {
                        this.includedAgentPills[pillIndex].name = userName;
                        this.includedAgentPills = [...this.includedAgentPills]; // Force re-render
                        console.log('Updated included pill name:', this.includedAgentPills[pillIndex]);
                    } else {
                        console.error(`Pill not found for userId ${userId} in included pills`);
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedAgentPills.findIndex(pill => pill.id === userId);
                    console.log(`Looking for pill with id ${userId} in excluded pills:`, this.excludedAgentPills);
                    if (pillIndex !== -1) {
                        this.excludedAgentPills[pillIndex].name = userName;
                        this.excludedAgentPills = [...this.excludedAgentPills]; // Force re-render
                        console.log('Updated excluded pill name:', this.excludedAgentPills[pillIndex]);
                    } else {
                        console.error(`Pill not found for userId ${userId} in excluded pills`);
                    }
                }
            } else {
                console.log(`No userName returned for userId ${userId} - setting fallback name`);
                // Set a fallback name if no name is returned
                const fallbackName = `User (${userId.substring(0, 8)}...)`;
                if (type === 'included') {
                    const pillIndex = this.includedAgentPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.includedAgentPills[pillIndex].name = fallbackName;
                        this.includedAgentPills = [...this.includedAgentPills];
                    }
                } else if (type === 'excluded') {
                    const pillIndex = this.excludedAgentPills.findIndex(pill => pill.id === userId);
                    if (pillIndex !== -1) {
                        this.excludedAgentPills[pillIndex].name = fallbackName;
                        this.excludedAgentPills = [...this.excludedAgentPills];
                    }
                }
            }
        } catch (error) {
            console.error('Error fetching user name:', error);
            // Set a fallback name on error
            const fallbackName = `Error (${userId.substring(0, 8)}...)`;
            if (type === 'included') {
                const pillIndex = this.includedAgentPills.findIndex(pill => pill.id === userId);
                if (pillIndex !== -1) {
                    this.includedAgentPills[pillIndex].name = fallbackName;
                    this.includedAgentPills = [...this.includedAgentPills];
                }
            } else if (type === 'excluded') {
                const pillIndex = this.excludedAgentPills.findIndex(pill => pill.id === userId);
                if (pillIndex !== -1) {
                    this.excludedAgentPills[pillIndex].name = fallbackName;
                    this.excludedAgentPills = [...this.excludedAgentPills];
                }
            }
        }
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

        if (!this.lifecycleStage) {
            this.fieldErrors.lifecycleStage = 'Lifecycle Stage is required.';
            hasErrors = true;
        }

        if (this.scheduleFrequency === 'Daily' && !this.executionTime) {
            this.fieldErrors.executionTime = 'Execution Time is required for Daily frequency.';
            hasErrors = true;
        }

        if (!this.enableEmail && !this.enableSMS && !this.enableTask) {
            this.fieldErrors.communicationTypes = 'At least one communication type must be enabled.';
            hasErrors = true;
        }

        if (this.enableEmail && !this.emailTemplateId) {
            this.fieldErrors.emailTemplate = 'Email Template is required when Email is enabled.';
            hasErrors = true;
        }

        if (this.enableSMS && !this.smsTemplate) {
            this.fieldErrors.smsTemplate = 'SMS Template is required when SMS is enabled.';
            hasErrors = true;
        }

        if (this.enableTask && !this.taskSubject) {
            this.fieldErrors.taskSubject = 'Task Subject is required when Task is enabled.';
            hasErrors = true;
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
                // Agent and Agency filters
                includedAgents: this.getFormattedIncludedAgents(),
                excludedAgents: this.getFormattedExcludedAgents(),
                includedAgencies: this.getFormattedIncludedAgencies(),
                excludedAgencies: this.getFormattedExcludedAgencies(),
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
                includedAgents: this.getFormattedIncludedAgents(),
                excludedAgents: this.getFormattedExcludedAgents(),
                includedAgencies: this.getFormattedIncludedAgencies(),
                excludedAgencies: this.getFormattedExcludedAgencies()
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
        
        let message = `Found ${duplicateCount} existing automation${duplicateCount > 1 ? 's' : ''} with the same condition, communication types, and agent/agency filters:\n\n`;
        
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
                // Agent and Agency filters
                includedAgents: this.getFormattedIncludedAgents(),
                excludedAgents: this.getFormattedExcludedAgents(),
                includedAgencies: this.getFormattedIncludedAgencies(),
                excludedAgencies: this.getFormattedExcludedAgencies(),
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
        this.includedAgentPills = [];
        this.excludedAgentPills = [];
        this.includedAgencyPills = [];
        this.excludedAgencyPills = [];
        this.selectedIncludedAgents = [];
        this.selectedExcludedAgents = [];
        this.selectedIncludedAgency = '';
        this.selectedExcludedAgency = '';
        this.conditionRows = [
            { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false, logicalOperator: 'AND' }
        ];
        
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
        } catch (error) {
            console.error('Error loading policy fields:', error);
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
        }
    }

    // Load agency options
    async loadAgencyOptions() {
        try {
            const agencies = await getAgencyOptions();
            this.agencyOptions = agencies;
        } catch (error) {
            console.error('Error loading agency options:', error);
        }
    }

    // Condition builder handlers
    addConditionRow() {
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
            logicalOperator: 'AND'
        };
        this.conditionRows = [...this.conditionRows, newRow];
    }

    removeConditionRow(event) {
        const rowId = event.currentTarget.dataset.id;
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
            logicalOperator: 'AND'
        }];
        this.syncConditionFromRows();
    }

    handleConditionFieldChange(event) {
        const rowId = event.currentTarget.dataset.id;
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
                copy[idx].isPicklist = fieldMeta.dataType === 'Picklist' || fieldMeta.dataType === 'Record Type';
                copy[idx].isDate = fieldMeta.dataType === 'Date';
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
                copy[idx].value = '';
                copy[idx].dynamicDays = '';
                copy[idx].showDynamicDays = false;
            }
        }
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleConditionOperatorChange(event) {
        const rowId = event.currentTarget.dataset.id;
        const copy = [...this.conditionRows];
        const idx = copy.findIndex(r => String(r.id) === String(rowId));
        if (idx !== -1) {
            copy[idx].operator = event.detail.value;
        }
        this.conditionRows = copy;
        this.syncConditionFromRows();
    }

    handleConditionValueChange(event) {
        const rowId = event.currentTarget.dataset.id;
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
        const rowId = event.currentTarget.dataset.id;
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
        const rowId = event.currentTarget.dataset.id;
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
        const rowId = event.currentTarget.dataset.id;
        const value = event.detail.value;
        const copy = [...this.conditionRows];
        const rowIndex = copy.findIndex(r => String(r.id) === String(rowId));
        
        if (rowIndex !== -1) {
            copy[rowIndex].logicalOperator = value;
            this.conditionRows = copy;
            this.syncConditionFromRows();
        }
    }



    get operatorOptions() {
        return [
            { label: '=', value: '=' },
            { label: '!=', value: '!=' },
            { label: 'LIKE', value: 'LIKE' },
            { label: 'NOT LIKE', value: 'NOT LIKE' },
            { label: '>', value: '>' },
            { label: '<', value: '<' },
            { label: '>=', value: '>=' },
            { label: '<=', value: '<=' }
        ];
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
            if (op === 'LIKE' || op === 'NOT LIKE') {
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
            } else if (typeLabel === 'Boolean') {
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
        } else {
            // Remove attribute to restore body scroll
            this.template.host.removeAttribute('data-modal-open');
        }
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
