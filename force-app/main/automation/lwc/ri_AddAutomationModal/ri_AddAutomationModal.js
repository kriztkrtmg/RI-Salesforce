import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveAutomation from '@salesforce/apex/RI_CommunicationAutomationController.saveAutomation';
import getEmailTemplates from '@salesforce/apex/RI_CommunicationAutomationController.getEmailTemplates';
import getPolicyFieldOptions from '@salesforce/apex/RI_CommunicationAutomationController.getPolicyFieldOptions';
import validateCondition from '@salesforce/apex/RI_CommunicationAutomationController.validateCondition';
import getEmailTemplatePreview from '@salesforce/apex/RI_CommunicationAutomationController.getEmailTemplatePreview';

export default class RI_AddAutomationModal extends LightningElement {
    @api showModal = false;
    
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
        { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [], isDate: false, dynamicDays: '', showDynamicDays: false }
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

    // Options for picklists
    get targetObjectOptions() {
        return [
            { label: 'Policy', value: 'VRNA__Policy__c' }
        ];
    }

    get lifecycleStageOptions() {
        return [
            { label: 'New Business', value: 'New Business' },
            { label: 'Renewal', value: 'Renewal' },
            { label: 'Cancellation', value: 'Cancellation' },
            { label: 'Endorsement', value: 'Endorsement' },
            { label: 'Claim', value: 'Claim' }
        ];
    }

    get scheduleFrequencyOptions() {
        return [
            { label: 'Daily', value: 'Daily' },
            { label: 'Once', value: 'Once' }
        ];
    }

    get emailSenderTypeOptions() {
        return [
            { label: 'No Reply', value: 'NoReply' },
            { label: 'System', value: 'System' },
            { label: 'User', value: 'User' }
        ];
    }

    get emailRecipientTypeOptions() {
        return [
            { label: 'Primary Contact', value: 'Primary Contact' },
            { label: 'Secondary Contact', value: 'Secondary Contact' },
            { label: 'Account Owner', value: 'Account Owner' }
        ];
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
        return this.scheduleFrequency === 'Daily';
    }

    // Event handlers for form fields
    handleTargetObjectChange(event) {
        this.targetObject = event.detail.value;
        this.computeAutomationName();
    }

    handleLifecycleStageChange(event) {
        this.lifecycleStage = event.detail.value;
        this.computeAutomationName();
    }

    handleScheduleFrequencyChange(event) {
        this.scheduleFrequency = event.detail.value;
    }

    handleExecutionTimeChange(event) {
        this.executionTime = event.detail.value;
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
            const result = await validateCondition({ targetObject: this.targetObject, whereClause: this.whereClause });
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
    }

    handleSMSToggle(event) {
        this.enableSMS = !this.enableSMS;
    }

    handleTaskToggle(event) {
        this.enableTask = !this.enableTask;
    }

    // Event handlers for email configuration
    handleEmailTemplateChange(event) {
        this.emailTemplateId = event.detail.value;
    }

