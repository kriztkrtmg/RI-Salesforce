import { LightningElement, track, api } from 'lwc';

export default class RI_CommunicationTypesSection extends LightningElement {
    @api enableEmail = false;
    @api enableSMS = false;
    @api enableTask = false;
    @api communicationTypesError = '';
    
    // Email configuration
    @api emailTemplateId = '';
    @api emailSenderType = 'NoReply';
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
    
    // Task configuration
    @api taskSubject = '';
    @api taskType = 'Call';
    @api taskPriority = 'Normal';
    @api taskAssigneeType = 'Record Owner';
    @api taskAssigneeField = '';
    @api taskDescription = '';
    @api taskSubjectError = '';
    
    // Options for comboboxes
    @api emailTemplateOptions = [];
    @api emailSenderTypeOptions = [];
    @api emailRecipientTypeOptions = [];
    @api smsRecipientTypeOptions = [];
    @api taskTypeOptions = [];
    @api taskPriorityOptions = [];
    @api taskAssigneeTypeOptions = [];
    
    @track isExpanded = false;
    
    get accordionIcon() {
        return this.isExpanded ? 'utility:chevrondown' : 'utility:chevronright';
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
    
    handleToggle() {
        this.isExpanded = !this.isExpanded;
    }
    
    handleEmailToggle() {
        this.dispatchEvent(new CustomEvent('emailtoggle', {
            detail: { value: !this.enableEmail }
        }));
    }
    
    handleSMSToggle() {
        this.dispatchEvent(new CustomEvent('smstoggle', {
            detail: { value: !this.enableSMS }
        }));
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
    
    handleTaskAssigneeFieldChange(event) {
        this.dispatchEvent(new CustomEvent('taskassigneefieldchange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTaskDescriptionChange(event) {
        this.dispatchEvent(new CustomEvent('taskdescriptionchange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handlePreviewTemplate() {
        this.dispatchEvent(new CustomEvent('previewtemplate'));
    }
}
