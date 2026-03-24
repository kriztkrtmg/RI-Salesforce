import { LightningElement, api, track } from 'lwc';
import getRecordAutomations from '@salesforce/apex/RI_OnboardingSequenceController.getRecordAutomations';

import toggleAutomationForRecord from '@salesforce/apex/RI_OnboardingSequenceController.toggleAutomationForRecord';
import rescheduleAutomation from '@salesforce/apex/RI_OnboardingSequenceController.rescheduleAutomation';
import triggerAutomationImmediately from '@salesforce/apex/RI_OnboardingSequenceController.triggerAutomationImmediately';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiOnboardingSequence extends LightningElement {
    @api recordId;
    @track automations = [];
    @track loading = true;
    @track error;
    @track showPreviewModal = false;
    @track selectedAutomation = null;
    @track selectedChannel = null; // 'email', 'sms', 'task'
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
    @track currentEstTime = '';
    estTimeInterval;

    // All automations in a single list
    @track allAutomations = [];
    connectedCallback() {
        this.updateCurrentEstTime();
        // Update EST time every second
        this.estTimeInterval = setInterval(() => {
            this.updateCurrentEstTime();
        }, 1000);
        this.loadAutomations();
    }

    disconnectedCallback() {
        // Clear interval when component is destroyed
        if (this.estTimeInterval) {
            clearInterval(this.estTimeInterval);
        }
    }

    updateCurrentEstTime() {
        const now = new Date();
        const formatter = new Intl.DateTimeFormat('en-US', {
            timeZone: 'America/New_York',
            year: 'numeric',
            month: '2-digit',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit',
            second: '2-digit',
            hour12: true
        });

        const parts = formatter.formatToParts(now);
        const month = parts.find(p => p.type === 'month').value;
        const day = parts.find(p => p.type === 'day').value;
        const year = parts.find(p => p.type === 'year').value;
        const hour = parts.find(p => p.type === 'hour').value;
        const minute = parts.find(p => p.type === 'minute').value;
        const second = parts.find(p => p.type === 'second').value;
        const dayPeriod = parts.find(p => p.type === 'dayPeriod').value;

        this.currentEstTime = `${month}/${day}/${year} ${hour}:${minute}:${second} ${dayPeriod} EST`;
    }

    renderedCallback() {
        this.removeToggleLabels();
    }

    removeToggleLabels() {
        // Remove any labels that appear with toggle switches
        const toggleLabels = this.template.querySelectorAll(
            '.toggle-section .slds-form-element__label, .toggle-section label'
        );
        toggleLabels.forEach((label) => {
            if (
                label &&
                label.textContent &&
                (label.textContent.includes('Active') || label.textContent.includes('Inactive'))
            ) {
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

        return getRecordAutomations({ recordId: this.recordId })
            .then((result) => {
                if (result && result.length > 0) {
                    this.automations = result || [];
                    this.processAutomations();
                }
                this.loading = false;
            })
            .catch((error) => {
                console.error('Error loading automations:', error);
                this.error = error.body?.message || error.message || 'Error loading automations';
                this.loading = false;
                this.automations = [];
                this.recentAutomations = [];
                this.upcomingAutomations = [];
            });
    }

    computeNextExecution(executionTime, scheduleFrequency) {
        if (!executionTime) return null;

        const execDate = new Date(executionTime);
        if (isNaN(execDate.getTime())) return null;

        const now = new Date();

        // If execution time is in the future, use it as-is
        if (execDate > now) return execDate;

        // If in the past, calculate next occurrence based on frequency
        const msPerDay = 24 * 60 * 60 * 1000;

        switch (scheduleFrequency) {
            case 'Daily': {
                const daysPassed = Math.ceil((now - execDate) / msPerDay);
                return new Date(execDate.getTime() + daysPassed * msPerDay);
            }
            case 'Weekly': {
                const msPerWeek = 7 * msPerDay;
                const weeksPassed = Math.ceil((now - execDate) / msPerWeek);
                return new Date(execDate.getTime() + weeksPassed * msPerWeek);
            }
            case 'Monthly': {
                const result = new Date(execDate);
                while (result <= now) {
                    result.setMonth(result.getMonth() + 1);
                }
                return result;
            }
            case 'Once':
            default:
                // Already passed for one-time automations, return original date
                return execDate;
        }
    }

    processAutomations() {
        this.allAutomations = [];

        if (!this.automations || !Array.isArray(this.automations)) {
            console.warn('No automations data available');
            return;
        }

        this.automations.forEach((automation) => {
            try {
                // Handle null or invalid execution time
                let executionDate = null;
                let formattedExecutionDateTime = '';
                let displayExecutionTime = '';
                let timelineDate = null;

                // Use server-calculated execution date if available (based on record's date field),
                // otherwise compute from Execution_Time__c and scheduleFrequency
                if (automation.calculatedExecutionDate) {
                    // Use noon to avoid timezone edge cases shifting the date by a day
                    executionDate = new Date(automation.calculatedExecutionDate + 'T12:00:00');
                } else {
                    executionDate = this.computeNextExecution(
                        automation.executionTime,
                        automation.scheduleFrequency
                    );
                }

                if (executionDate) {
                    // Format to show both date and time in EST for internal use
                    const dateStr = executionDate.toLocaleDateString('en-US', {
                        timeZone: 'America/New_York',
                        month: 'short',
                        day: 'numeric',
                        year: 'numeric'
                    });
                    const timeStr = executionDate.toLocaleTimeString('en-US', {
                        timeZone: 'America/New_York',
                        hour: 'numeric',
                        minute: '2-digit',
                        hour12: true
                    });
                    formattedExecutionDateTime = `${dateStr}, ${timeStr} EST`;
                    displayExecutionTime = `${timeStr} EST`;
                    const monthNames = [
                        'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
                        'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
                    ];
                    const month = monthNames[executionDate.getMonth()];
                    const day = executionDate.getDate().toString().padStart(2, '0');
                    timelineDate = { month, day };
                } else if (automation.formattedExecutionDate) {
                    formattedExecutionDateTime = automation.formattedExecutionDate;
                    const parts = automation.formattedExecutionDate.split(',');
                    if (parts.length >= 2) {
                        displayExecutionTime = parts[parts.length - 1].trim();
                    } else {
                        displayExecutionTime = automation.formattedExecutionDate;
                    }
                }

                // Primary channel for card icon/border: sms > email > task (call)
                const hasSms = !!automation.smsTemplate || automation.hasSMS;
                const hasEmail = !!automation.emailTemplateId || automation.hasEmail;
                const hasTask = !!automation.taskSubject || automation.hasTask;
                let primaryChannel = 'email';
                if (hasSms) primaryChannel = 'sms';
                else if (hasEmail) primaryChannel = 'email';
                else if (hasTask) primaryChannel = 'task';

                const isStandard = automation.automationType === 'System Automation';
                const baseCanManage = automation.isAdmin === true || automation.isOwner === true;
                const canManageOnboarding = baseCanManage && !isStandard;

                // Create a new object with computed properties
                const fullDescription = automation.isReschedule
                    ? automation.rescheduleReason
                    : (automation.description || automation.appliesTo || 'No description');
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isOnboardingEnabled,
                    formattedExecutionDateTime: formattedExecutionDateTime,
                    displayExecutionTime: displayExecutionTime,
                    executionDate: executionDate,
                    displayDescription: this.truncateDescription(fullDescription),
                    fullDescription: fullDescription,
                    canManageOnboarding,
                    manageDisabled: !canManageOnboarding,
                    isStandard: isStandard,
                    toggleDisabled: !canManageOnboarding,
                    timelineDate,
                    primaryChannel,
                    hasEmail,
                    hasSMS: hasSms,
                    hasTask,
                    isSmsPrimary: primaryChannel === 'sms',
                    isEmailPrimary: primaryChannel === 'email',
                    isCallPrimary: primaryChannel === 'task'
                };

                this.allAutomations.push(enhancedAutomation);
            } catch (error) {
                console.error('Error processing automation:', automation, error);
                const primaryChannel = automation.hasSMS ? 'sms' : automation.hasEmail ? 'email' : 'task';
                const fallbackCanManage =
                    (automation.isAdmin === true || automation.isOwner === true) &&
                    automation.automationType !== 'System Automation';
                const enhancedAutomation = {
                    ...automation,
                    isEnabled: automation.isOnboardingEnabled != null ? automation.isOnboardingEnabled : true,
                    formattedExecutionDateTime: automation.formattedExecutionDate || '',
                    displayExecutionTime: automation.formattedExecutionDate || '',
                    executionDate: null,
                    displayDescription: automation.isReschedule
                        ? automation.rescheduleReason
                        : (automation.description || automation.appliesTo || 'No description'),
                    fullDescription: automation.description || automation.appliesTo || 'No description',
                    canManageOnboarding: fallbackCanManage,
                    manageDisabled: !fallbackCanManage,
                    primaryChannel,
                    hasEmail: !!automation.emailTemplateId || automation.hasEmail,
                    hasSMS: !!automation.smsTemplate || automation.hasSMS,
                    hasTask: !!automation.taskSubject || automation.hasTask,
                    isSmsPrimary: primaryChannel === 'sms',
                    isEmailPrimary: primaryChannel === 'email',
                    isCallPrimary: primaryChannel === 'task'
                };
                this.allAutomations.push(enhancedAutomation);
            }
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
        // Create new arrays to trigger LWC reactivity
        this.allAutomations = this.allAutomations.map((a) => {
            if (a.id === automationId) {
                return { ...a, isOnboardingEnabled: isEnabled, isEnabled: isEnabled };
            }
            return a;
        });
        this.automations = this.automations.map((a) => {
            if (a.id === automationId) {
                return { ...a, isOnboardingEnabled: isEnabled, isEnabled: isEnabled };
            }
            return a;
        });
    }

    // Simply turn off the toggle UI without changing data
    turnOffToggle(automationId) {
        setTimeout(() => {
            const toggleElement = this.template.querySelector(`[data-id="${automationId}"]`);
            if (toggleElement) {
                toggleElement.checked = false;
            }
        }, 0);
    }

    handleClosePreview() {
        this.showPreviewModal = false;
        this.selectedAutomation = null;
        this.selectedChannel = null;
    }

    handleChannelKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.handleChannelClick(event);
        }
    }

    handleChannelClick(event) {
        const automationId = event.currentTarget.dataset.id;
        const channelType = event.currentTarget.dataset.channel; // 'email' | 'sms' | 'task'

        const automation = this.allAutomations.find((a) => a.id === automationId);

        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        this.selectedAutomation = automation;
        this.selectedChannel = channelType;
        this.showPreviewModal = true;
    }

    toggleAutomationDetails(event) {
        const automationId = event.target.dataset.id;

        // Close all other dropdowns first
        this.allAutomations.forEach((automation) => {
            if (automation.id !== automationId) {
                automation.showDropdown = false;
            }
        });

        // Toggle the clicked automation's dropdown
        const automation = this.allAutomations.find((a) => a.id === automationId);
        if (automation) {
            automation.showDropdown = !automation.showDropdown;
        }

        // Force re-render
        this.allAutomations = [...this.allAutomations];
    }

    handleRescheduleAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const automation = this.allAutomations.find((a) => a.id === automationId);

        if (!automation) {
            return;
        }

        if (!automation.canManageOnboarding) {
            this.showToast(
                'Permission Denied',
                'Only admins or the automation owner can reschedule this automation.',
                'warning'
            );
            return;
        }

        this.selectedAutomationForReschedule = automation;
        this.showRescheduleModal = true;

        // Close the dropdown
        automation.showDropdown = false;
        this.allAutomations = [...this.allAutomations];
    }

    handleTriggerNow(event) {
        const automationId = event.currentTarget.dataset.id;
        const automation = this.allAutomations.find((a) => a.id === automationId);

        if (!automation) {
            return;
        }

        if (!automation.canManageOnboarding) {
            this.showToast(
                'Permission Denied',
                'Only admins or the automation owner can run this automation now.',
                'warning'
            );
            return;
        }

        this.selectedAutomationForTrigger = automation;
        this.showTriggerModal = true;

        // Close the dropdown
        automation.showDropdown = false;
        this.allAutomations = [...this.allAutomations];
    }

    handleOnboardingMenuSelect(event) {
        const automationId = event.currentTarget.dataset.id;
        const action = event.detail.value;
        const automation = this.allAutomations.find((a) => a.id === automationId);

        if (!automation) {
            return;
        }

        if (!automation.canManageOnboarding) {
            this.showToast(
                'Permission Denied',
                'Only admins or the automation owner can manage this automation.',
                'warning'
            );
            return;
        }

        if (action === 'reschedule') {
            this.selectedAutomationForReschedule = automation;
            this.showRescheduleModal = true;
        } else if (action === 'run-now') {
            this.selectedAutomationForTrigger = automation;
            this.showTriggerModal = true;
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

    async handleToggleAutomation(event) {
        console.log('[Toggle] Event fired', event);
        console.log('[Toggle] event.currentTarget:', event.currentTarget);
        console.log('[Toggle] event.currentTarget.dataset:', event.currentTarget?.dataset);
        console.log('[Toggle] event.detail:', event.detail);
        console.log('[Toggle] event.target:', event.target);

        const automationId = event.currentTarget.dataset.id;
        const newState = event.detail.checked;
        const toggleElement = event.target;

        console.log('[Toggle] automationId:', automationId);
        console.log('[Toggle] newState:', newState);
        console.log('[Toggle] allAutomations count:', this.allAutomations.length);
        console.log('[Toggle] allAutomations ids:', this.allAutomations.map(a => a.id));

        const automation = this.allAutomations.find((a) => a.id === automationId);

        if (!automation) {
            console.error('[Toggle] Automation not found for id:', automationId);
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        console.log('[Toggle] Found automation:', automation.name, 'type:', automation.automationType);

        // Prevent toggling System Automations
        if (automation.automationType === 'System Automation') {
            console.log('[Toggle] System Automation - reverting toggle');
            event.target.checked = !newState;
            return;
        }

        // Show confirmation
        const confirmed = this.showOnboardingToggleConfirmation(automation, newState);
        console.log('[Toggle] User confirmed:', confirmed);
        if (!confirmed) {
            console.log('[Toggle] User cancelled - reverting toggle');
            event.target.checked = !newState;
            return;
        }

        this.loading = true;
        if (toggleElement) {
            toggleElement.disabled = true;
        }

        try {
            console.log('[Toggle] Calling toggleAutomationForRecord with:', {
                automationId,
                recordId: this.recordId,
                isEnabled: newState
            });

            await toggleAutomationForRecord({
                automationId: automationId,
                recordId: this.recordId,
                isEnabled: newState
            });

            console.log('[Toggle] Apex call succeeded');
            this.showToast(
                'Success',
                `Automation ${newState ? 'enabled' : 'disabled'} successfully`,
                'success'
            );

            console.log('[Toggle] Reloading automations...');
            await this.loadAutomations();
            console.log('[Toggle] Automations reloaded');
        } catch (error) {
            console.error('[Toggle] Error:', error);
            console.error('[Toggle] Error body:', error?.body);
            event.target.checked = !newState;
            this.showToast('Error', error.body?.message || 'Error updating automation', 'error');
        } finally {
            this.loading = false;
            if (toggleElement) {
                toggleElement.disabled = false;
            }
            console.log('[Toggle] Done');
        }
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

            this.showToast('Success', 'Automation rescheduled successfully', 'success');

            // Store automation ID before closing modal
            const automationId = this.selectedAutomationForReschedule.id;
            this.handleCloseRescheduleModal();

            // Turn OFF the toggle after rescheduling
            this.turnOffToggle(automationId);
        } catch (error) {
            console.error('Error rescheduling automation:', error);
            console.error('Error details:', {
                message: error.message,
                body: error.body,
                stack: error.stack
            });
            this.showToast(
                'Error',
                error.body?.message || error.message || 'Failed to reschedule automation',
                'error'
            );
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

                // Store automation ID before closing modal
                const automationId = this.selectedAutomationForTrigger.id;
                this.handleCloseTriggerModal();

                // Turn OFF the toggle in the data model so UI updates without full refresh
                this.updateAutomationStatus(automationId, false);
            })
            .catch((error) => {
                console.error('Error triggering automation:', error);
                this.showToast(
                    'Error',
                    error.body?.message || error.message || 'Error triggering automation',
                    'error'
                );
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

            // Turn OFF the toggle in the data model so UI updates without full refresh
            this.updateAutomationStatus(automation.id, false);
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
        const sorted = [...this.allAutomations].sort((a, b) => {
            if (a.executionDate && b.executionDate) {
                return a.executionDate.getTime() - b.executionDate.getTime();
            }
            if (a.executionDate && !b.executionDate) return -1;
            if (!a.executionDate && b.executionDate) return 1;
            return (a.name || '').localeCompare(b.name || '');
        });
        return sorted.map((item, index) => ({
            ...item,
            dayLabel: item.executionDate
                ? item.executionDate.toLocaleDateString('en-US', {
                      timeZone: 'America/New_York',
                      month: 'short',
                      day: 'numeric'
                  })
                : 'D' + (index + 1)
        }));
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

    // Truncate description to 50 characters
    truncateDescription(description) {
        if (!description) {
            return '';
        }
        if (description.length > 50) {
            return description.substring(0, 50) + '...';
        }
        return description;
    }
}
