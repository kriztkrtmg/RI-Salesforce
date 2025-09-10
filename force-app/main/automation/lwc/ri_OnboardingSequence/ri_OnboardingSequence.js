import { LightningElement, api, track } from 'lwc';
import getRecordAutomations from '@salesforce/apex/RI_OnboardingSequenceController.getRecordAutomations';
import toggleAutomationForRecord from '@salesforce/apex/RI_OnboardingSequenceController.toggleAutomationForRecord';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
import rescheduleAutomation from '@salesforce/apex/RI_OnboardingSequenceController.rescheduleAutomation';
import triggerAutomationImmediately from '@salesforce/apex/RI_OnboardingSequenceController.triggerAutomationImmediately';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiOnboardingSequence extends LightningElement {
    @api recordId;
    @track automations = [];
    @track loading = true;
    @track error;
    @track showPreviewModal = false;
    @track previewEmailContent = '';
    @track previewEmailSubject = '';
    @track selectedAutomation = null;
    @track showAddAutomationModal = false;
    @track showRescheduleModal = false;
    @track newExecutionDateTime = '';
    @track rescheduleReason = '';
    @track isRescheduling = false;
    @track selectedAutomationForReschedule = null;
    @track showTriggerModal = false;
    @track isTriggering = false;
    @track selectedAutomationForTrigger = null;
    @track triggerReason = '';

    // All automations in a single list
    @track allAutomations = [];

    connectedCallback() {
        this.loadAutomations();
    }

    renderedCallback() {
        this.removeToggleLabels();
    }

    removeToggleLabels() {
        // Remove any labels that appear with toggle switches
        const toggleLabels = this.template.querySelectorAll('.toggle-section .slds-form-element__label, .toggle-section label');
        toggleLabels.forEach(label => {
            if (label && label.textContent && (label.textContent.includes('Active') || label.textContent.includes('Inactive'))) {
                label.style.display = 'none';
                label.style.visibility = 'hidden';
                label.style.opacity = '0';
                label.style.height = '0';
                label.style.width = '0';
                label.style.overflow = 'hidden';
                label.style.position = 'absolute';
                label.style.clip = 'rect(0, 0, 0, 0)';
            }
        });
    }

    loadAutomations() {
        if (!this.recordId) {
            this.loading = false;
            this.error = 'No record ID provided';
            return;
        }

        this.loading = true;
        this.error = null;


        getRecordAutomations({ recordId: this.recordId })
            .then(result => {
                if (result && result.length > 0) {
                    // Automations found, continue processing
                } else {
                    // No automations found, continue with empty array
                }
                this.automations = result || [];
                this.processAutomations();
                this.loading = false;
            })
            .catch(error => {
                console.error('Error loading automations:', error);
                this.error = error.body?.message || error.message || 'Error loading automations';
                this.loading = false;
                this.automations = [];
                this.recentAutomations = [];
                this.upcomingAutomations = [];
            });
    }

    processAutomations() {
        this.allAutomations = [];

        if (!this.automations || !Array.isArray(this.automations)) {
            console.warn('No automations data available');
            return;
        }


        this.automations.forEach(automation => {
            try {
                
                // Handle null or invalid execution time
                let executionDate = null;
                let formattedExecutionDateTime = '';
                
                // Check for executionTime (from Apex controller)
                if (automation.executionTime) {
                    executionDate = new Date(automation.executionTime);
                    // Check if the date is valid
                    if (isNaN(executionDate.getTime())) {
                        executionDate = null;
                    } else {
                        // Format to show both date and time (e.g., "Dec 15, 2024, 2:30 PM")
                        const dateStr = executionDate.toLocaleDateString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric'
                        });
                        const timeStr = executionDate.toLocaleTimeString('en-US', {
                            hour: 'numeric',
                            minute: '2-digit',
                            hour12: true
                        });
                        formattedExecutionDateTime = `${dateStr}, ${timeStr}`;
                    }
                } else if (automation.formattedExecutionDate) {
                    // Fallback to original property if executionTime is not available
                    formattedExecutionDateTime = automation.formattedExecutionDate;
                }
                
                
                // Create a new object with computed properties
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isOnboardingEnabled, // Use the onboarding status
                    formattedExecutionDateTime: formattedExecutionDateTime,
                    executionDate: executionDate, // Store for sorting
                    displayDescription: automation.isReschedule ? automation.rescheduleReason : (automation.description || automation.appliesTo || 'No description')
                };
                
                this.allAutomations.push(enhancedAutomation);
            } catch (error) {
                console.error('Error processing automation:', automation, error);
                // Add as fallback
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isOnboardingEnabled || true, // Default to true if not set
                    formattedExecutionDateTime: automation.formattedExecutionDate || '',
                    executionDate: null,
                    displayDescription: automation.isReschedule ? automation.rescheduleReason : (automation.description || automation.appliesTo || 'No description')
                };
                this.allAutomations.push(enhancedAutomation);
            }
        });
        
    }



    handleToggleAutomation(event) {
        const automationId = event.target.dataset.id;
        const isEnabled = event.target.checked;

        // Find automation details for confirmation
        const automation =
            (this.allAutomations && this.allAutomations.find(a => a.id === automationId)) ||
            (this.automations && this.automations.find(a => a.id === automationId));
        
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        // Show detailed confirmation
        const confirmed = this.showOnboardingToggleConfirmation(automation, isEnabled);
        if (!confirmed) {
            // Revert UI toggle if cancelled
            event.target.checked = !isEnabled;
            return;
        }

        this.loading = true;

        toggleAutomationForRecord({
            automationId: automationId,
            recordId: this.recordId,
            isEnabled: isEnabled
        })
            .then(() => {
                this.showToast('Success', `Automation ${isEnabled ? 'enabled' : 'disabled'} successfully`, 'success');

                // Update the local automation data
                this.updateAutomationStatus(automationId, isEnabled);
                this.loading = false;
                // Immediately reload automations to refresh counts/timing
                this.loadAutomations();
            })
            .catch(error => {
                this.showToast('Error', error.body?.message || 'Error updating automation', 'error');
                // Revert the toggle on error
                event.target.checked = !isEnabled;
                this.loading = false;
            })
            .finally(() => {
                this.loading = false;
            });
    }

    // Show detailed onboarding toggle confirmation
    showOnboardingToggleConfirmation(automation, isEnabled) {
        const action = isEnabled ? 'enable' : 'disable';
        
        // Build communication types text
        const communicationTypes = [];
        if (automation.emailTemplateId) communicationTypes.push('Email');
        if (automation.smsTemplate) communicationTypes.push('SMS');
        if (automation.taskSubject) communicationTypes.push('Task');
        const communicationText = communicationTypes.length > 0 
            ? communicationTypes.join(', ') 
            : 'No communication types configured';
        
        // Build confirmation message
        let message = `Are you sure you want to ${action} the automation "${automation.name || automation.Name}"?\n\n`;
        message += `📅 Next Scheduled Execution: ${automation.formattedExecutionDateTime || 'Not scheduled'}\n`;
        message += `📧 Communication Types: ${communicationText}\n`;
        message += `🎯 Target Record: This specific record only\n`;
        
        if (automation.description) {
            message += `📝 Description: ${automation.description}\n`;
        }
        
        if (automation.lifecycleStage) {
            message += `🔄 Lifecycle Stage: ${automation.lifecycleStage}\n`;
        }
        
        
        return confirm(message);
    }

    updateAutomationStatus(automationId, isEnabled) {
        // Update in all arrays
        const updateArray = (array) => {
            const automation = array.find(a => a.id === automationId);
            if (automation) {
                automation.isOnboardingEnabled = isEnabled;
                automation.isEnabled = isEnabled;
            }
        };

        updateArray(this.allAutomations);
        updateArray(this.automations);
    }

    handlePreview(event) {
        const automationId = event.target.dataset.id;
        const automation = this.allAutomations.find(a => a.id === automationId);
        
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        this.selectedAutomation = automation;
        this.loading = true;

        // If automation has email, load email preview
        if (automation.hasEmail && automation.emailTemplateId) {
            getEmailTemplatePreview({ 
                templateId: automation.emailTemplateId, 
                recordId: this.recordId,
                recipientType: automation.recipientType || 'Primary Contact'
            })
                .then(result => {
                    this.previewEmailSubject = result.subject || '';
                    this.previewEmailContent = result.body || '';
                    this.showPreviewModal = true;
                    this.loading = false;
                    
                    // Add attribute to prevent body scroll and trigger animations
                    this.template.host.setAttribute('data-modal-open', 'true');
                    
                    // Force a reflow to ensure animations work
                    setTimeout(() => {
                        const modal = this.template.querySelector('.slds-modal');
                        if (modal) {
                        modal.classList.add('slds-fade-in-open');
                    }
                }, 10);
            })
            .catch(error => {
                this.showToast('Error', error.body?.message || 'Error loading email preview', 'error');
                this.loading = false;
            });
        } else {
            // For SMS or Task only automations, show preview modal without email content
            this.previewEmailSubject = '';
            this.previewEmailContent = '';
            this.showPreviewModal = true;
            this.loading = false;
            
            // Add attribute to prevent body scroll and trigger animations
            this.template.host.setAttribute('data-modal-open', 'true');
            
            // Force a reflow to ensure animations work
            setTimeout(() => {
                const modal = this.template.querySelector('.slds-modal');
                if (modal) {
                    modal.classList.add('slds-fade-in-open');
                }
            }, 10);
        }
    }

    handleClosePreview() {
        // Start closing animation
        const modal = this.template.querySelector('.slds-modal');
        if (modal) {
            modal.classList.remove('slds-fade-in-open');
        }
        
        // Wait for animation to complete before hiding
        setTimeout(() => {
            this.showPreviewModal = false;
            this.previewEmailContent = '';
            this.previewEmailSubject = '';
            this.selectedAutomation = null;
            
            // Remove attribute to restore body scroll
            this.template.host.removeAttribute('data-modal-open');
        }, 300); // Match the CSS transition duration
    }

    handleBackdropClick(event) {
        // Close modal when clicking on backdrop
        if (event.target.classList.contains('slds-backdrop')) {
            this.handleClosePreview();
        }
    }

    toggleAutomationDetails(event) {
        const automationId = event.target.dataset.id;
        
        // Close all other dropdowns first
        this.allAutomations.forEach(automation => {
            if (automation.id !== automationId) {
                automation.showDropdown = false;
            }
        });
        
        // Toggle the clicked automation's dropdown
        const automation = this.allAutomations.find(a => a.id === automationId);
        if (automation) {
            automation.showDropdown = !automation.showDropdown;
        }
        
        // Force re-render
        this.allAutomations = [...this.allAutomations];
    }

    handleRescheduleAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const automation = this.allAutomations.find(a => a.id === automationId);
        
        if (automation) {
            this.selectedAutomationForReschedule = automation;
            this.showRescheduleModal = true;
            
            // Close the dropdown
            automation.showDropdown = false;
            this.allAutomations = [...this.allAutomations];
        }
    }

    handleTriggerNow(event) {
        const automationId = event.currentTarget.dataset.id;
        const automation = this.allAutomations.find(a => a.id === automationId);
        
        if (automation) {
            this.selectedAutomationForTrigger = automation;
            this.showTriggerModal = true;
            
            // Close the dropdown
            automation.showDropdown = false;
            this.allAutomations = [...this.allAutomations];
        }
    }

    handleExecutionDateTimeChange(event) {
        this.newExecutionDateTime = event.detail.value;
        this.clearFieldError('executionDateTime');
        
        // Real-time validation for past dates
        if (this.newExecutionDateTime) {
            try {
                const selectedDateTime = new Date(this.newExecutionDateTime);
                const currentDateTime = new Date();
                
                // Check if the date is valid
                if (isNaN(selectedDateTime.getTime())) {
                    this.showFieldError('executionDateTime', 'Please enter a valid date and time');
                    return;
                }
                
                const minimumBuffer = 5 * 60 * 1000; // 5 minutes in milliseconds
                
                if (selectedDateTime <= currentDateTime) {
                    this.showFieldError('executionDateTime', 'Execution date and time must be in the future');
                } else if (selectedDateTime.getTime() - currentDateTime.getTime() < minimumBuffer) {
                    this.showFieldError('executionDateTime', 'Execution time must be at least 5 minutes in the future');
                }
            } catch (error) {
                console.error('Error validating execution date:', error);
                this.showFieldError('executionDateTime', 'Please enter a valid date and time');
            }
        }
    }

    handleRescheduleReasonChange(event) {
        this.rescheduleReason = event.detail.value;
        this.clearFieldError('rescheduleReason');
    }

    handleTriggerReasonChange(event) {
        this.triggerReason = event.detail.value;
        this.clearFieldError('triggerReason');
    }

    showFieldError(fieldId, message) {
        const errorElement = this.template.querySelector(`[data-id="${fieldId}-error"]`);
        const inputElement = this.template.querySelector(`[data-id="${fieldId}"]`);
        
        if (errorElement) {
            errorElement.textContent = message;
            errorElement.classList.add('slds-text-color_error');
        }
        
        if (inputElement) {
            inputElement.classList.add('slds-has-error');
        }
    }

    clearFieldError(fieldId) {
        const errorElement = this.template.querySelector(`[data-id="${fieldId}-error"]`);
        const inputElement = this.template.querySelector(`[data-id="${fieldId}"]`);
        
        if (errorElement) {
            errorElement.textContent = '';
            errorElement.classList.remove('slds-text-color_error');
        }
        
        if (inputElement) {
            inputElement.classList.remove('slds-has-error');
        }
    }

    handleCloseRescheduleModal() {
        this.showRescheduleModal = false;
        this.newExecutionDateTime = '';
        this.rescheduleReason = '';
        this.selectedAutomationForReschedule = null;
    }

    async handleConfirmReschedule() {
        if (!this.newExecutionDateTime) {
            this.showFieldError('executionDateTime', 'Please select a new execution date and time');
            return;
        }

        // Validate that the execution date is not in the past
        try {
            const selectedDateTime = new Date(this.newExecutionDateTime);
            const currentDateTime = new Date();
            
            // Check if the date is valid
            if (isNaN(selectedDateTime.getTime())) {
                this.showFieldError('executionDateTime', 'Please enter a valid date and time');
                return;
            }
            
            const minimumBuffer = 5 * 60 * 1000; // 5 minutes in milliseconds
            
            if (selectedDateTime <= currentDateTime) {
                this.showFieldError('executionDateTime', 'Execution date and time must be in the future');
                return;
            }
            
            // Check if the time is at least 5 minutes in the future
            if (selectedDateTime.getTime() - currentDateTime.getTime() < minimumBuffer) {
                this.showFieldError('executionDateTime', 'Execution time must be at least 5 minutes in the future');
                return;
            }
        } catch (error) {
            console.error('Error validating execution date:', error);
            this.showFieldError('executionDateTime', 'Please enter a valid date and time');
            return;
        }

        if (!this.rescheduleReason || this.rescheduleReason.trim() === '') {
            this.showFieldError('rescheduleReason', 'Please provide a reason for rescheduling the automation');
            return;
        }

        this.isRescheduling = true;
        this.clearFieldError('executionDateTime');
        this.clearFieldError('rescheduleReason');

        try {
            // Validate that we have the required data
            if (!this.selectedAutomationForReschedule || !this.selectedAutomationForReschedule.id) {
                throw new Error('No automation selected for rescheduling');
            }

            if (!this.recordId) {
                throw new Error('No record ID available');
            }

            console.log('Rescheduling automation with data:', {
                automationId: this.selectedAutomationForReschedule.id,
                recordId: this.recordId,
                newExecutionDateTime: this.newExecutionDateTime,
                rescheduleReason: this.rescheduleReason
            });

            // Call Apex method to reschedule automation
            if (typeof rescheduleAutomation !== 'function') {
                throw new Error('rescheduleAutomation method is not available');
            }

            const result = await rescheduleAutomation({
                automationId: this.selectedAutomationForReschedule.id,
                recordId: this.recordId,
                newExecutionDateTime: this.newExecutionDateTime,
                rescheduleReason: this.rescheduleReason
            });

            console.log('Reschedule result:', result);
            this.showToast('Success', 'Automation rescheduled successfully', 'success');
            this.handleCloseRescheduleModal();
            this.loadAutomations(); // Reload to show updated data
        } catch (error) {
            console.error('Error rescheduling automation:', error);
            console.error('Error details:', {
                message: error.message,
                body: error.body,
                stack: error.stack
            });
            this.showToast('Error', error.body?.message || error.message || 'Failed to reschedule automation', 'error');
        } finally {
            this.isRescheduling = false;
        }
    }

    handleCloseTriggerModal() {
        this.showTriggerModal = false;
        this.selectedAutomationForTrigger = null;
        this.triggerReason = '';
    }

    handleConfirmTrigger() {
        if (!this.triggerReason || this.triggerReason.trim() === '') {
            this.showFieldError('triggerReason', 'Please provide a reason for triggering the automation');
            return;
        }

        this.isTriggering = true;
        this.clearFieldError('triggerReason');

        triggerAutomationImmediately({
            automationId: this.selectedAutomationForTrigger.id,
            recordId: this.recordId,
            triggerReason: this.triggerReason
        })
            .then(() => {
                this.showToast('Success', 'Automation triggered successfully', 'success');
                this.handleCloseTriggerModal();
                this.loadAutomations();
            })
            .catch(error => {
                console.error('Error triggering automation:', error);
                this.showToast('Error', error.body?.message || error.message || 'Error triggering automation', 'error');
            })
            .finally(() => {
                this.isTriggering = false;
            });
    }

    async triggerAutomationNow(automation) {
        try {
            // Call Apex method to trigger automation immediately
            await triggerAutomationImmediately({
                automationId: automation.id,
                recordId: this.recordId
            });
            this.showToast('Success', 'Automation triggered successfully!', 'success');
            this.loadAutomations(); // Reload to show updated data
        } catch (error) {
            console.error('Error triggering automation:', error);
            this.showToast('Error', error.body?.message || 'Failed to trigger automation', 'error');
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

    get hasAutomations() {
        return this.allAutomations.length > 0;
    }

    get sortedAutomations() {
        // Sort automations by execution date (triggering soon first)
        return [...this.allAutomations].sort((a, b) => {
            // If both have execution dates, sort by date
            if (a.executionDate && b.executionDate) {
                return a.executionDate.getTime() - b.executionDate.getTime();
            }
            // If only one has execution date, prioritize the one with date
            if (a.executionDate && !b.executionDate) {
                return -1;
            }
            if (!a.executionDate && b.executionDate) {
                return 1;
            }
            // If neither has execution date, sort by name
            return (a.name || '').localeCompare(b.name || '');
        });
    }

    get isLoading() {
        return this.loading;
    }

    get hasError() {
        return this.error;
    }

    get rescheduleButtonLabel() {
        return this.isRescheduling ? 'Rescheduling...' : 'Reschedule';
    }

    get triggerButtonLabel() {
        return this.isTriggering ? 'Triggering...' : 'Trigger';
    }

    // Icon name getters for dynamic icons


    // Add Automation Modal handlers
    handleAddAutomation() {
        this.showAddAutomationModal = true;
    }

    handleCloseAddAutomationModal() {
        this.showAddAutomationModal = false;
    }

    handleAutomationCreated() {
        this.showAddAutomationModal = false;
        this.showToast('Success', 'Automation created successfully!', 'success');
        
        // Set loading state and reload automations
        this.loading = true;
        this.error = null;
        
        // Reload the automations list
        this.loadAutomations();
    }
}