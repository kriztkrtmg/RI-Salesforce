import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveAutomation from '@salesforce/apex/RI_CommunicationAutomationController.saveAutomation';
import loadAutomation from '@salesforce/apex/RI_CommunicationAutomationController.loadAutomation';
import getEmailTemplates from '@salesforce/apex/RI_CommunicationAutomationController.getEmailTemplates';
import triggerAutomation from '@salesforce/apex/RI_CommunicationAutomationController.triggerAutomation';
import getAllAutomations from '@salesforce/apex/RI_CommunicationAutomationController.getAllAutomations';
import getScheduleStatus from '@salesforce/apex/RI_CommAutomationScheduler.getScheduleStatus';
import startAutomation from '@salesforce/apex/RI_CommunicationAutomationController.startAutomation';
import stopAutomation from '@salesforce/apex/RI_CommunicationAutomationController.stopAutomation';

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
    
    // New properties for two-column layout
    @track allAutomations = [];
    @track filteredAutomations = [];
    @track selectedAutomation = null;
    @track scheduleStatus = [];
    @track showAutomationForm = false;
    @track isEditing = false;
    @track searchTerm = '';
    
    // Loading states
    @track isLoadingAutomations = false;
    @track isLoadingSchedules = false;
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
        return 'New Automation';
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
                this.loadScheduleStatus(false)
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

    // Load all automations
    async loadAllAutomations(manageLoadingState = true) {
        if (manageLoadingState && !this.isLoadingAutomations) {
            this.isLoadingAutomations = true;
        }
        
        try {
            console.log('Loading all automations...');
            this.allAutomations = await getAllAutomations();
            console.log('Raw automations from server:', this.allAutomations);
            
            // Add isLoading property to each automation
            this.allAutomations = this.allAutomations.map(automation => ({
                ...automation,
                isLoading: this.loadingAutomationId === automation.Id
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

    // Load schedule status
    async loadScheduleStatus(manageLoadingState = true) {
        if (manageLoadingState && !this.isLoadingSchedules) {
            this.isLoadingSchedules = true;
        }
        
        try {
            this.scheduleStatus = await getScheduleStatus();
        } catch (error) {
            console.error('Error loading schedule status:', error);
            this.scheduleStatus = ['Error loading schedule status'];
        } finally {
            if (manageLoadingState) {
                this.isLoadingSchedules = false;
            }
        }
    }

    // Handle search change
    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        this.filterAutomations();
    }

    // Filter automations based on search term
    filterAutomations() {
        if (!this.searchTerm) {
            this.filteredAutomations = [...this.allAutomations];
        } else {
            this.filteredAutomations = this.allAutomations.filter(automation =>
                automation.Name.toLowerCase().includes(this.searchTerm.toLowerCase()) ||
                (automation.Description__c && automation.Description__c.toLowerCase().includes(this.searchTerm.toLowerCase()))
            );
        }
    }

    // Handle automation selection
    handleAutomationSelect(event) {
        const automationId = event.currentTarget.dataset.id;
        this.selectedAutomation = this.allAutomations.find(automation => automation.Id === automationId);
    }

    // Handle start automation
    async handleStartAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        console.log('Starting automation:', automationId);
        
        // Set loading state
        this.loadingAutomationId = automationId;
        this.isLoadingAutomations = true;
        this.isLoadingSchedules = true;
        
        try {
            const result = await startAutomation({ automationId: automationId });
            console.log('Start automation result:', result);
            this.showToast('Success', result, 'success');
            
            // Add a small delay to ensure server-side changes are committed
            await new Promise(resolve => setTimeout(resolve, 500));
            
            // Refresh both automation list and schedule status
            await Promise.all([
                this.loadAllAutomations(false),
                this.loadScheduleStatus(false)
            ]);
            
            console.log('Automations after refresh:', this.allAutomations);
            
        } catch (error) {
            console.error('Error starting automation:', error);
            this.showToast('Error', error.body.message, 'error');
        } finally {
            // Clear loading state
            this.loadingAutomationId = null;
            this.isLoadingAutomations = false;
            this.isLoadingSchedules = false;
        }
    }

    // Handle stop automation
    async handleStopAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        console.log('Stopping automation:', automationId);
        
        // Set loading state
        this.loadingAutomationId = automationId;
        this.isLoadingAutomations = true;
        this.isLoadingSchedules = true;
        
        try {
            const result = await stopAutomation({ automationId: automationId });
            console.log('Stop automation result:', result);
            this.showToast('Success', result, 'success');
            
            // Add a small delay to ensure server-side changes are committed
            await new Promise(resolve => setTimeout(resolve, 500));
            
            // Refresh both automation list and schedule status
            await Promise.all([
                this.loadAllAutomations(false),
                this.loadScheduleStatus(false)
            ]);
            
            console.log('Automations after refresh:', this.allAutomations);
            
        } catch (error) {
            console.error('Error stopping automation:', error);
            this.showToast('Error', error.body.message, 'error');
        } finally {
            // Clear loading state
            this.loadingAutomationId = null;
            this.isLoadingAutomations = false;
            this.isLoadingSchedules = false;
        }
    }

    // Handle run automation
    async handleRunAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        // Set loading state
        this.loadingAutomationId = automationId;
        this.isLoadingAutomations = true;
        
        try {
            const result = await triggerAutomation({ automationId: automationId });
            this.showToast('Success', result, 'success');
            
            // Refresh automation list to show updated last execution time
            await this.loadAllAutomations(false);
            
        } catch (error) {
            console.error('Error running automation:', error);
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

    // Handle refresh schedules
    async handleRefreshSchedules() {
        await this.loadScheduleStatus();
        this.showToast('Success', 'Schedule status refreshed', 'success');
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
        
        // Load all automations and schedule status
        await this.loadAllAutomations();
        await this.loadScheduleStatus();
        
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