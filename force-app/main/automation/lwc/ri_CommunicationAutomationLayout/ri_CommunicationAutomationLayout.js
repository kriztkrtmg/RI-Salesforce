import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveAutomation from '@salesforce/apex/RI_CommunicationAutomationController.saveAutomation';
import loadAutomation from '@salesforce/apex/RI_CommunicationAutomationController.loadAutomation';
import getEmailTemplates from '@salesforce/apex/RI_CommunicationAutomationController.getEmailTemplates';
import triggerAutomation from '@salesforce/apex/RI_CommunicationAutomationController.triggerAutomation';
import getAllAutomations from '@salesforce/apex/RI_CommunicationAutomationController.getAllAutomations';
import getSingleAutomation from '@salesforce/apex/RI_CommunicationAutomationController.getSingleAutomation';
import startAutomation from '@salesforce/apex/RI_CommunicationAutomationController.startAutomation';
import stopAutomation from '@salesforce/apex/RI_CommunicationAutomationController.stopAutomation';
import deleteAutomation from '@salesforce/apex/RI_CommunicationAutomationController.deleteAutomation';
import getAutomationRecordCounts from '@salesforce/apex/RI_CommunicationAutomationController.getAutomationRecordCounts';
import getAutomationRecords from '@salesforce/apex/RI_CommunicationAutomationController.getAutomationRecords';

export default class RI_CommunicationAutomationLayout extends LightningElement {
    @api recordId;
    
    // Main automation fields
    @track automationName = '';
    @track targetObject = '';
    @track lifecycleStage = '';
    @track scheduleFrequency = 'Daily';
    @track executionTime = '';
    @track isActive = true;
    @track description = '';
    @track whereClause = '';
    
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
    @track showSuccess = false;
    @track showError = false;
    @track errorMessage = '';
    @track emailTemplates = [];
    
    // New properties for single-column layout
    @track allAutomations = [];
    @track filteredAutomations = [];
    @track selectedAutomation = null;
    @track showAutomationForm = false;
    @track isEditing = false;
    @track searchTerm = '';
    @track selectedFilters = [];
    @track automationRecordCounts = new Map();
    
    // Records modal state
    @track showRecordsModal = false;
    @track recordsModalAutomationId = null;
    @track recordsModalAutomationName = '';
    @track recordsList = [];
    @track isLoadingRecords = false;
    
    // Loading states
    @track isLoadingAutomations = false;
    @track loadingAutomationId = null; // Track which automation is being started/stopped
    
    // Options for picklists
    get targetObjectOptions() {
        return [
            { label: 'Policy', value: 'VRNA__Policy__c' },
            { label: 'Account', value: 'Account' },
            { label: 'Contact', value: 'Contact' },
            { label: 'Task', value: 'Task' },
            { label: 'Call Log', value: 'Call_Log__c' },
            { label: 'Quote', value: 'Quote__c' }
        ];
    }

    // Open modal with records for an automation
    async handleOpenRecordsModal(event) {
        const automationId = event.currentTarget.dataset.id;
        const automationName = event.currentTarget.dataset.name || '';

        this.recordsModalAutomationId = automationId;
        this.recordsModalAutomationName = automationName;
        this.showRecordsModal = true;
        this.isLoadingRecords = true;
        this.recordsList = [];

        try {
            const records = await getAutomationRecords({ automationId: automationId, maxRecords: 200 });
            this.recordsList = Array.isArray(records) ? records : [];
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load records', 'error');
            this.recordsList = [];
        } finally {
            this.isLoadingRecords = false;
        }
    }

    handleCloseRecordsModal() {
        this.showRecordsModal = false;
        this.recordsModalAutomationId = null;
        this.recordsModalAutomationName = '';
        this.recordsList = [];
    }
    
    get lifecycleStageOptions() {
        return [
            { label: 'Prospective', value: 'Prospective' },
            { label: 'Onboarding', value: 'Onboarding' },
            { label: 'Carrier Notices', value: 'Carrier Notices' },
            { label: 'Cancellation', value: 'Cancellation' },
            { label: 'Renewal', value: 'Renewal' },
            { label: 'Cross-Sell', value: 'Cross-Sell' },
            { label: 'Non-Renewal', value: 'Non-Renewal' },
            { label: 'Rewrite/Remarket', value: 'Rewrite/Remarket' },
            { label: 'Lost', value: 'Lost' },
            { label: 'Winback', value: 'Winback' },
            { label: 'Custom', value: 'Custom' }
        ];
    }
    
