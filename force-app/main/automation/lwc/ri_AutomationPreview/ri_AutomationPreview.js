import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSMSTemplatePreview from '@salesforce/apex/RI_CommAutomationSMSTemplateHelper.getSMSTemplatePreview';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
import sendTestAutomationEmail from '@salesforce/apex/RI_OnboardingSequenceController.sendTestAutomationEmail';
import getSampleRecordIdForAutomation from '@salesforce/apex/RI_CommAutomationDashboardController.getSampleRecordIdForAutomation';

export default class RI_AutomationPreview extends LightningElement {
    @api showModal = false;
    @api recordId = null;
    @api selectedChannel = null; // 'email', 'sms', 'task', or null for all
    
    _automation = null;
    @track smsTemplateBody = '';
    @track smsTemplateName = '';
    
    @api
    get automation() {
        return this._automation;
    }
    
    set automation(value) {
        this._automation = value;
        // Load SMS template body when automation is set
        this.loadSMSTemplateBody();
        // Load email preview when automation data changes
        if (this.automation && this.hasEmail) {
            this.loadEmailPreview();
        }
    }

    @track previewEmailSubject = '';
    @track previewEmailContent = '';
    @track previewRecipientName = '';
    @track previewRecipientEmail = '';
    @track previewRecipientType = '';
    @track previewSenderName = '';
    @track previewSenderEmail = '';
    @track previewSenderType = '';
    @track isLoading = false;

    // Test email state (always sent to current user)
    @track isSendingTestEmail = false;

    get hasEmail() {
        // If a specific channel is selected, only show that channel
        if (this.selectedChannel && this.selectedChannel !== 'email') {
            return false;
        }
        
        // Check for both data structures: relationship fields or flattened properties
        if (this.automation && this.automation.Email_Automations__r && this.automation.Email_Automations__r.length > 0) {
            return true;
        }
        return this.automation && this.automation.hasEmail === true;
    }

    get hasTask() {
        // If a specific channel is selected, only show that channel
        if (this.selectedChannel && this.selectedChannel !== 'task') {
            return false;
        }
        
        // Check for both data structures: relationship fields or flattened properties
        if (this.automation && this.automation.Task_Automations__r && this.automation.Task_Automations__r.length > 0) {
            return true;
        }
        return this.automation && this.automation.hasTask === true;
    }

    get hasSMS() {
        // If a specific channel is selected, only show that channel
        if (this.selectedChannel && this.selectedChannel !== 'sms') {
            return false;
        }
        
        // Check for both data structures: relationship fields or flattened properties
        if (this.automation && this.automation.SMS_Automations__r && this.automation.SMS_Automations__r.length > 0) {
            return true;
        }
        return this.automation && this.automation.hasSMS === true;
    }

    get emailAutomation() {
        if (this.automation && this.automation.Email_Automations__r && this.automation.Email_Automations__r.length > 0) {
            return this.automation.Email_Automations__r[0];
        }
        // Return a mock object with flattened properties for onboarding sequence data
        return this.automation && this.automation.hasEmail ? {
            Email_Template__c: this.automation.emailTemplateId,
            Recipient_Type__c: this.automation.recipientType,
            Sender_Type__c: this.automation.senderType
        } : null;
    }

    get taskAutomation() {
        if (this.automation && this.automation.Task_Automations__r && this.automation.Task_Automations__r.length > 0) {
            return this.automation.Task_Automations__r[0];
        }
        // Return a mock object with flattened properties for onboarding sequence data
        return this.automation && this.automation.hasTask ? {
            Task_Subject__c: this.automation.taskSubject,
            Task_Description__c: this.automation.taskDescription,
            Task_Type__c: this.automation.taskType,
            Task_Priority__c: this.automation.taskPriority,
            Assignee_Type__c: this.automation.taskAssigneeType,
            Assignee_Queue__c: this.automation.taskAssigneeQueue,
            Due_Date_Value__c: this.automation.taskDueDateValue,
            Due_Date_Literal__c: this.automation.taskDueDateLiteral,
            Dynamic_Days__c: this.automation.taskDynamicDays
        } : null;
    }

    get smsAutomation() {
        if (this.automation && this.automation.SMS_Automations__r && this.automation.SMS_Automations__r.length > 0) {
            return this.automation.SMS_Automations__r[0];
        }
        // Return a mock object with flattened properties for onboarding sequence data
        return this.automation && this.automation.hasSMS ? {
            SMS_Template__c: this.automation.smsTemplateName,
            Recipient_Type__c: this.automation.smsRecipientType,
            Custom_Message__c: this.automation.smsCustomMessage
        } : null;
    }

    get automationName() {
        return this.automation ? (this.automation.Name || this.automation.name) : '';
    }

    // Task properties
    get taskSubject() {
        return this.taskAutomation ? this.taskAutomation.Task_Subject__c : '';
    }

