import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
import getSMSTemplatePreviewWithRecipient from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplatePreviewWithRecipient';

export default class RI_CommunicationTypesSection extends LightningElement {
    _recordId;
    @api 
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        // When recordId becomes available, check if we have templates to preview
        // Note: recordId may be undefined in edit/clone mode, which is okay for preview
        if (this._emailTemplateId && !this._emailTemplateInitialized) {
            this._emailTemplateInitialized = true;
            this.loadEmailPreview(this._emailTemplateId);
        }
        if (this._smsTemplate && !this._smsTemplateInitialized) {
            this._smsTemplateInitialized = true;
            this.loadSmsPreview(this._smsTemplate);
        }
    }
    
    @api enableEmail = false;
    @api enableSMS = false;
    @api enableTask = false;
    @api isViewMode = false;
    @api communicationTypesError = '';
    @api targetObject;
    @api lifecycleStage = '';
    
    // Email configuration
    _emailTemplateId = '';
    _previousEmailTemplateId = '';
    _suppressAutoPreview = false; 
    _isLoadingData = false;
    
    @api 
    get emailTemplateId() {
        return this._emailTemplateId;
    }
    set emailTemplateId(value) {
        const previousValue = this._emailTemplateId;
        this._emailTemplateId = value;
        
        // Load preview when template changes, unless suppressed or data is being loaded
        if (value && value !== previousValue && !this._suppressAutoPreview && !this._isLoadingData) {
            this.loadEmailPreview(value);
        }
    }
    
    @api
    refreshEmailPreview() {
        if (this._emailTemplateId) {
            this.loadEmailPreview(this._emailTemplateId);
        }
    }
    
    @api
    startDataLoad() {
        this._isLoadingData = true;
    }
    
    @api
    setEmailConfigurationAndLoadPreview(templateId, senderType, recipientType, contactField) {
        // Suppress auto-preview
        this._suppressAutoPreview = true;
        this._isLoadingData = false; // Clear loading flag
        
        // Set all properties
        this.emailSenderType = senderType || 'DoNotReply';
        this.emailRecipientType = recipientType || 'Primary Contact';
        this.emailContactField = contactField || '';
        this._emailTemplateId = templateId || '';
        
        // Re-enable auto-preview
        this._suppressAutoPreview = false;
        
        // Load preview with all correct values
        if (this._emailTemplateId) {
            this.loadEmailPreview(this._emailTemplateId);
        }
    }
    
    @api emailSenderType = 'DoNotReply';
    @api emailRecipientType = 'Primary Contact';
    @api emailContactField = '';
    @api emailTemplateError = '';
    @api emailTemplateWarning = '';
    @api showContactField = false;
    @api isTemplateSelected = false;
    
    // SMS configuration
    _smsTemplate = '';
    @api 
    get smsTemplate() {
        return this._smsTemplate;
    }
    set smsTemplate(value) {
        const previousValue = this._smsTemplate;
        this._smsTemplate = value;
        
        // Load preview when template changes
        if (value && value !== previousValue) {
            this.loadSmsPreview(value);
        }
    }
    
    @api smsRecipientType = '';
    @api smsCustomMessage = '';
    @api smsTemplateError = '';
    @api smsTemplateWarning = '';
    @api smsRecipientTypeError = '';
    @api isSmsTemplateSelected = false;
    @track isSmsPreviewLoading = false;
    
    // Task configuration
    @api taskSubject = '';
    @api taskType = 'Call';
    @api taskPriority = 'Normal';
    @api taskAssigneeType = 'Record Owner';
    @api taskAssigneeQueue = '';
    @api taskRecordType = '';
    @api taskDescription = '';
    @api taskDueDateValue = '';
    @api taskDueDateLiteral = '';
    @api taskDynamicDays = '';
    @api taskSubjectError = '';
    
    // Due date modal
    @track showDueDateModal = false;
    @track isPreviewLoading = false;
    
    // Preview data
    @track emailPreviewData = null;
    @track smsPreviewData = null;
    
    // Options for comboboxes
    @api emailTemplateOptions = [];
    @api emailSenderTypeOptions = [];
    @api emailRecipientTypeOptions = [];
    @api smsTemplateOptions = [];

    @api smsRecipientTypeOptions = [];
    @api taskTypeOptions = [];
    @api taskPriorityOptions = [];
    @api taskAssigneeTypeOptions = [];
    @api taskAssigneeQueueOptions = [];
    @api taskRecordTypeOptions = [];
    
    @track isExpanded = false;
    @api isEditing = false; // Track if we're in edit/clone mode
    
    get accordionIcon() {
        return this.isExpanded ? 'utility:collapse_all' : 'utility:expand_all';
    }
    
    get contentClass() {
        return this.isExpanded ? 'section-content expanded' : 'section-content collapsed';
    }
    
    get emailButtonClass() {
        return this.enableEmail ? 'communication-type-button active' : 'communication-type-button';
    }
    
    get smsButtonClass() {
        return this.enableSMS ? 'communication-type-button active' : 'communication-type-button';
    }
    
    get taskButtonClass() {
        return this.enableTask ? 'communication-type-button active' : 'communication-type-button';
    }

    get showDynamicDays() {
        return this.taskDueDateLiteral === 'TODAY';
    }

    get showQueueSelection() {
        return this.taskAssigneeType === 'Queue';
    }

    get dueDateButtonLabel() {
        if (this.taskDueDateValue) {
            return `Due Date: ${this.taskDueDateValue}`;
        } else if (this.taskDueDateLiteral) {
            const literalLabel = this.dateLiteralOptions.find(option => option.value === this.taskDueDateLiteral)?.label || this.taskDueDateLiteral;
            if (this.taskDueDateLiteral === 'TODAY' && this.taskDynamicDays) {
                const days = parseInt(this.taskDynamicDays);
                const operator = days >= 0 ? '+' : '';
                return `Due Date: ${literalLabel} ${operator}${days} days`;
            }
            return `Due Date: ${literalLabel}`;
        }
        return 'Configure Due Date';
    }

    get dateLiteralOptions() {
        return [
            { label: 'Today', value: 'TODAY' }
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

    
    connectedCallback() {
        // Expand section if in edit/clone mode
        if (this.isEditing) {
            this.isExpanded = true;
        }
    }
    
    renderedCallback() {
        // Render email preview if data is available and hasn't been rendered yet
        if (this.emailPreviewData && this.emailPreviewData.body) {
            const previewContainer = this.template.querySelector('.preview-body');
            if (previewContainer && !previewContainer.hasChildNodes()) {
                previewContainer.innerHTML = this.emailPreviewData.body;
            }
        }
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

    // Public API to force re-validation of template pickers after programmatic changes
    @api
    resetEmailTemplateValidity() {
        // Defer to next tick so bound value has propagated before re-validating
        setTimeout(() => {
            const combo = this.template.querySelector('lightning-combobox[data-id="emailTemplate"]');
            if (combo && combo.reportValidity) {
                combo.reportValidity();
            }
        }, 0);
    }

    @api
    resetSmsTemplateValidity() {
        // Defer to next tick so bound value has propagated before re-validating
        setTimeout(() => {
            const combo = this.template.querySelector('lightning-combobox[data-id="smsTemplate"]');
            if (combo && combo.reportValidity) {
                combo.reportValidity();
            }
        }, 0);
    }
    
    handleEmailToggle() {
        this.dispatchEvent(new CustomEvent('emailtoggle', {
            detail: { value: !this.enableEmail }
        }));
        
        // Scroll to email configuration if enabling
        if (!this.enableEmail) {
            setTimeout(() => {
                const emailSection = this.template.querySelector('.email-configuration-section');
                if (emailSection) {
                    emailSection.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }
            }, 100);
        }
    }
    
    handleSMSToggle() {
        this.dispatchEvent(new CustomEvent('smstoggle', {
            detail: { value: !this.enableSMS }
        }));
        
        // Scroll to SMS configuration if enabling
        if (!this.enableSMS) {
            setTimeout(() => {
                const smsSection = this.template.querySelector('.sms-configuration-section');
                if (smsSection) {
                    smsSection.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }
            }, 100);
        }
    }

    
    handleTaskToggle() {
        this.dispatchEvent(new CustomEvent('tasktoggle', {
            detail: { value: !this.enableTask }
        }));
        
        // Scroll to task configuration if enabling
        if (!this.enableTask) {
            setTimeout(() => {
                const taskSection = this.template.querySelector('.task-configuration-section');
                if (taskSection) {
                    taskSection.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }
            }, 100);
        }
    }
    
    handleEmailTemplateChange(event) {
        this.dispatchEvent(new CustomEvent('emailtemplatechange', {
            detail: { value: event.detail.value }
        }));
        
        // Automatically load preview when template changes
        if (event.detail.value) {
            this.loadEmailPreview(event.detail.value);
        } else {
            this.emailPreviewData = null;
        }
    }
    
    async loadEmailPreview(templateId, recipientTypeOverride = null, senderTypeOverride = null) {
        // Use override values if provided, otherwise use current property values
        const recipientType = recipientTypeOverride || this.emailRecipientType || 'Primary Contact';
        const senderType = senderTypeOverride || this.emailSenderType || 'DoNotReply';
        
        this.isPreviewLoading = true;
        try {
            const preview = await getEmailTemplatePreview({ 
                templateId: templateId,
                recordId: this._recordId || null, // Pass null if recordId is undefined
                recipientType: recipientType,
                senderType: senderType
            });
            
            // Build sender display using name and email from preview
            let senderDisplay = senderType; // fallback
            if (preview.senderName && preview.senderEmail) {
                senderDisplay = `${preview.senderName} (${preview.senderEmail})`;
            } else if (preview.senderName) {
                senderDisplay = preview.senderName;
            }
            
            // Build recipient display using name and email from preview
            let recipientDisplay = recipientType; // fallback
            if (preview.recipientName && preview.recipientEmail) {
                recipientDisplay = `${preview.recipientName} (${preview.recipientEmail})`;
            } else if (preview.recipientName) {
                recipientDisplay = preview.recipientName;
            }
            
            this.emailPreviewData = {
                sender: senderDisplay,
                recipient: recipientDisplay,
                subject: preview.subject,
                body: preview.body
            };
            
            // Render HTML directly in preview container
            this.renderEmailPreview(preview.body);
        } catch (error) {
            console.error('Error loading email template preview:', error);
            this.emailPreviewData = null;
        } finally {
            this.isPreviewLoading = false;
        }
    }
    
    handleEmailSenderTypeChange(event) {
        const newSenderType = event.detail.value;
        
        // Update local property
        this.emailSenderType = newSenderType;
        
        this.dispatchEvent(new CustomEvent('emailsendertypechange', {
            detail: { value: newSenderType }
        }));
        
        // Reload preview when sender type changes, passing the new value directly
        if (this._emailTemplateId) {
            this.loadEmailPreview(this._emailTemplateId, null, newSenderType);
        }
    }
    
    handleEmailRecipientTypeChange(event) {
        const newRecipientType = event.detail.value;
        
        // Update local property
        this.emailRecipientType = newRecipientType;
        
        this.dispatchEvent(new CustomEvent('emailrecipienttypechange', {
            detail: { value: newRecipientType }
        }));
        
        // Reload preview when recipient type changes, passing the new value directly
        if (this._emailTemplateId) {
            this.loadEmailPreview(this._emailTemplateId, newRecipientType, null);
        }
    }
    
    handleEmailContactFieldChange(event) {
        this.dispatchEvent(new CustomEvent('emailcontactfieldchange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleSMSTemplateChange(event) {
        this.dispatchEvent(new CustomEvent('smstemplatechange', {
            detail: { value: event.detail.value }
        }));
        
        // Automatically load preview when template changes
        if (event.detail.value) {
            this.loadSmsPreview(event.detail.value);
        } else {
            this.smsPreviewData = null;
        }
    }
    
    async loadSmsPreview(templateId, recipientTypeOverride = null) {
        console.log('loadSmsPreview called with templateId:', templateId, 'recordId:', this._recordId);
        
        // Use override value if provided, otherwise use current property value
        const recipientType = recipientTypeOverride || this.smsRecipientType || 'Primary Contact';
        
        this.isSmsPreviewLoading = true;
        try {
            const preview = await getSMSTemplatePreviewWithRecipient({ 
                templateId: templateId,
                recordId: this._recordId || null, // Pass null if recordId is undefined
                recipientType: recipientType
            });
            
            // Get template name from the options
            const selectedTemplate = this.smsTemplateOptions.find(opt => opt.value === templateId);
            
            this.smsPreviewData = {
                templateName: selectedTemplate ? selectedTemplate.label : 'SMS Template',
                recipient: recipientType,
                body: preview // preview is the string itself, not an object
            };
        } catch (error) {
            console.error('Error loading SMS template preview:', error);
            this.smsPreviewData = null;
        } finally {
            this.isSmsPreviewLoading = false;
        }
    }
    
    handleSMSRecipientTypeChange(event) {
        const newRecipientType = event.detail.value;
        
        this.dispatchEvent(new CustomEvent('smsrecipienttypechange', {
            detail: { value: newRecipientType }
        }));
        
        // Update preview recipient type when it changes
        if (this._smsTemplate) {
            this.loadSmsPreview(this._smsTemplate, newRecipientType);
        }
    }


    handleCreateSmsTemplate() {
        this.dispatchEvent(new CustomEvent('createsmstemplate'));
    }
    
    handleSMSCustomMessageChange(event) {
        this.dispatchEvent(new CustomEvent('smscustommessagechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTaskSubjectChange(event) {
        this.dispatchEvent(new CustomEvent('tasksubjectchange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTaskTypeChange(event) {
        this.dispatchEvent(new CustomEvent('tasktypechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTaskPriorityChange(event) {
        this.dispatchEvent(new CustomEvent('taskprioritychange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTaskAssigneeTypeChange(event) {
        this.dispatchEvent(new CustomEvent('taskassigneetypechange', {
            detail: { value: event.detail.value }
        }));
    }

    handleTaskAssigneeQueueChange(event) {
        this.dispatchEvent(new CustomEvent('taskassigneequeuechange', {
            detail: { value: event.detail.value }
        }));
    }

    handleTaskRecordTypeChange(event) {
        this.dispatchEvent(new CustomEvent('taskrecordtypechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTaskDescriptionChange(event) {
        this.dispatchEvent(new CustomEvent('taskdescriptionchange', {
            detail: { value: event.detail.value }
        }));
    }

    handleTaskDueDateChange(event) {
        this.dispatchEvent(new CustomEvent('taskduedatechange', {
            detail: { value: event.detail.value }
        }));
    }

    handleTaskDueDateLiteralChange(event) {
        this.dispatchEvent(new CustomEvent('taskduedateliteralchange', {
            detail: { value: event.detail.value }
        }));
    }

    handleTaskDynamicDaysChange(event) {
        this.dispatchEvent(new CustomEvent('taskdynamicdayschange', {
            detail: { value: event.detail.value }
        }));
    }

    handleOpenDueDateModal() {
        this.showDueDateModal = true;
        // Refresh the modal values when opening
        setTimeout(() => {
            const modal = this.template.querySelector('c-ri_-task-due-date-modal');
            if (modal && modal.refreshValues) {
                modal.refreshValues();
            }
        }, 100);
    }

    handleDueDateModalApply(event) {
        const { dueDateValue, dueDateLiteral, dynamicDays } = event.detail;
        
        // Dispatch events to update the parent component
        this.dispatchEvent(new CustomEvent('taskduedatechange', {
            detail: { value: dueDateValue }
        }));
        
        this.dispatchEvent(new CustomEvent('taskduedateliteralchange', {
            detail: { value: dueDateLiteral }
        }));
        
        this.dispatchEvent(new CustomEvent('taskdynamicdayschange', {
            detail: { value: dynamicDays }
        }));
        
        this.showDueDateModal = false;
    }

    handleDueDateModalCancel() {
        this.showDueDateModal = false;
    }
    
    handlePreviewTemplate() {
        this.isPreviewLoading = true;
        this.dispatchEvent(new CustomEvent('previewtemplate', {
            detail: { isLoading: true }
        }));
    }

    @api
    clearPreviewLoading() {
        this.isPreviewLoading = false;
    }

    @api
    clearSmsPreviewLoading() {
        this.isSmsPreviewLoading = false;
    }
    
    // Render email preview HTML directly
    renderEmailPreview(htmlContent) {
        const previewContainer = this.template.querySelector('.preview-body');
        if (previewContainer && htmlContent) {
            previewContainer.innerHTML = htmlContent;
        }
    }
    
    // Computed properties for button states
    get isCreateEmailTemplateDisabled() {
        return !this.lifecycleStage || this.lifecycleStage === '';
    }
    
    get isCreateSmsTemplateDisabled() {
        return !this.lifecycleStage || this.lifecycleStage === '';
    }
    
    handleCreateTemplate() {
        this.dispatchEvent(new CustomEvent('createtemplate', {
            detail: {
                recipientType: this.emailRecipientType,
                targetObjectType: this.targetObject
            }
        }));
    }

    handleBack() {
        this.dispatchEvent(new CustomEvent('navigateback'));
    }
}