    get scheduleFrequencyOptions() {
        return [
            { label: 'Once', value: 'Once' },
            { label: 'Daily', value: 'Daily' },
            { label: 'Weekly', value: 'Weekly' },
            { label: 'Monthly', value: 'Monthly' },
            { label: 'On Demand', value: 'On Demand' }
        ];
    }
    
    get emailSenderTypeOptions() {
        return [
            { label: 'CSR', value: 'CSR' },
            { label: 'Producer', value: 'Producer' },
            { label: 'Account Manager', value: 'Account Manager' },
            { label: 'NoReply', value: 'NoReply' }
        ];
    }
    
    get emailRecipientTypeOptions() {
        return [
            { label: 'Account Owner', value: 'Account Owner' },
            { label: 'Primary Contact', value: 'Primary Contact' },
            { label: 'Custom Field', value: 'Custom Field' }
        ];
    }
    
    get smsRecipientTypeOptions() {
        return [
            { label: 'Account Phone', value: 'Account Phone' },
            { label: 'Primary Contact Mobile', value: 'Primary Contact Mobile' },
            { label: 'Custom Field', value: 'Custom Field' }
        ];
    }
    
    get taskTypeOptions() {
        return [
            { label: 'Call', value: 'Call' },
            { label: 'Email', value: 'Email' },
            { label: 'Meeting', value: 'Meeting' },
            { label: 'Other', value: 'Other' },
            { label: 'Send Letter', value: 'Send Letter' },
            { label: 'Send Quote', value: 'Send Quote' }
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
            { label: 'Account Manager', value: 'Account Manager' },
            { label: 'Primary Producer', value: 'Primary Producer' },
            { label: 'Custom Field', value: 'Custom Field' }
        ];
    }
    
    get emailTemplateOptions() {
        return this.emailTemplates.map(template => ({
            label: template.label,
            value: template.value
        }));
    }

    // Computed property for automation status badge class
    get automationStatusClass() {
        return this.selectedAutomation && this.selectedAutomation.Is_Active__c 
            ? 'slds-badge slds-theme_success' 
            : 'slds-badge slds-theme_warning';
    }

    // Computed property for save button label
    get saveButtonLabel() {
        return 'Save';
    }

    // Computed property for success message
    get successMessage() {
        return 'created';
    }

    // Computed property for modal title
    get modalTitle() {
        return this.isEditing ? 'Edit Automation' : 'New Automation';
    }

    get activeCount() {
        return this.allAutomations.filter(automation => automation.Is_Active__c).length;
    }

    get inactiveCount() {
        return this.allAutomations.filter(automation => !automation.Is_Active__c).length;
    }

    get dailyCount() {
        return this.allAutomations.filter(automation => 
            automation.Schedule_Frequency__c === 'Daily' && automation.Is_Active__c
        ).length;
    }

    get todayCount() {
        const today = new Date();
        const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        const todayEnd = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1);
        
