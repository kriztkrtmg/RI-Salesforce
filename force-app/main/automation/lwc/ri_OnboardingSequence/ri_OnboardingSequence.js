import { LightningElement, api, wire, track } from 'lwc';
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
    @track isRescheduling = false;
    @track selectedAutomationForReschedule = null;
    @track showTriggerModal = false;
    @track isTriggering = false;
    @track selectedAutomationForTrigger = null;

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

        console.log('Loading automations for recordId:', this.recordId);

        getRecordAutomations({ recordId: this.recordId })
            .then(result => {
                console.log('Automations result:', result);
                console.log('Result type:', typeof result);
                console.log('Result length:', result ? result.length : 'null');
                if (result && result.length > 0) {
                    console.log('First automation:', result[0]);
                    console.log('First automation keys:', Object.keys(result[0]));
                } else {
                    console.log('No automations found for this record');
                }
                this.automations = result || [];
                console.log('Set automations to:', this.automations);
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

        console.log('Processing automations:', this.automations);

        this.automations.forEach(automation => {
            try {
                console.log('Processing automation:', automation);
                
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
                
                console.log('Formatted execution date/time:', formattedExecutionDateTime);
                console.log('Execution date object:', executionDate);
                
                // Create a new object with computed properties
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isOnboardingEnabled, // Use the onboarding status
                    formattedExecutionDateTime: formattedExecutionDateTime,
                    executionDate: executionDate, // Store for sorting
                    displayDescription: automation.description || automation.appliesTo || 'No description'
                };
                
                console.log('Enhanced automation:', enhancedAutomation);
                this.allAutomations.push(enhancedAutomation);
            } catch (error) {
                console.error('Error processing automation:', automation, error);
                // Add as fallback
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isOnboardingEnabled || true, // Default to true if not set
                    formattedExecutionDateTime: automation.formattedExecutionDate || '',
                    executionDate: null,
                    displayDescription: automation.description || automation.appliesTo || 'No description'
                };
                this.allAutomations.push(enhancedAutomation);
            }
        });
        
        console.log('All automations:', this.allAutomations);
    }



    handleToggleAutomation(event) {
        const automationId = event.target.dataset.id;
        const isEnabled = event.target.checked;

        // Find automation name for friendlier confirmation
        const automation =
            (this.allAutomations && this.allAutomations.find(a => a.id === automationId)) ||
            (this.automations && this.automations.find(a => a.id === automationId));
        const automationName = automation ? (automation.name || automation.Name || 'this automation') : 'this automation';

        // Ask for confirmation before enabling/disabling
        const actionLabel = isEnabled ? 'enable' : 'disable';
        const confirmed = confirm(`Are you sure you want to ${actionLabel} "${automationName}"?`);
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

    handlePreviewEmail(event) {
        const automationId = event.target.dataset.id;
        const automation = this.automations.find(a => a.id === automationId);
        
        if (!automation || !automation.emailTemplateId) {
            this.showToast('Error', 'No email template found for this automation', 'error');
            return;
        }

        this.selectedAutomation = automation;
        this.loading = true;

        getEmailTemplatePreview({ 
            templateId: automation.emailTemplateId, 
            recordId: this.recordId,
            recipientType: automation.emailRecipientType || 'Primary Contact'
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
        this.newExecutionDateTime = event.target.value;
    }

    handleCloseRescheduleModal() {
        this.showRescheduleModal = false;
        this.newExecutionDateTime = '';
        this.selectedAutomationForReschedule = null;
    }

    async handleConfirmReschedule() {
        if (!this.newExecutionDateTime) {
            this.showToast('Error', 'Please select a new execution date and time', 'error');
            return;
        }

        this.isRescheduling = true;
        
        try {
            // Call Apex method to reschedule automation
            await rescheduleAutomation({
                automationId: this.selectedAutomationForReschedule.id,
                recordId: this.recordId,
                newExecutionDateTime: this.newExecutionDateTime
            });
            this.showToast('Success', 'Automation rescheduled successfully!', 'success');
            this.handleCloseRescheduleModal();
            this.loadAutomations(); // Reload to show updated data
        } catch (error) {
            console.error('Error rescheduling automation:', error);
            this.showToast('Error', error.body?.message || 'Failed to reschedule automation', 'error');
        } finally {
            this.isRescheduling = false;
        }
    }

    handleCloseTriggerModal() {
        this.showTriggerModal = false;
        this.selectedAutomationForTrigger = null;
    }

    async handleConfirmTrigger() {
        this.isTriggering = true;
        
        try {
            // Call Apex method to trigger automation immediately
            await triggerAutomationImmediately({
                automationId: this.selectedAutomationForTrigger.id,
                recordId: this.recordId
            });
            this.showToast('Success', 'Automation triggered successfully!', 'success');
            this.handleCloseTriggerModal();
            this.loadAutomations(); // Reload to show updated data
        } catch (error) {
            console.error('Error triggering automation:', error);
            this.showToast('Error', error.body?.message || 'Failed to trigger automation', 'error');
        } finally {
            this.isTriggering = false;
        }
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

    handleAutomationCreated(event) {
        this.showAddAutomationModal = false;
        this.showToast('Success', 'Automation created successfully!', 'success');
        
        // Set loading state and reload automations
        this.loading = true;
        this.error = null;
        
        // Reload the automations list
        this.loadAutomations();
    }
}