    get taskDescription() {
        return this.taskAutomation ? this.taskAutomation.Task_Description__c : '';
    }

    get taskType() {
        return this.taskAutomation ? this.taskAutomation.Task_Type__c : '';
    }

    get taskPriority() {
        return this.taskAutomation ? this.taskAutomation.Task_Priority__c : '';
    }

    get taskAssigneeType() {
        return this.taskAutomation ? this.taskAutomation.Assignee_Type__c : '';
    }

    get taskAssigneeQueue() {
        return this.taskAutomation ? this.taskAutomation.Assignee_Queue__c : '';
    }

    get taskDueDateValue() {
        return this.taskAutomation ? this.taskAutomation.Due_Date_Value__c : null;
    }

    get taskDueDateLiteral() {
        return this.taskAutomation ? this.taskAutomation.Due_Date_Literal__c : '';
    }

    get taskDynamicDays() {
        return this.taskAutomation ? this.taskAutomation.Dynamic_Days__c : null;
    }

    get computedTaskDueDate() {
        // If there's a specific due date value, show it
        if (this.taskDueDateValue) {
            return this.taskDueDateValue;
        }
        
        // If there's no due date value, show literal + dynamic days
        if (this.taskDueDateLiteral) {
            let displayText = this.taskDueDateLiteral;
            
            // Add dynamic days if available
            if (this.taskDynamicDays !== null && this.taskDynamicDays !== undefined) {
                const dynamicDays = this.taskDynamicDays;
                if (dynamicDays > 0) {
                    displayText += ` + ${dynamicDays} days`;
                } else if (dynamicDays < 0) {
                    displayText += ` ${dynamicDays} days`; // Negative already has the minus sign
                }
            }
            
            return displayText;
        }
        
        return 'No due date set';
    }

    // SMS properties
    get smsTemplateName() {
        // For onboarding sequence data, use the template name directly
        if (this.automation && this.automation.smsTemplateName) {
            return this.automation.smsTemplateName;
        }
        // Return the loaded template name
        return this.smsTemplateName;
    }

    get smsRecipientType() {
        return this.smsAutomation ? this.smsAutomation.Recipient_Type__c : '';
    }

    get smsCustomMessage() {
        return this.smsAutomation ? this.smsAutomation.Custom_Message__c : '';
    }

    get smsTemplateBody() {
        // For onboarding sequence data, use the template body directly
        if (this.automation && this.automation.smsTemplateBody) {
            return this.automation.smsTemplateBody;
        }
        // Return the loaded template body
        return this.smsTemplateBody;
    }

    // Load SMS template preview
    async loadSMSTemplateBody() {
        if (!this.automation || !this.hasSMS) {
            this.smsTemplateBody = '';
            this.smsTemplateName = '';
            return;
        }

        // For onboarding sequence data, template data is already available
        if (this.automation.smsTemplateBody) {
            this.smsTemplateBody = this.automation.smsTemplateBody;
            this.smsTemplateName = this.automation.smsTemplateName || '';
            return;
        }

        // For regular automation data, fetch template preview with merge fields resolved.
        const templateId = this.smsAutomation?.SMS_Template__c;
        if (templateId) {
            try {
                // Prefer explicit recordId if provided (e.g., onboarding context); otherwise
                // reuse the same sample-record logic used for email preview so that SMS
                // preview is also merged against a real record.
                let previewRecordId = this.recordId;
                if (!previewRecordId && this.automation && this.automation.Id) {
                    try {
                        previewRecordId = await getSampleRecordIdForAutomation({
                            automationId: this.automation.Id
                        });
                    } catch (e) {
                        // Fallback silently if no sample record is available.
                    }
                }

                const templatePreview = await getSMSTemplatePreview({ 
                    templateId: templateId, 
                    recordId: previewRecordId 
                });
                this.smsTemplateBody = templatePreview || '';
                this.smsTemplateName = this.automation.smsTemplateName || '';
            } catch (error) {
                console.error('Error loading SMS template preview:', error);
                this.smsTemplateBody = '';
                this.smsTemplateName = '';
            }
        }
    }

    // Email properties
    get emailRecipientType() {
        return this.emailAutomation ? this.emailAutomation.Recipient_Type__c : '';
    }

    get emailSenderType() {
        return this.emailAutomation ? this.emailAutomation.Sender_Type__c : '';
    }

    get emailRecipientDisplay() {
        if (this.previewRecipientName && this.previewRecipientEmail) {
            return `${this.previewRecipientName} (${this.previewRecipientEmail})`;
        } else if (this.previewRecipientName) {
            return this.previewRecipientName;
        } else if (this.previewRecipientType) {
            return this.previewRecipientType;
        }
        return 'Unknown';
    }