    async handlePreviewTemplate() {
        if (!this.emailTemplateId) {
            this.showToast('Error', 'Please select a template first', 'error');
            return;
        }

        try {
            console.log('Loading template preview for ID:', this.emailTemplateId);
            this.selectedTemplatePreview = await getEmailTemplatePreview({ templateId: this.emailTemplateId });
            console.log('Template preview data:', this.selectedTemplatePreview);
            
            this.showTemplatePreviewModal = true;
            console.log('Modal visibility set to:', this.showTemplatePreviewModal);
            
            // Add animation class after a brief delay to trigger slide-in
            setTimeout(() => {
                const slider = this.template.querySelector('.template-preview-slider');
                const backdrop = this.template.querySelector('.template-preview-backdrop');
                console.log('Found slider element:', !!slider);
                console.log('Found backdrop element:', !!backdrop);
                
                if (slider) {
                    slider.classList.add('show');
                    console.log('Added show class to slider');
                }
                if (backdrop) {
                    backdrop.classList.add('show');
                    console.log('Added show class to backdrop');
                }
                
                // Set the email content HTML
                if (this.selectedTemplatePreview && this.selectedTemplatePreview.body) {
                    const emailContent = this.template.querySelector('.email-content');
                    if (emailContent) {
                        console.log('Setting email content:', this.selectedTemplatePreview.body);
                        emailContent.innerHTML = this.selectedTemplatePreview.body;
                        console.log('Email content element after setting:', emailContent.innerHTML);
                    } else {
                        console.error('Email content element not found');
                    }
                } else {
                    console.error('No template preview data or body content');
                    console.log('selectedTemplatePreview:', this.selectedTemplatePreview);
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

    // Form validation
    validateForm() {
        const errors = [];

        if (!this.lifecycleStage) {
            errors.push('Lifecycle Stage is required.');
        }

        if (!this.scheduleFrequency) {
            errors.push('Schedule Frequency is required.');
        }

        if (this.scheduleFrequency === 'Daily' && !this.executionTime) {
            errors.push('Execution Time is required for Daily frequency.');
        }

        if (!this.description) {
            errors.push('Description is required.');
        }

        if (!this.enableEmail && !this.enableSMS && !this.enableTask) {
            errors.push('At least one communication type must be enabled.');
        }

        if (this.enableEmail && !this.emailTemplateId) {
            errors.push('Email Template is required when Email is enabled.');
        }

        if (this.enableSMS && !this.smsTemplate) {
            errors.push('SMS Template is required when SMS is enabled.');
        }

        if (this.enableTask && !this.taskSubject) {
            errors.push('Task Subject is required when Task is enabled.');
        }

        return errors;
    }

    // Auto-generate automation name
    computeAutomationName() {
        if (this.lifecycleStage && this.targetObject) {
            const objectLabel = this.targetObjectOptions.find(opt => opt.value === this.targetObject)?.label || 'Policy';
            this.automationName = `${this.lifecycleStage} ${objectLabel} Communication`;
        }
    }

    // Save automation
    async handleSave() {
        const errors = this.validateForm();
        if (errors.length > 0) {
            this.showToast('Validation Error', errors.join(' '), 'error');
            return;
        }

        // Check if condition validation is required and successful
        if (this.whereClause && this.whereClause.trim() !== '') {
            if (!this.conditionValidationMessage || this.conditionValidationVariant !== 'success') {
                this.showToast('Validation Error', 'Please validate the condition first and ensure it is successful before saving.', 'error');
                return;
            }
        }

        // Ensure automation name is set
        this.computeAutomationName();

        this.isSaving = true;
        try {
            const automationData = {
                automationName: this.automationName,
                targetObject: this.targetObject,
                lifecycleStage: this.lifecycleStage,
                scheduleFrequency: this.scheduleFrequency,
                executionTime: this.executionTime,
                isActive: this.isActive,
                description: this.description,
                whereClause: this.whereClause,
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
        this.resetForm();
        this.dispatchEvent(new CustomEvent('close'));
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
            { id: Date.now(), field: '', dataType: 'String', inputType: 'text', operator: '=', value: '', isBoolean: false, isPicklist: false, picklistValues: [] }
        ];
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
            showDynamicDays: false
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
            showDynamicDays: false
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
                copy[idx].isPicklist = fieldMeta.dataType === 'Picklist';
                copy[idx].isDate = fieldMeta.dataType === 'Date';
                // Reset value when field changes
                copy[idx].value = '';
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

    // Build the whereClause from rows with AND between rows
    syncConditionFromRows() {
        const parts = [];
        for (const row of this.conditionRows) {
            if (!row.field || !row.operator) continue;
            const op = row.operator;
            let rawVal = (row.value ?? '').toString().trim();
            // Quote string-like values for SOQL
            const selectedField = this.policyFieldOptions.find(f => f.value === row.field);
            const typeLabel = row.dataType || (selectedField ? selectedField.dataType : 'String');
            const needsQuotes = (typeLabel === 'String' || typeLabel === 'Picklist' || typeLabel === 'Email' || typeLabel === 'Phone');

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
                // Normalize boolean values
                valForSoql = valForSoql.toLowerCase() === 'true' ? 'true' : 'false';
            }
            // Number fields don't need quotes

            parts.push(`${row.field} ${op} ${valForSoql}`);
        }
        this.whereClause = parts.join(' AND ');
    }

    // Lifecycle methods
    async connectedCallback() {
        await Promise.all([
            this.loadEmailTemplates(),
            this.loadPolicyFields()
        ]);
    }

    // Watch for modal visibility changes
    renderedCallback() {
        if (this.showModal) {
            this.computeAutomationName();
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