        return this.allAutomations.filter(automation => {
            if (!automation.Next_Execution_Time__c) return false;
            const nextExec = new Date(automation.Next_Execution_Time__c);
            return nextExec >= todayStart && nextExec < todayEnd;
        }).length;
    }
    
    // Check if a specific automation is loading
    isAutomationLoading(automationId) {
        return this.loadingAutomationId === automationId;
    }
    
    // Computed property for loading automation ID
    get currentLoadingAutomationId() {
        return this.loadingAutomationId;
    }
    
    // Event handlers for main automation fields
    handleNameChange(event) {
        this.automationName = event.target.value;
    }
    
    handleTargetObjectChange(event) {
        this.targetObject = event.target.value;
    }
    
    handleLifecycleStageChange(event) {
        this.lifecycleStage = event.target.value;
    }
    
    handleScheduleFrequencyChange(event) {
        this.scheduleFrequency = event.target.value;
    }
    
    handleExecutionTimeChange(event) {
        const value = event.target.value;
        // Ensure the value is in the correct format for datetime-local input
        this.executionTime = this.formatExecutionTime(value);
    }
    
    handleIsActiveChange(event) {
        console.log('Checkbox change event:', event.target.checked);
        console.log('Checkbox change event type:', typeof event.target.checked);
        this.isActive = event.target.checked;
        console.log('isActive after change:', this.isActive);
        console.log('isActive type after change:', typeof this.isActive);
    }
    
    handleDescriptionChange(event) {
        this.description = event.target.value;
    }
    
    handleWhereClauseChange(event) {
        this.whereClause = event.target.value;
    }
    
    // Event handlers for communication type toggles
    handleEmailToggle(event) {
        this.enableEmail = event.target.checked;
    }
    
    handleSMSToggle(event) {
        this.enableSMS = event.target.checked;
    }
    
    handleTaskToggle(event) {
        this.enableTask = event.target.checked;
    }
    
    // Event handlers for email configuration
    handleEmailTemplateChange(event) {
        this.emailTemplateId = event.target.value;
    }
    
    handleEmailSenderTypeChange(event) {
        this.emailSenderType = event.target.value;
    }
    
    handleEmailRecipientTypeChange(event) {
        this.emailRecipientType = event.target.value;
    }
    
    handleEmailContactFieldChange(event) {
        this.emailContactField = event.target.value;
    }
    
    // Event handlers for SMS configuration
    handleSMSTemplateChange(event) {
        this.smsTemplate = event.target.value;
    }
    
    handleSMSRecipientTypeChange(event) {
        this.smsRecipientType = event.target.value;
    }
    
    handleSMSPhoneFieldChange(event) {
        this.smsPhoneField = event.target.value;
    }
    
    handleSMSCustomMessageChange(event) {
        this.smsCustomMessage = event.target.value;
    }
    
    // Event handlers for task configuration
    handleTaskSubjectChange(event) {
        this.taskSubject = event.target.value;
    }
    
    handleTaskTypeChange(event) {
        this.taskType = event.target.value;
    }
    
    handleTaskPriorityChange(event) {
        this.taskPriority = event.target.value;
    }
    
    handleTaskAssigneeTypeChange(event) {
        this.taskAssigneeType = event.target.value;
    }
    
    handleTaskAssigneeFieldChange(event) {
        this.taskAssigneeField = event.target.value;
    }
    
    handleTaskDescriptionChange(event) {
        this.taskDescription = event.target.value;
    }
    
    // Validation
    validateForm() {
        const requiredFields = [
            { field: this.automationName, label: 'Automation Name' },
            { field: this.targetObject, label: 'Target Object' },
            { field: this.lifecycleStage, label: 'Lifecycle Stage' },
            { field: this.executionTime, label: 'Execution Time' }
        ];
        
        for (const field of requiredFields) {
            if (!field.field) {
                this.showError = true;
                this.errorMessage = `${field.label} is required.`;
                return false;
            }
        }
        
        // Validate email configuration if enabled
        if (this.enableEmail) {
            if (!this.emailTemplateId) {
                this.showError = true;
                this.errorMessage = 'Email Template ID is required when email is enabled.';
                return false;
            }
        }
        
        // Validate SMS configuration if enabled
        if (this.enableSMS) {
            if (!this.smsCustomMessage && !this.smsTemplate) {
                this.showError = true;
                this.errorMessage = 'Either SMS Template or Custom Message is required when SMS is enabled.';
                return false;
            }
        }
        
        // Validate task configuration if enabled
        if (this.enableTask) {
            if (!this.taskSubject) {
                this.showError = true;
                this.errorMessage = 'Task Subject is required when task is enabled.';
                return false;
            }
        }
        
        return true;
    }
    
    // Save automation
    async handleSave() {
        this.showError = false;
        this.showSuccess = false;
        
        if (!this.validateForm()) {
            return;
        }
        
        this.isSaving = true;
        
        try {
            // Debug the isActive value before sending
            console.log('JavaScript isActive value:', this.isActive);
            console.log('JavaScript isActive type:', typeof this.isActive);
            console.log('this.executionTime:', this.executionTime);
            console.log('executionTime type:', typeof this.executionTime);
            
            // Prepare the automation data
            const automationData = {
                automationName: this.automationName,
                targetObject: this.targetObject,
                lifecycleStage: this.lifecycleStage,
                scheduleFrequency: this.scheduleFrequency,
                executionTime: this.executionTime,
                isActive: this.isActive,
                description: this.description,
                whereClause: this.whereClause,
                
                // Email configuration
                enableEmail: this.enableEmail,
                emailTemplateId: this.emailTemplateId,
                emailSenderType: this.emailSenderType,
                emailRecipientType: this.emailRecipientType,
                emailContactField: this.emailContactField,
                
                // SMS configuration
                enableSMS: this.enableSMS,
                smsTemplate: this.smsTemplate,
                smsRecipientType: this.smsRecipientType,
                smsPhoneField: this.smsPhoneField,
                smsCustomMessage: this.smsCustomMessage,
                
                // Task configuration
                enableTask: this.enableTask,
                taskSubject: this.taskSubject,
                taskType: this.taskType,
                taskPriority: this.taskPriority,
                taskAssigneeType: this.taskAssigneeType,
                taskAssigneeField: this.taskAssigneeField,
                taskDescription: this.taskDescription
            };
            
            // Call Apex method to save the automation
            const automationId = await saveAutomation({ automationData: automationData });
            
            this.showSuccess = true;
            this.showToast('Success', `Automation ${this.successMessage} successfully! ID: ${automationId}`, 'success');
            
            // Close modal and refresh both automation list and schedule status
            this.showAutomationForm = false;
            await Promise.all([
                this.loadAllAutomations(false),
            ]);
            
            // Reset form after successful save
            this.resetForm();
            
        } catch (error) {
            this.showError = true;
            this.errorMessage = error.body?.message || error.message || 'An error occurred while saving the automation.';
            this.showToast('Error', this.errorMessage, 'error');
        } finally {
            this.isSaving = false;
        }
    }
    
    handleCancel() {
        this.resetForm();
        this.showAutomationForm = false;
    }
    
    resetForm() {
        this.automationName = '';
        this.targetObject = '';
        this.lifecycleStage = '';
        this.scheduleFrequency = 'Daily';
        
        // Set default execution time in correct format in user's local timezone
        const tomorrow = new Date();
        tomorrow.setDate(tomorrow.getDate() + 1);
        tomorrow.setHours(9, 0, 0, 0);
        
        this.executionTime = this.formatDateForInput(tomorrow);
        
        this.isActive = true;
        this.description = '';
        this.whereClause = '';
        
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
        
        this.showSuccess = false;
        this.showError = false;
    }
    
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
    
    // Load email templates
    async loadEmailTemplates() {
        try {
            this.emailTemplates = await getEmailTemplates();
        } catch (error) {
            console.error('Error loading email templates:', error);
            this.showToast('Warning', 'Could not load email templates', 'warning');
        }
    }
    
    // Helper method to format date in user's local timezone for datetime-local input
    formatDateForInput(date) {
        const year = date.getFullYear();
        const month = String(date.getMonth() + 1).padStart(2, '0');
        const day = String(date.getDate()).padStart(2, '0');
        const hours = String(date.getHours()).padStart(2, '0');
        const minutes = String(date.getMinutes()).padStart(2, '0');
        
        const formatted = `${year}-${month}-${day}T${hours}:${minutes}`;
        console.log('formatDateForInput: Input date:', date, 'Formatted:', formatted);
        return formatted;
    }
    
    // Helper method to format execution time consistently for datetime-local input
    formatExecutionTime(executionTime) {
        if (!executionTime) {
            console.log('formatExecutionTime input: No execution time provided');
            return '';
        }
        
        console.log('formatExecutionTime input:', executionTime, 'type:', typeof executionTime);
        
        // If it's already in the correct format (YYYY-MM-DDTHH:mm), return as is
        if (typeof executionTime === 'string' && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(executionTime)) {
            console.log('formatExecutionTime: Already in correct format');
            return executionTime;
        }
        
        // Try to parse and format the date
        const date = new Date(executionTime);
        if (!isNaN(date.getTime())) {
            // Format in user's local timezone for datetime-local input
            const formatted = this.formatDateForInput(date);
            console.log('formatExecutionTime: Formatted result:', formatted);
            return formatted;
        }
        
        // If parsing fails, return empty string
        console.warn('Invalid execution time format:', executionTime);
        return '';
    }

    // Format date and time for display in the automation list
    formatDateTime(dateTimeValue) {
        if (!dateTimeValue) {
            return '';
        }

        if (dateTimeValue) {
            dateTimeValue = new Date(dateTimeValue);
            // Check if the date is valid
            if (!isNaN(dateTimeValue.getTime())) {
                // Format to show both date and time (e.g., "Dec 15, 2024, 2:30 PM")
                const dateStr = dateTimeValue.toLocaleDateString('en-US', {
                    month: 'short',
                    day: 'numeric',
                    year: 'numeric'
                });
                const timeStr = dateTimeValue.toLocaleTimeString('en-US', {
                    hour: 'numeric',
                    minute: '2-digit',
                    hour12: true
                });
                dateTimeValue = `${dateStr}, ${timeStr}`;
            }
        }
        return dateTimeValue;
    }

    // Extract all channels from automation
    extractChannels(automation) {
        const channels = [];
        
        // Check for Email automation
        if (automation.Email_Automations__r && automation.Email_Automations__r.length > 0) {
            channels.push('Email');
        }
        
        // Check for SMS automation
        if (automation.SMS_Automations__r && automation.SMS_Automations__r.length > 0) {
            channels.push('SMS');
        }
        
        // Check for Task automation
        if (automation.Task_Automations__r && automation.Task_Automations__r.length > 0) {
            channels.push('Task');
        }
        
        return channels;
    }

    // Update a single automation record
    async updateSingleAutomation(automationId) {
        try {
            console.log('Updating single automation:', automationId);
            
            // Get the updated automation data
            const updatedAutomation = await getSingleAutomation({ automationId: automationId });
            console.log('Updated automation data:', updatedAutomation);
            
            if (updatedAutomation) {
                // Find and update the automation in the arrays
                const automationIndex = this.allAutomations.findIndex(automation => automation.Id === automationId);
                
                if (automationIndex !== -1) {
                    // Create updated automation object with all computed properties
                    const formattedAutomation = {
                        ...updatedAutomation,
                        isLoading: false,
                        formattedNextExecution: this.formatDateTime(updatedAutomation.Next_Execution_Time__c),
                        formattedLastExecution: this.formatDateTime(updatedAutomation.Last_Execution_Time__c),
                        hasEmail: updatedAutomation.Email_Automations__r && updatedAutomation.Email_Automations__r.length > 0,
                        hasSMS: updatedAutomation.SMS_Automations__r && updatedAutomation.SMS_Automations__r.length > 0,
                        hasTask: updatedAutomation.Task_Automations__r && updatedAutomation.Task_Automations__r.length > 0,
                        channels: this.extractChannels(updatedAutomation),
                        recordCount: this.automationRecordCounts.get(automationId) || 0,
                        targetObjectLabel: this.getTargetObjectLabel(updatedAutomation.Target_Object__c)
                    };
                    
                    // Update the automation in both arrays
                    this.allAutomations[automationIndex] = formattedAutomation;
                    
                    // Update filtered automations if it exists there
                    const filteredIndex = this.filteredAutomations.findIndex(automation => automation.Id === automationId);
                    if (filteredIndex !== -1) {
                        this.filteredAutomations[filteredIndex] = formattedAutomation;
                    }
                    
                    console.log('Successfully updated automation:', automationId);
                } else {
                    console.warn('Automation not found in local array:', automationId);
                }
            }
        } catch (error) {
            console.error('Error updating single automation:', error);
            // Fallback to full refresh if single update fails
            await this.loadAllAutomations(false);
        }
    }

    // Load all automations
    async loadAllAutomations(manageLoadingState = true) {
        if (manageLoadingState && !this.isLoadingAutomations) {
            this.isLoadingAutomations = true;
        }
        
        try {
            console.log('Loading all automations...');
            this.allAutomations = await getAllAutomations();
            console.log('Raw automations from server:', this.allAutomations);
            
            // Load record counts for active automations
            await this.loadRecordCounts();
            
            // Add isLoading property and format dates for each automation
            this.allAutomations = this.allAutomations.map(automation => ({
                ...automation,
                isLoading: this.loadingAutomationId === automation.Id,
                formattedNextExecution: this.formatDateTime(automation.Next_Execution_Time__c),
                formattedLastExecution: this.formatDateTime(automation.Last_Execution_Time__c),
                hasEmail: automation.Email_Automations__r && automation.Email_Automations__r.length > 0,
                hasSMS: automation.SMS_Automations__r && automation.SMS_Automations__r.length > 0,
                hasTask: automation.Task_Automations__r && automation.Task_Automations__r.length > 0,
                channels: this.extractChannels(automation),
                recordCount: this.automationRecordCounts.get(automation.Id) || 0,
                targetObjectLabel: this.getTargetObjectLabel(automation.Target_Object__c)
            }));
            this.filteredAutomations = [...this.allAutomations];
            
            console.log('Processed automations:', this.allAutomations);
            
        } catch (error) {
            console.error('Error loading automations:', error);
            this.showToast('Error', 'Failed to load automations', 'error');
        } finally {
            if (manageLoadingState) {
                this.isLoadingAutomations = false;
            }
        }
    }

    // Load record counts for active automations
    async loadRecordCounts() {
        try {
            const recordCountsData = await getAutomationRecordCounts();
            this.automationRecordCounts = new Map();
            
            // Convert the list to a map for easier lookup
            if (recordCountsData && recordCountsData.length > 0) {
                recordCountsData.forEach(item => {
                    this.automationRecordCounts.set(item.automationId, item.recordCount);
                });
            }
            
            console.log('Record counts loaded:', this.automationRecordCounts);
        } catch (countError) {
            console.error('Error loading record counts:', countError);
            this.automationRecordCounts = new Map();
        }
    }

    // Refresh record counts and update automation objects
    async refreshRecordCounts() {
        await this.loadRecordCounts();
        
        // Update record counts in existing automation objects
        this.allAutomations = this.allAutomations.map(automation => ({
            ...automation,
            recordCount: this.automationRecordCounts.get(automation.Id) || 0,
            targetObjectLabel: this.getTargetObjectLabel(automation.Target_Object__c)
        }));
        
        // Update filtered automations as well
        this.filteredAutomations = [...this.allAutomations];
    }

    // Get target object label from value
    getTargetObjectLabel(targetObjectValue) {
        const option = this.targetObjectOptions.find(opt => opt.value === targetObjectValue);
        return option ? option.label : targetObjectValue;
    }



    // Handle search change
    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        this.filterAutomations();
    }

    // Handle filter change (multi-select OR filter)
    handleFilterChange(event) {
        const filter = event.target.dataset.filter;
        if (filter === 'all') {
            this.selectedFilters = [];
        } else {
            const current = new Set(this.selectedFilters);
            if (current.has(filter)) {
                current.delete(filter);
            } else {
                current.add(filter);
            }
            this.selectedFilters = Array.from(current);
        }
        this.filterAutomations();
    }

    // Filter automations based on search term and filter tags
    filterAutomations() {
        if (!this.allAutomations) {
            this.filteredAutomations = [];
            return;
        }

        let filtered = this.allAutomations;

        // Apply filter tags (OR logic)
        if (this.selectedFilters && this.selectedFilters.length > 0) {
            const today = new Date();
            const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate());
            const todayEnd = new Date(today.getFullYear(), today.getMonth(), today.getDate() + 1);

            filtered = filtered.filter(automation => {
                for (const tag of this.selectedFilters) {
                    if (tag === 'triggering-today') {
                        if (automation.Next_Execution_Time__c) {
                            const nextExec = new Date(automation.Next_Execution_Time__c);
                            if (nextExec >= todayStart && nextExec < todayEnd) return true;
                        }
                    } else if (tag === 'active') {
                        if (automation.Is_Active__c === true) return true;
                    } else if (tag === 'inactive') {
                        if (automation.Is_Active__c === false) return true;
                    } else if (tag === 'custom') {
                        if (automation.Schedule_Frequency__c === 'On Demand') return true;
                    }
                }
                return false;
            });
        }

        // Update filter button active classes via getters

        // Apply search filter
        if (this.searchTerm) {
            const searchLower = this.searchTerm.toLowerCase();
            filtered = filtered.filter(automation =>
                automation.Name.toLowerCase().includes(searchLower) ||
                (automation.Description__c && automation.Description__c.toLowerCase().includes(searchLower))
            );
        }

        this.filteredAutomations = filtered;
    }

    // Filter pill active class getters
    get filterAllButtonClass() {
        const isActive = !this.selectedFilters || this.selectedFilters.length === 0;
        return `filter-tag tag-all${isActive ? ' active' : ''}`;
    }
    get filterTodayButtonClass() {
        const isActive = this.selectedFilters && this.selectedFilters.includes('triggering-today');
        return `filter-tag tag-today${isActive ? ' active' : ''}`;
    }
    get filterActiveButtonClass() {
        const isActive = this.selectedFilters && this.selectedFilters.includes('active');
        return `filter-tag tag-active${isActive ? ' active' : ''}`;
    }
    get filterInactiveButtonClass() {
        const isActive = this.selectedFilters && this.selectedFilters.includes('inactive');
        return `filter-tag tag-inactive${isActive ? ' active' : ''}`;
    }

    // Handle automation selection
    handleAutomationSelect(event) {
        const automationId = event.currentTarget.dataset.id;
        this.selectedAutomation = this.allAutomations.find(automation => automation.Id === automationId);
    }

    // Handle toggle automation
    async handleToggleAutomation(event) {
        const automationId = event.target.dataset.id;
        const newIsActiveState = event.target.checked;

        // Find automation for friendly name in confirmation prompt
        const automation = this.allAutomations.find(a => a.Id === automationId);
        const automationName = automation ? automation.Name : 'this automation';

        // Ask for confirmation before proceeding
        const actionLabel = newIsActiveState ? 'activate' : 'deactivate';
        const confirmed = confirm(`Are you sure you want to ${actionLabel} "${automationName}"?`);
        if (!confirmed) {
            // Revert UI toggle if user cancels
            event.target.checked = !newIsActiveState;
            return;
        }

        console.log('Toggling automation:', automationId, 'to:', newIsActiveState);

        // Set loading state
        this.loadingAutomationId = automationId;

        try {
            if (newIsActiveState) {
                const result = await startAutomation({ automationId: automationId });
                console.log('Start automation result:', result);
                this.showToast('Success', result, 'success');
            } else {
                const result = await stopAutomation({ automationId: automationId });
                console.log('Stop automation result:', result);
                this.showToast('Success', result, 'success');
            }

            // Add a small delay to ensure server-side changes are committed
            await new Promise(resolve => setTimeout(resolve, 500));

            // Reload all automations and counts to reflect immediate changes in header and cards
            await this.loadAllAutomations(false);

        } catch (error) {
            console.error('Error toggling automation:', error);
            this.showToast('Error', error.body?.message || error.message || 'Error toggling automation', 'error');
            // Revert the toggle state on error
            event.target.checked = !newIsActiveState;
        } finally {
            // Clear loading state
            this.loadingAutomationId = null;
        }
    }

    // Handle delete automation
    async handleDeleteAutomation(event) {
        const automationId = event.target.dataset.id;
        const automation = this.allAutomations.find(a => a.Id === automationId);
        
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        // Only allow deletion of inactive automations
        if (automation.Is_Active__c) {
            this.showToast('Error', 'Only inactive automations can be deleted. Please stop the automation first.', 'error');
            return;
        }

        // Show confirmation dialog
        const confirmed = confirm(`Are you sure you want to delete the inactive automation "${automation.Name}"? This action cannot be undone.`);
        
        if (!confirmed) {
            return;
        }

        // Set loading state
        this.loadingAutomationId = automationId;
        
        try {
            console.log('Deleting automation:', automationId);
            
            // Call the delete method from the Apex controller
            const result = await deleteAutomation({ automationId: automationId });
            console.log('Delete automation result:', result);
            
            this.showToast('Success', `Automation "${automation.Name}" has been deleted successfully`, 'success');
            
            // Remove the automation from both arrays
            this.allAutomations = this.allAutomations.filter(a => a.Id !== automationId);
            this.filteredAutomations = this.filteredAutomations.filter(a => a.Id !== automationId);
            
        } catch (error) {
            console.error('Error deleting automation:', error);
            this.showToast('Error', error.body?.message || 'Error deleting automation', 'error');
        } finally {
            // Clear loading state
            this.loadingAutomationId = null;
        }
    }

    // Handle start automation
    async handleStartAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        console.log('Starting automation:', automationId);
        
        // Set loading state
        this.loadingAutomationId = automationId;
        this.isLoadingAutomations = true;
        
        try {
            const result = await startAutomation({ automationId: automationId });
            console.log('Start automation result:', result);
            this.showToast('Success', result, 'success');
            
            // Add a small delay to ensure server-side changes are committed
            await new Promise(resolve => setTimeout(resolve, 500));
            
            // Update only the specific automation
            await this.updateSingleAutomation(automationId);
            
        } catch (error) {
            console.error('Error starting automation:', error);
            this.showToast('Error', error.body.message, 'error');
        } finally {
            // Clear loading state
            this.loadingAutomationId = null;
            this.isLoadingAutomations = false;
        }
    }

    // Handle stop automation
    async handleStopAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        console.log('Stopping automation:', automationId);
        
        // Set loading state
        this.loadingAutomationId = automationId;
        this.isLoadingAutomations = true;
        try {
            const result = await stopAutomation({ automationId: automationId });
            console.log('Stop automation result:', result);
            this.showToast('Success', result, 'success');
            
            // Add a small delay to ensure server-side changes are committed
            await new Promise(resolve => setTimeout(resolve, 500));
            
            // Update only the specific automation
            await this.updateSingleAutomation(automationId);
            
        } catch (error) {
            console.error('Error stopping automation:', error);
            this.showToast('Error', error.body.message, 'error');
        } finally {
            // Clear loading state
            this.loadingAutomationId = null;
            this.isLoadingAutomations = false;
        }
    }

    // Handle new automation
    handleNewAutomation() {
        this.isEditing = false;
        this.resetForm();
        this.showAutomationForm = true;
    }

    // Handle close success toast
    handleCloseSuccess() {
        this.showSuccess = false;
    }

    // Handle close error toast
    handleCloseError() {
        this.showError = false;
    }
    
    // Lifecycle hooks
    async connectedCallback() {
        // Set default execution time to tomorrow at 9 AM in user's local timezone
        const tomorrow = new Date();
        tomorrow.setDate(tomorrow.getDate() + 1);
        tomorrow.setHours(9, 0, 0, 0);
        
        this.executionTime = this.formatDateForInput(tomorrow);
        
        // Load email templates
        await this.loadEmailTemplates();
        
        // Load all automations
        await this.loadAllAutomations();
        
        // If we have a recordId, load the existing automation
        if (this.recordId) {
            await this.loadExistingAutomation();
        }
    }
    
    async loadExistingAutomation() {
        try {
            const automationData = await loadAutomation({ automationId: this.recordId });
            
            console.log('Raw executionTime from server:', automationData.executionTime);
            console.log('Raw executionTime type:', typeof automationData.executionTime);
            
            // Populate the form with existing data
            this.automationName = automationData.automationName || '';
            this.targetObject = automationData.targetObject || '';
            this.lifecycleStage = automationData.lifecycleStage || '';
            this.scheduleFrequency = automationData.scheduleFrequency || 'Daily';
            this.executionTime = this.formatExecutionTime(automationData.executionTime) || '';
            this.isActive = automationData.isActive !== undefined ? automationData.isActive : true;
            this.description = automationData.description || '';
            this.whereClause = automationData.whereClause || '';
            
            // Email configuration
            this.enableEmail = automationData.enableEmail || false;
            this.emailTemplateId = automationData.emailTemplateId || '';
            this.emailSenderType = automationData.emailSenderType || 'NoReply';
            this.emailRecipientType = automationData.emailRecipientType || 'Primary Contact';
            this.emailContactField = automationData.emailContactField || '';
            
            // SMS configuration
            this.enableSMS = automationData.enableSMS || false;
            this.smsTemplate = automationData.smsTemplate || '';
            this.smsRecipientType = automationData.smsRecipientType || 'Primary Contact Mobile';
            this.smsPhoneField = automationData.smsPhoneField || '';
            this.smsCustomMessage = automationData.smsCustomMessage || '';
            
            // Task configuration
            this.enableTask = automationData.enableTask || false;
            this.taskSubject = automationData.taskSubject || '';
            this.taskType = automationData.taskType || 'Call';
            this.taskPriority = automationData.taskPriority || 'Normal';
            this.taskAssigneeType = automationData.taskAssigneeType || 'Record Owner';
            this.taskAssigneeField = automationData.taskAssigneeField || '';
            this.taskDescription = automationData.taskDescription || '';
            
        } catch (error) {
            console.error('Error loading automation:', error);
            this.showToast('Error', 'Could not load automation data', 'error');
        }
    }
}