    get emailSenderDisplay() {
        if (this.previewSenderName && this.previewSenderEmail) {
            return `${this.previewSenderName} (${this.previewSenderEmail})`;
        } else if (this.previewSenderName) {
            return this.previewSenderName;
        } else if (this.previewSenderType) {
            return this.previewSenderType;
        }
        return 'Unknown';
    }

    get isSendTestDisabled() {
        // Disable if there is no email channel, no template, or while loading/sending
        return (
            !this.hasEmail ||
            !this.emailAutomation ||
            !this.emailAutomation.Email_Template__c ||
            this.isLoading ||
            this.isSendingTestEmail
        );
    }

    get testEmailButtonLabel() {
        return this.isSendingTestEmail ? 'Sending Test…' : 'Send Test Email';
    }

    connectedCallback() {
        // Email preview will be loaded by the setter when automation data is available
        // This ensures we don't load it twice
    }
    
    renderedCallback() {
        // Render email preview if data is available and hasn't been rendered yet
        if (this.previewEmailContent) {
            const previewContainer = this.template.querySelector('.email-body');
            if (previewContainer && !previewContainer.hasChildNodes()) {
                previewContainer.innerHTML = this.previewEmailContent;
            }
        }
    }

    async loadEmailPreview() {
        
        if (!this.emailAutomation || !this.emailAutomation.Email_Template__c) {
            this.previewEmailSubject = 'No email template configured';
            this.previewEmailContent = 'This automation does not have an email template configured.';
            return;
        }
        
        // Check if template ID looks valid (should be 18 characters)
        const templateId = this.emailAutomation.Email_Template__c;
        if (templateId.length < 15) {
            this.previewEmailSubject = 'Invalid email template';
            this.previewEmailContent = 'The email template ID is invalid or corrupted.';
            return;
        }

        this.isLoading = true;
        try {
            // Prefer explicit recordId when provided (e.g., onboarding sequence preview).
            // Otherwise, for lifecycle/global previews, use a sample record that matches
            // the automation's criteria so merge fields resolve meaningfully.
            let previewRecordId = this.recordId;
            if (!previewRecordId && this.automation && this.automation.Id) {
                try {
                    previewRecordId = await getSampleRecordIdForAutomation({
                        automationId: this.automation.Id
                    });
                } catch (e) {
                    // Fallback silently if no sample record is available
                }
            }

            const result = await getEmailTemplatePreview({
                templateId: this.emailAutomation.Email_Template__c,
                recordId: previewRecordId,
                recipientType: this.emailAutomation.Recipient_Type__c || 'Primary Contact',
                senderType: this.emailAutomation.Sender_Type__c || 'DoNotReply'
            });

            this.previewEmailSubject = result.subject || '';
            this.previewEmailContent = result.body || '';
            this.previewRecipientName = result.recipientName || '';
            this.previewRecipientEmail = result.recipientEmail || '';
            this.previewRecipientType = result.recipientType || '';
            this.previewSenderName = result.senderName || '';
            this.previewSenderEmail = result.senderEmail || '';
            this.previewSenderType = result.senderType || '';
            
            // Render HTML directly in preview container
            this.renderEmailPreview(result.body);
        } catch (error) {
            console.error('Error loading email preview:', error);
            
            // Check if it's an invalid cross reference error
            if (error.body?.message && error.body.message.includes('INVALID_CROSS_REFERENCE_KEY')) {
                this.previewEmailSubject = 'Email template not found';
                this.previewEmailContent = 'The email template associated with this automation could not be found. The template may have been deleted or the automation configuration is corrupted.';
            } else {
                this.previewEmailSubject = 'Preview not available';
                this.previewEmailContent = 'Email template preview could not be loaded: ' + (error.body?.message || error.message);
            }
        } finally {
            this.isLoading = false;
        }
    }

    // Render email preview HTML directly
    renderEmailPreview(htmlContent) {
        const previewContainer = this.template.querySelector('.email-body');
        if (previewContainer && htmlContent) {
            previewContainer.innerHTML = htmlContent;
        }
    }

    async handleSendTestEmail() {
        if (!this.emailAutomation || !this.emailAutomation.Email_Template__c) {
            return;
        }

        this.isSendingTestEmail = true;
        try {
            const userEmail = await sendTestAutomationEmail({
                subject: this.previewEmailSubject || 'Test Email',
                htmlBody: this.previewEmailContent || null,
                textBody: null
            });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Test email sent',
                    message: userEmail
                        ? `A test email has been sent to ${userEmail}.`
                        : 'A test email has been sent to your user email address.',
                    variant: 'success'
                })
            );
        } catch (error) {
            console.error('Error sending test email:', error);
            const message =
                error?.body?.message ||
                error?.message ||
                'Failed to send test email';
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message,
                    variant: 'error'
                })
            );
        } finally {
            this.isSendingTestEmail = false;
        }
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick(event) {
        // Close modal when clicking on backdrop
        if (event.target === event.currentTarget) {
            this.handleClose();
        }
    }
}
