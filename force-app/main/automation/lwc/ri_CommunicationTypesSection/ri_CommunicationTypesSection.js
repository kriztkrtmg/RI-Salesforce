import { LightningElement, track, api } from 'lwc';

export default class RI_CommunicationTypesSection extends LightningElement {
    @api enableEmail = false;
    @api enableSMS = false;
    @track _internalSMS = false;
    @api enableTask = false;
    @api communicationTypesError = '';
    @api targetObject;
    
    // Email configuration
    @api emailTemplateId = '';
    @api emailSenderType = 'DoNotReply';
    @api emailRecipientType = 'Primary Contact';
    @api emailContactField = '';
    @api emailTemplateError = '';
    @api showContactField = false;
    @api isTemplateSelected = false;
    
    // SMS configuration
    @api smsTemplate = '';
    @api smsRecipientType = 'Primary Contact Mobile';
    @api smsPhoneField = '';
    @api smsCustomMessage = '';
    @api smsTemplateError = '';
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
    
    get accordionIcon() {
        return this.isExpanded ? 'utility:down' : 'utility:right';
    }
    
    get contentClass() {
        return this.isExpanded ? 'section-content expanded' : 'section-content collapsed';
    }
    
    get emailButtonClass() {
        return this.enableEmail ? 'communication-type-button active' : 'communication-type-button';
    }
    
    get smsButtonClass() {
        return this._internalSMS ? 'communication-type-button active' : 'communication-type-button';
    }
    
    get taskButtonClass() {
        return this.enableTask ? 'communication-type-button active' : 'communication-type-button';
    }

    get previewButtonLabel() {
        return this.isPreviewLoading ? 'Loading' : 'Preview';
    }

    get previewButtonIcon() {
        return this.isPreviewLoading ? 'utility:spinner' : 'utility:preview';
    }

    get smsPreviewButtonLabel() {
        return this.isSmsPreviewLoading ? 'Loading' : 'Preview';
    }

    get smsPreviewButtonIcon() {
        return this.isSmsPreviewLoading ? 'utility:spinner' : 'utility:preview';
    }

    get showSmsPhoneField() {
        return this.smsRecipientType === 'Custom Field';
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

    
    handleToggle() {
        this.isExpanded = !this.isExpanded;
    }
    
    handleEmailToggle() {
        this.dispatchEvent(new CustomEvent('emailtoggle', {
            detail: { value: !this.enableEmail }
        }));
    }
    
    handleSMSToggle() {
        this._internalSMS = !this._internalSMS;
        this.dispatchEvent(new CustomEvent('smstoggle', {
            detail: { value: this._internalSMS }
        }));
    }

    handlePreviewSmsTemplate() {
        this.isSmsPreviewLoading = true;
        this.dispatchEvent(new CustomEvent('previewsmstemplate', {
            detail: { isLoading: true }
        }));
    }

    handleCreateSmsTemplate() {
        this.dispatchEvent(new CustomEvent('createsmstemplate'));
    }
    
    handleTaskToggle() {
        this.dispatchEvent(new CustomEvent('tasktoggle', {
            detail: { value: !this.enableTask }
        }));
    }
    
    handleEmailTemplateChange(event) {
        this.dispatchEvent(new CustomEvent('emailtemplatechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleEmailSenderTypeChange(event) {
        this.dispatchEvent(new CustomEvent('emailsendertypechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleEmailRecipientTypeChange(event) {
        this.dispatchEvent(new CustomEvent('emailrecipienttypechange', {
            detail: { value: event.detail.value }
        }));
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
    }
    
    handleSMSRecipientTypeChange(event) {
        this.dispatchEvent(new CustomEvent('smsrecipienttypechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleSMSPhoneFieldChange(event) {
        this.dispatchEvent(new CustomEvent('smsphonefieldchange', {
            detail: { value: event.detail.value }
        }));
    }

    handlePreviewSmsTemplate() {
        this.isSmsPreviewLoading = true;
        this.dispatchEvent(new CustomEvent('previewsmstemplate', {
            detail: { isLoading: true }
        }));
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
    
    handleCreateTemplate() {
        this.dispatchEvent(new CustomEvent('createtemplate', {
            detail: {
                recipientType: this.emailRecipientType,
                targetObjectType: this.targetObject
            }
        }));
    }
}
