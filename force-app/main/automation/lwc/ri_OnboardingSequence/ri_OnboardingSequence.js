import { LightningElement, api, wire, track } from 'lwc';
import getRecordAutomations from '@salesforce/apex/RI_OnboardingSequenceController.getRecordAutomations';
import toggleAutomationForRecord from '@salesforce/apex/RI_OnboardingSequenceController.toggleAutomationForRecord';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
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

    // Section expansion states
    @track recentSectionExpanded = true;
    @track upcomingSectionExpanded = false;

    // Group automations by status
    @track recentAutomations = [];
    @track upcomingAutomations = [];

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
                this.groupAutomations();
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

    groupAutomations() {
        const now = new Date();
        const threeDaysFromNow = new Date(now.getTime() + (3 * 24 * 60 * 60 * 1000));

        this.recentAutomations = [];
        this.upcomingAutomations = [];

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
                    isEnabled: automation.isActive, // For backward compatibility
                    formattedExecutionDateTime: formattedExecutionDateTime
                };
                
                console.log('Enhanced automation:', enhancedAutomation);
                
                if (executionDate && executionDate <= threeDaysFromNow) {
                    console.log('Adding to recent automations');
                    this.recentAutomations.push(enhancedAutomation);
                } else {
                    console.log('Adding to upcoming automations');
                    this.upcomingAutomations.push(enhancedAutomation);
                }
            } catch (error) {
                console.error('Error processing automation:', automation, error);
                // Add to upcoming as fallback
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isActive,
                    formattedExecutionDateTime: automation.formattedExecutionDate || ''
                };
                this.upcomingAutomations.push(enhancedAutomation);
            }
        });
        
        console.log('Recent automations:', this.recentAutomations);
        console.log('Upcoming automations:', this.upcomingAutomations);
    }

    // Section toggle methods
    toggleRecentSection() {
        this.recentSectionExpanded = !this.recentSectionExpanded;
    }

    toggleUpcomingSection() {
        this.upcomingSectionExpanded = !this.upcomingSectionExpanded;
    }

    handleToggleAutomation(event) {
        const automationId = event.target.dataset.id;
        const isEnabled = event.target.checked;

        // Find automation name for friendlier confirmation
        const automation =
            (this.recentAutomations && this.recentAutomations.find(a => a.id === automationId)) ||
            (this.upcomingAutomations && this.upcomingAutomations.find(a => a.id === automationId)) ||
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

    updateAutomationStatus(automationId, isActive) {
        // Update in all arrays
        const updateArray = (array) => {
            const automation = array.find(a => a.id === automationId);
            if (automation) {
                automation.isActive = isActive;
                automation.isEnabled = isActive;
            }
        };

        updateArray(this.recentAutomations);
        updateArray(this.upcomingAutomations);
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
        // Toggle details for specific automation
        console.log('Toggle details for automation:', automationId);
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

    get hasRecentAutomations() {
        return this.recentAutomations.length > 0;
    }

    get hasUpcomingAutomations() {
        return this.upcomingAutomations.length > 0;
    }

    get isLoading() {
        return this.loading;
    }

    get hasError() {
        return this.error;
    }

    // Icon name getters for dynamic icons
    get recentSectionIconName() {
        return this.recentSectionExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get upcomingSectionIconName() {
        return this.upcomingSectionExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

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