import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';

// Core operations
import getAllAutomations from '@salesforce/apex/RI_CommAutomationCoreController.getAllAutomations';

// Lifecycle operations
import startAutomation from '@salesforce/apex/RI_CommAutomationLifecycleController.startAutomation';
import stopAutomation from '@salesforce/apex/RI_CommAutomationLifecycleController.stopAutomation';
import deleteAutomation from '@salesforce/apex/RI_CommAutomationLifecycleController.deleteAutomation';

// Dashboard operations
import getAutomationRecordCountsForSection from '@salesforce/apex/RI_CommAutomationDashboardController.getAutomationRecordCountsForSection';

// SMS template operations
import getSMSTemplatePreview from '@salesforce/apex/RI_CommAutomationSMSTemplateHelper.getSMSTemplatePreview';
import getSMSTemplateById from '@salesforce/apex/RI_CommAutomationSMSTemplateHelper.getSMSTemplateById';
import getAutomationSummaryCounts from '@salesforce/apex/RI_CommAutomationDashboardController.getAutomationSummaryCounts';
import getAutomationTargetDates from '@salesforce/apex/RI_CommAutomationDashboardController.getAutomationTargetDates';

// Import field reference
import LIFECYCLE_STAGE_FIELD from '@salesforce/schema/Communication_Automation__c.Lifecycle_Stage__c';

export default class RI_CommunicationAutomationLayout extends LightningElement {
    @api recordId;
    
    // UI state
    @track showSuccess = false;
    @track showError = false;
    @track errorMessage = '';
    
    // New properties for single-column layout
    @track allAutomations = [];
    @track filteredAutomations = [];
    @track selectedAutomation = null;
    @track showAddAutomationModal = false;
    @track isEditing = false;
    @track isViewMode = false;
    @track editingAutomationId = null;
    @track searchTerm = '';
    @track selectedFilters = [];
    @track automationRecordCounts = new Map();
    @track loadedSections = new Set(); // Track which lifecycle sections have been loaded
    @track loadingSections = new Set(); // Track which sections are currently loading
    @track activeSectionNames = []; // Track which accordion sections are currently open
    
    // Records modal state
    @track showRecordsModal = false;
    @track recordsModalAutomationId = null;
    @track recordsModalAutomationName = '';
    @track targetObject = '';
    
    // Loading states
    @track isLoadingAutomations = false;
    @track loadingAutomationId = null; // Track which automation is being started/stopped

    // Wire service for lifecycle stage picklist values
    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: LIFECYCLE_STAGE_FIELD })
    lifecycleStagePicklistValues;

    // User timezone
    @track userTimezone = '';
    @track currentEstTime = '';
    estTimeInterval;

    // Preview modal state
    @track showPreviewModal = false;

    // Open modal with records for an automation
    handleOpenRecordsModal(event) {
        this.recordsModalAutomationId = event.currentTarget.dataset.id;
        this.recordsModalAutomationName = event.currentTarget.dataset.name || '';
        this.targetObject = event.currentTarget.dataset.targetObject || '';
        this.showRecordsModal = true;
    }

    handleCloseRecordsModal(event) {
        this.showRecordsModal = false;
        this.recordsModalAutomationId = null;
        this.recordsModalAutomationName = '';
        this.targetObject = '';
    }

    // Handle lifecycle section expansion to load record counts
    handleSectionToggle(event) {
        // The event.detail contains openSections array
        if (event.detail && event.detail.openSections) {
            const openSections = event.detail.openSections;
            
            // Update the tracked active sections
            this.activeSectionNames = openSections;
            
            // Check each open section
            openSections.forEach(sectionName => {
                if (sectionName && !this.loadedSections.has(sectionName)) {
                    this.loadRecordCountsForSection(sectionName);
                }
            });
        }
    }


    get automationStatusClass() {
        return this.selectedAutomation?.Is_Active__c ? 'status-active' : 'status-inactive';
    }

    get successMessage() {
        return this.isEditing ? 'updated' : 'created';
    }

    get activeCount() {
        return this.automationRecordCounts.get('active') || 0;
    }

    get inactiveCount() {
        return this.automationRecordCounts.get('inactive') || 0;
    }

    get dailyCount() {
        return this.automationRecordCounts.get('daily') || 0;
    }

    get todayCount() {
        return this.automationRecordCounts.get('today') || 0;
    }

    // Check if a specific automation is currently loading
    get isAutomationLoading() {
        return this.loadingAutomationId !== null;
    }

    isAutomationLoadingById(automationId) {
        return this.loadingAutomationId === automationId;
    }

    get currentLoadingAutomationId() {
        return this.loadingAutomationId;
    }

    // Search and filter functionality
    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        this.filterAutomations();
    }

    handleFilterChange(event) {
        const filter = event.currentTarget.dataset.filter;
        const copy = [...this.selectedFilters];
        
        if (filter === 'all') {
            this.selectedFilters = [];
        } else {
            const index = copy.indexOf(filter);
            if (index > -1) {
                copy.splice(index, 1);
            } else {
                copy.push(filter);
            }
            this.selectedFilters = copy;
        }
        
        this.filterAutomations();
    }

    filterAutomations() {
        let filtered = [...this.allAutomations];

        // Apply search filter
        if (this.searchTerm) {
            const searchLower = this.searchTerm.toLowerCase();
            filtered = filtered.filter(automation => 
                automation.Name?.toLowerCase().includes(searchLower) ||
                automation.Description__c?.toLowerCase().includes(searchLower) ||
                automation.Lifecycle_Stage__c?.toLowerCase().includes(searchLower)
            );
        }

        // Apply status filters (OR logic)
        if (this.selectedFilters.length > 0) {
            filtered = filtered.filter(automation => {
                return this.selectedFilters.some(filter => {
                    switch (filter) {
                        case 'active':
                            return automation.Is_Active__c === true;
                        case 'inactive':
                            return automation.Is_Active__c === false;
                        case 'triggering-today':
                            // Check if automation is triggering today based on Next_Execution_Time__c
                            if (automation.Is_Active__c === true && automation.Next_Execution_Time__c) {
                                const today = new Date().toISOString().split('T')[0]; // YYYY-MM-DD format
                                const nextExecutionDate = automation.Next_Execution_Time__c.split('T')[0];
                                return nextExecutionDate === today;
                            }
                            return false;
                        default:
                            return true;
                    }
                });
            });
        }

        this.filteredAutomations = filtered;
    }

    get filterAllButtonClass() {
        return this.selectedFilters.length === 0 ? 'filter-tag tag-all active' : 'filter-tag tag-all';
    }

    get filterTodayButtonClass() {
        return this.selectedFilters.includes('triggering-today') ? 'filter-tag tag-today active' : 'filter-tag tag-today';
    }

    get filterActiveButtonClass() {
        return this.selectedFilters.includes('active') ? 'filter-tag tag-active active' : 'filter-tag tag-active';
    }

    get filterInactiveButtonClass() {
        return this.selectedFilters.includes('inactive') ? 'filter-tag tag-inactive active' : 'filter-tag tag-inactive';
    }

    // Group automations by lifecycle stage
    get groupedAutomations() {
        const groups = {};
        
        // Get lifecycle stages from picklist values
        const lifecycleOrder = this.getLifecycleStagesFromPicklist();
        
        // Initialize all lifecycle groups with empty arrays
        lifecycleOrder.forEach(lifecycle => {
            groups[lifecycle] = {
                lifecycle: lifecycle,
                label: `${lifecycle} (${this.getAutomationsByLifecycle(lifecycle).length})`,
                automations: []
            };
        });
        
        // Add automations to their respective groups
        this.filteredAutomations.forEach(automation => {
            const lifecycle = automation.Lifecycle_Stage__c || 'Other';
            if (groups[lifecycle]) {
                groups[lifecycle].automations.push(automation);
                // Update the label with the new count
                groups[lifecycle].label = `${lifecycle} (${groups[lifecycle].automations.length})`;
            }
        });
        
        // Return only groups that have automations (remove stages with 0 counts)
        return lifecycleOrder
            .map(lifecycle => groups[lifecycle])
            .filter(group => group.automations.length > 0);
    }

    // Get lifecycle stages from picklist values
    getLifecycleStagesFromPicklist() {
        const lifecycleStages = ['Other']; // Default fallback
        
        if (this.lifecycleStagePicklistValues && this.lifecycleStagePicklistValues.data) {
            lifecycleStages.length = 0; // Clear the array
            this.lifecycleStagePicklistValues.data.values.forEach(option => {
                lifecycleStages.push(option.value);
            });
        }
        
        return lifecycleStages;
    }

    getAutomationsByLifecycle(lifecycle) {
        return this.filteredAutomations.filter(automation => 
            automation.Lifecycle_Stage__c === lifecycle
        );
    }

    handleAutomationSelect(event) {
        const automationId = event.currentTarget.dataset.id;
        this.selectedAutomation = this.allAutomations.find(a => a.Id === automationId);
    }

    // Toggle automation on/off
    async handleToggleAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const newState = event.detail.checked; // This is the new state the user wants
        
        // Find the automation details
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }
        
        // Show detailed confirmation dialog
        const confirmed = await this.showDetailedConfirmation(automation, newState);
        if (!confirmed) {
            // Revert the toggle state since user cancelled
            event.target.checked = !newState;
            return;
        }

        this.loadingAutomationId = automationId;
        
        try {
            if (newState) {
                await startAutomation({ automationId });
                this.showToast('Success', 'Automation started successfully!', 'success');
            } else {
                await stopAutomation({ automationId });
                this.showToast('Success', 'Automation stopped successfully!', 'success');
            }
            
            // Update only this specific automation
            this.updateSingleAutomationStatus(automationId, newState);
        } catch (error) {
            // Revert the toggle state on error
            event.target.checked = !newState;
            console.error('Toggle automation error:', error);
            this.showToast('Error', error.body?.message || error.message || 'Failed to toggle automation', 'error');
        } finally {
            this.loadingAutomationId = null;
        }
    }

    // Update single automation status and record count
    updateSingleAutomationStatus(automationId, newState) {
        // Update the automation status in both arrays
        this.updateAutomationInArray(this.allAutomations, automationId, newState);
        this.updateAutomationInArray(this.filteredAutomations, automationId, newState);
        
        // Load record count ONLY when toggled ON (activated)
        if (newState) {
            this.loadSingleAutomationRecordCount(automationId);
        } else {
            // When toggled OFF (deactivated), just set count to 0 without API call
            this.updateAutomationRecordCount(automationId, 0, true);
        }
    }

    // Update automation in array
    updateAutomationInArray(automations, automationId, newState) {
        const automation = automations.find(automation => automation.Id === automationId);
        if (automation) {
            automation.Is_Active__c = newState;
        }
    }

    // Load record count for single automation
    async loadSingleAutomationRecordCount(automationId) {
        try {
            const automationIds = [automationId];
            const result = await getAutomationRecordCountsForSection({ automationIds });
            if (result && result.length > 0) {
                const recordCount = result[0].recordCount;
                this.updateAutomationRecordCount(automationId, recordCount, true);
            }
        } catch (error) {
            console.error('Error loading single automation record count:', error);
            this.updateAutomationRecordCount(automationId, 0, true);
        }
    }

    // Update automation record count
    updateAutomationRecordCount(automationId, recordCount, recordCountLoaded = true) {
        // Update in allAutomations array
        const allAutomation = this.allAutomations.find(automation => automation.Id === automationId);
        if (allAutomation) {
            allAutomation.recordCount = recordCount;
            allAutomation.recordCountLoaded = recordCountLoaded;
        }

        // Update in filteredAutomations array
        const filteredAutomation = this.filteredAutomations.find(automation => automation.Id === automationId);
        if (filteredAutomation) {
            filteredAutomation.recordCount = recordCount;
            filteredAutomation.recordCountLoaded = recordCountLoaded;
        }
    }

    // Show detailed confirmation dialog
    showDetailedConfirmation(automation, newState) {
        return new Promise((resolve) => {
            const action = newState ? 'start' : 'stop';
            
            // Build communication types text
            const communicationTypes = automation.channels || [];
            const communicationText = communicationTypes.length > 0 
                ? communicationTypes.join(', ') 
                : 'No communication types configured';
            
            // Build confirmation message
            let message = `Are you sure you want to ${action} the automation "${automation.Name}"?\n\n`;
            message += `📅 Next Scheduled Execution: ${automation.formattedNextExecution || 'Not scheduled'}\n`;
            message += `📊 Total Records Affected: ${automation.recordCount || 0}\n`;
            message += `📧 Communication Types: ${communicationText}\n`;
            message += `🎯 Target Object: ${automation.targetObjectLabel || automation.Target_Object__c}\n`;
            
            if (automation.Description__c) {
                message += `📝 Description: ${automation.Description__c}\n`;
            }
            
            if (automation.Lifecycle_Stage__c) {
                message += `🔄 Lifecycle Stage: ${automation.Lifecycle_Stage__c}\n`;
            }
                        
            const confirmed = confirm(message);
            resolve(confirmed);
        });
    }

    // Delete automation
    async handleDeleteAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        // Find the automation details
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }
        if (automation.Is_Active__c) {
            this.showToast('Warning', 'Please deactivate the automation before deleting. Active automations cannot be deleted.', 'warning');
            return;
        }
        
        // Show detailed deletion confirmation
        const confirmed = await this.showDeleteConfirmation(automation);
        if (!confirmed) {
            return;
        }

        this.loadingAutomationId = automationId;
        
        try {
            await deleteAutomation({ automationId });
            this.showToast('Success', 'Automation deleted successfully!', 'success');
            
            // Refresh the automation list and counts
            await this.loadAllAutomations(false);
            
            // Clear selection if the deleted automation was selected
            if (this.selectedAutomation?.Id === automationId) {
                this.selectedAutomation = null;
            }
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to delete automation', 'error');
        } finally {
            this.loadingAutomationId = null;
        }
    }

    // Show detailed deletion confirmation
    showDeleteConfirmation(automation) {
        return new Promise((resolve) => {
            // Build communication types text
            const communicationTypes = automation.channels || [];
            const communicationText = communicationTypes.length > 0 
                ? communicationTypes.join(', ') 
                : 'No communication types configured';
            
            // Build confirmation message
            let message = `Are you sure you want to delete the automation "${automation.Name}"?\n\n`;
            message += `⚠️  This action cannot be undone!\n\n`;
            message += `📅 Next Scheduled Execution: ${automation.formattedNextExecution || 'Not scheduled'}\n`;
            message += `📊 Total Records Affected: ${automation.recordCount || 0}\n`;
            message += `📧 Communication Types: ${communicationText}\n`;
            message += `🎯 Target Object: ${automation.targetObjectLabel || automation.Target_Object__c}\n`;
            
            if (automation.Description__c) {
                message += `📝 Description: ${automation.Description__c}\n`;
            }
            
            if (automation.Lifecycle_Stage__c) {
                message += `🔄 Lifecycle Stage: ${automation.Lifecycle_Stage__c}\n`;
            }
            
            message += `\nThis will permanently delete the automation and all its associated communication configurations.`;
            
            const confirmed = confirm(message);
            resolve(confirmed);
        });
    }

    // Start automation
    async handleStartAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        // Find the automation details
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }
        
        // Show detailed start confirmation
        const confirmed = await this.showDetailedConfirmation(automation, true);
        if (!confirmed) {
            return;
        }

        this.loadingAutomationId = automationId;
        
        try {
            await startAutomation({ automationId });
            this.showToast('Success', 'Automation started successfully!', 'success');
            this.updateSingleAutomationStatus(automationId, true);
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to start automation', 'error');
        } finally {
            this.loadingAutomationId = null;
        }
    }

    // Stop automation
    async handleStopAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        if (!confirm('Are you sure you want to stop this automation?')) {
            return;
        }

        this.loadingAutomationId = automationId;
        
        try {
            await stopAutomation({ automationId });
            this.showToast('Success', 'Automation stopped successfully!', 'success');
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to stop automation', 'error');
        } finally {
            this.loadingAutomationId = null;
        }
    }

    // New automation handlers
    handleNewAutomation() {
        this.isEditing = false;
        this.editingAutomationId = null;
        this.showAddAutomationModal = true;
    }

    handleCloseAddAutomationModal() {
        this.showAddAutomationModal = false;
        this.isEditing = false;
        this.isViewMode = false;
        this.editingAutomationId = null; // This resets both editing and cloning state
    }

    async handleAutomationCreated(event) {
        // Don't show duplicate toast - the modal already shows the appropriate message
        const automationId = event?.detail?.automationId;
        
        if (automationId) {
            await this.loadSingleAutomation(automationId);
        } else {
            await this.loadAllAutomations(false);
        }
        
        this.isEditing = false;
    }

    // Load a single automation and add/update it in the list
    async loadSingleAutomation(automationId) {
        try {
            // Reuse getAllAutomations and find the specific one
            const allAutomations = await getAllAutomations();
            const automation = allAutomations.find(a => a.Id === automationId);
            
            if (!automation) {
                await this.loadAllAutomations(false);
                return;
            }

            // Load target dates for this automation
            let targetDates = [];
            let formattedTargetDates = [];
            try {
                const targetDatesMap = await getAutomationTargetDates({ automationIds: [automationId] });
                targetDates = targetDatesMap[automationId] || [];
                formattedTargetDates = this.formatTargetDates(targetDates);
            } catch (err) {
                console.error('Error loading target dates for automation:', err);
            }

            // Add computed properties
            const fullDescription = automation.Is_Reschedule__c ? automation.Reschedule_Reason__c : automation.Description__c;
            const enrichedAutomation = {
                ...automation,
                channels: this.extractChannels(automation),
                targetObjectLabel: this.getTargetObjectLabel(automation.Target_Object__c),
                formattedNextExecution: this.formatDateTimeShort(automation.Next_Execution_Time__c),
                formattedNextExecutionFull: this.formatDateTimeFull(automation.Next_Execution_Time__c),
                formattedLastExecution: this.formatDateTimeShort(automation.Last_Execution_Time__c),
                formattedLastExecutionFull: this.formatDateTimeFull(automation.Last_Execution_Time__c),
                recordCount: '-',
                recordCountLoaded: false,
                displayDescription: this.truncateDescription(fullDescription),
                fullDescription: fullDescription,
                targetDates: targetDates,
                formattedTargetDates: formattedTargetDates
            };

            // Check if automation already exists (edit case)
            const index = this.allAutomations.findIndex(a => a.Id === automationId);
            
            if (index !== -1) {
                // Update existing automation
                this.allAutomations = [
                    ...this.allAutomations.slice(0, index),
                    enrichedAutomation,
                    ...this.allAutomations.slice(index + 1)
                ];
            } else {
                // Add new automation at the beginning
                this.allAutomations = [enrichedAutomation, ...this.allAutomations];
            }

            this.filterAutomations();
            
            // Load record count for the newly added/updated automation
            await this.loadSingleAutomationRecordCount(automationId);
        } catch (error) {
            console.error('%c✗ Error loading single automation:', 'color: red; font-weight: bold', error);
            // Fallback to full reload if error occurs
            await this.loadAllAutomations(false);
        }
    }

    // View automation handler - opens same modal in read-only mode (allowed even when active)
    handleViewAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        if (!automationId) {
            return;
        }
        this.isViewMode = true;
        this.isEditing = true;
        this.editingAutomationId = automationId;
        this.showAddAutomationModal = true;
        setTimeout(() => {
            const modal = this.template.querySelector('c-ri-_-add-automation-modal');
            if (modal && modal.loadAutomationData) {
                modal.loadAutomationData();
            }
        }, 200);
    }

    // Edit automation handler
    async handleEditAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        try {
            // Get the automation to check if it's active
            const automation = this.allAutomations.find(a => a.Id === automationId);
            
            if (automation && automation.Is_Active__c) {
                // Show warning that automation needs to be deactivated first
                this.showToast('Warning', 'Please deactivate the automation before editing. Active automations cannot be modified.', 'warning');
                return;
            }
            
            // Set editing mode and show modal
            this.isEditing = true;
            this.isViewMode = false;
            this.editingAutomationId = automationId;
            this.showAddAutomationModal = true;
            
            // Wait for the modal to be rendered, then load the data
            setTimeout(() => {
                const modal = this.template.querySelector('c-ri-_-add-automation-modal');
                if (modal && modal.loadAutomationData) {
                    modal.loadAutomationData();
                }
            }, 200);
            
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load automation for editing', 'error');
        }
    }

    // Clone automation handler
    async handleCloneAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        try {
            // Set cloning mode and show modal
            this.isViewMode = false;
            this.isEditing = false; // Not editing, creating a clone
            this.editingAutomationId = automationId; // Use this to load the data to clone
            this.showAddAutomationModal = true;
            
            // Wait for the modal to be rendered, then load the data for cloning
            setTimeout(() => {
                const modal = this.template.querySelector('c-ri-_-add-automation-modal');
                if (modal && modal.loadAutomationDataForCloning) {
                    modal.loadAutomationDataForCloning();
                }
            }, 200);
            
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load automation for cloning', 'error');
        }
    }

    // Success/Error toast handlers
    handleCloseSuccess() {
        this.showSuccess = false;
    }

    handleCloseError() {
        this.showError = false;
    }

    // Lifecycle methods
    async connectedCallback() {
        this.userTimezone = 'America/New_York'; // Always use EST/EDT
        this.updateCurrentEstTime();
        // Update EST time every second
        this.estTimeInterval = setInterval(() => {
            this.updateCurrentEstTime();
        }, 1000);
        await this.loadAllAutomations();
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
            timeZone: this.userTimezone,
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

    // Load all automations
    async loadAllAutomations(manageLoadingState = true) {
        if (manageLoadingState) {
            this.isLoadingAutomations = true;
        }
        
        try {
            const automations = await getAllAutomations();
            this.allAutomations = Array.isArray(automations) ? automations : [];
            
            // Add computed properties to each automation
            this.allAutomations = this.allAutomations.map(automation => {
                const fullDescription = automation.Is_Reschedule__c ? automation.Reschedule_Reason__c : automation.Description__c;
                return {
                    ...automation,
                    channels: this.extractChannels(automation),
                    targetObjectLabel: this.getTargetObjectLabel(automation.Target_Object__c),
                    formattedNextExecution: this.formatDateTimeShort(automation.Next_Execution_Time__c),
                    formattedNextExecutionFull: this.formatDateTimeFull(automation.Next_Execution_Time__c),
                    formattedLastExecution: this.formatDateTimeShort(automation.Last_Execution_Time__c),
                    formattedLastExecutionFull: this.formatDateTimeFull(automation.Last_Execution_Time__c),
                    recordCount: this.getRecordCountForAutomation(),
                    displayDescription: this.truncateDescription(fullDescription),
                    fullDescription: fullDescription
                };
            });
            
            this.filterAutomations();
            await this.loadTargetDates();
            await this.loadRecordCounts();
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load automations', 'error');
            this.allAutomations = [];
            this.filteredAutomations = [];
        } finally {
            if (manageLoadingState) {
                this.isLoadingAutomations = false;
            }
        }
    }

    // Load target dates for all automations based on where clause date expressions
    async loadTargetDates() {
        try {
            const automationIds = this.allAutomations.map(a => a.Id);
            if (automationIds.length === 0) return;

            const targetDatesMap = await getAutomationTargetDates({ automationIds });

            this.allAutomations = this.allAutomations.map(automation => {
                const dates = targetDatesMap[automation.Id] || [];
                return {
                    ...automation,
                    targetDates: dates,
                    formattedTargetDates: this.formatTargetDates(dates)
                };
            });
            this.filterAutomations();
        } catch (error) {
            console.error('Error loading target dates:', error);
        }
    }

    // Format a list of date strings (yyyy-MM-dd) to display objects with formatted date and key
    formatTargetDates(dateList) {
        if (!dateList || dateList.length === 0) return [];
        const today = new Date().toISOString().split('T')[0];
        return dateList.map(dateString => {
            try {
                const parts = dateString.split('-');
                if (parts.length !== 3) return { key: dateString, label: dateString };
                const label = dateString === today ? ' (Today)' : '';
                return {
                    key: dateString,
                    label: `${parts[1]}/${parts[2]}/${parts[0]}${label}`
                };
            } catch (error) {
                return { key: dateString, label: dateString };
            }
        });
    }

    // Load record counts (summary only - lazy load section counts)
    async loadRecordCounts() {
        try {
            const summaryCounts = await getAutomationSummaryCounts();
            this.automationRecordCounts = new Map(Object.entries(summaryCounts));
            
            // Initialize automations with placeholder record counts (will be loaded when section expands)
            this.allAutomations = this.allAutomations.map(automation => ({
                ...automation,
                recordCount: '-', // Placeholder text
                recordCountLoaded: false // Track if count has been loaded
            }));
            this.filterAutomations();
        } catch (error) {
            console.error('Error loading record counts:', error);
            this.automationRecordCounts = new Map();
        }
    }

    // Load record counts for a specific lifecycle section
    async loadRecordCountsForSection(sectionName) {
        try {            
            // Check if already loading or loaded
            if (this.loadingSections.has(sectionName) || this.loadedSections.has(sectionName)) {
                return;
            }

            // Mark as loading
            this.loadingSections.add(sectionName);
            
            // Get automation IDs for this section
            const automationIds = this.getAutomationIdsForSection(sectionName);
            
            if (automationIds.length === 0) {
                this.loadingSections.delete(sectionName);
                return;
            }

            // Update UI to show loading state for this section
            this.updateSectionRecordCounts(automationIds, 'Loading...');

            // Load record counts for this section
            const sectionCounts = await getAutomationRecordCountsForSection({ automationIds });
            
            // Update the automations with their record counts
            sectionCounts.forEach(countWrapper => {
                this.updateAutomationRecordCount(countWrapper.automationId, countWrapper.recordCount, true);
            });
            
            // Mark section as loaded
            this.loadedSections.add(sectionName);
            this.loadingSections.delete(sectionName);
        } catch (error) {
            console.error('Error loading record counts for section:', error);
            // Update section to show error state
            const automationIds = this.getAutomationIdsForSection(sectionName);
            this.updateSectionRecordCounts(automationIds, 'Error');
            this.loadingSections.delete(sectionName);
        }
    }

    // Get automation IDs for a specific lifecycle section
    getAutomationIdsForSection(sectionName) {
        
        const filteredAutomations = this.allAutomations.filter(automation => {
            const automationSection = this.getAutomationSection(automation);
            return automationSection === sectionName;
        });
        
        const automationIds = filteredAutomations.map(automation => automation.Id);
        return automationIds;
    }

    // Determine which section an automation belongs to based on lifecycle stage
    getAutomationSection(automation) {
        // Use the same logic as groupedAutomations getter
        return automation.Lifecycle_Stage__c || 'Other';
    }

    // Update record counts for all automations in a section
    updateSectionRecordCounts(automationIds, count) {
        this.allAutomations = this.allAutomations.map(automation => {
            if (automationIds.includes(automation.Id)) {
                return {
                    ...automation,
                    recordCount: count,
                    recordCountLoaded: count !== 'Loading...'
                };
            }
            return automation;
        });
        this.filterAutomations();
    }

    // Helper method to update automation record count in the UI
    updateAutomationRecordCount(automationId, count, isLoaded = false) {
        this.allAutomations = this.allAutomations.map(automation => {
            if (automation.Id === automationId) {
                return {
                    ...automation,
                    recordCount: count,
                    recordCountLoaded: isLoaded
                };
            }
            return automation;
        });
        this.filterAutomations();
    }

    // Refresh record counts
    async refreshRecord() {
        // Clear the section tracking to reset state
        this.loadedSections.clear();
        this.loadingSections.clear();
        // Collapse all accordion sections
        this.activeSectionNames = [];
        
        await this.loadAllAutomations();
    }



    // Helper methods
    getTargetObjectLabel(targetObjectValue) {
        const objectMap = {
            'VRNA__Policy__c': 'Policy',
            'Account': 'Account',
            'VRNA__Change_Request_Endorsement__c': 'Policy Change'
        };
        return objectMap[targetObjectValue] || targetObjectValue;
    }

    extractChannels(automation) {
        const channels = [];
        if (automation.Email_Automations__r && automation.Email_Automations__r.length > 0) {
            channels.push('Email');
        }
        if (automation.SMS_Automations__r && automation.SMS_Automations__r.length > 0) {
            channels.push('SMS');
        }
        if (automation.Task_Automations__r && automation.Task_Automations__r.length > 0) {
            channels.push('Task');
        }
        return channels;
    }

    formatDateTime(dateTimeString) {
        if (!dateTimeString) return null;
        
        try {
            const date = new Date(dateTimeString);
            if (isNaN(date.getTime())) return null;
            
            return date.toLocaleDateString('en-US', { 
                timeZone: this.userTimezone,
                year: 'numeric',
                month: '2-digit',
                day: '2-digit'
            }) + ' ' + date.toLocaleTimeString('en-US', { 
                timeZone: this.userTimezone,
                hour: '2-digit', 
                minute: '2-digit',
                hour12: true
            }) + ' EST';
        } catch (error) {
            console.error('Error formatting date:', error);
            return null;
        }
    }

    formatDateTimeShort(dateTimeString) {
        if (!dateTimeString) return null;
        try {
            const date = new Date(dateTimeString);
            if (isNaN(date.getTime())) return null;
            
            // Format in EST timezone: "MM/DD HH:MM AM/PM EST"
            const formatter = new Intl.DateTimeFormat('en-US', {
                timeZone: this.userTimezone,
                month: '2-digit',
                day: '2-digit',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            });
            
            const parts = formatter.formatToParts(date);
            const month = parts.find(p => p.type === 'month').value;
            const day = parts.find(p => p.type === 'day').value;
            const hour = parts.find(p => p.type === 'hour').value;
            const minute = parts.find(p => p.type === 'minute').value;
            const dayPeriod = parts.find(p => p.type === 'dayPeriod').value;
            
            return `${month}/${day} ${hour}:${minute} ${dayPeriod} EST`;
        } catch (error) {
            console.error('Error formatting date:', error);
            return null;
        }
    }

    formatDateTimeFull(dateTimeString) {
        if (!dateTimeString) return null;
        try {
            const date = new Date(dateTimeString);
            if (isNaN(date.getTime())) return null;
            
            // Format full date and time in EST timezone
            return date.toLocaleDateString('en-US', { 
                timeZone: this.userTimezone,
                year: 'numeric',
                month: '2-digit',
                day: '2-digit'
            }) + ' ' + date.toLocaleTimeString('en-US', { 
                timeZone: this.userTimezone,
                hour: '2-digit', 
                minute: '2-digit',
                hour12: true
            }) + ' EST';
        } catch (error) {
            console.error('Error formatting date:', error);
            return null;
        }
    }

    getRecordCountForAutomation() {
        // This will be populated when we load individual automation record counts
        // For now, return a placeholder
        return 'Loading...';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    // Preview automation handler
    async handlePreviewAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const automation = this.allAutomations.find(a => a.Id === automationId);
        
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        // Load SMS template data if SMS automation exists
        if (automation.SMS_Automations__r && automation.SMS_Automations__r.length > 0) {
            await this.loadSMSTemplateData(automation);
        }

        this.selectedAutomation = automation;
        this.showPreviewModal = true;
    }

    // Load SMS template data for preview
    async loadSMSTemplateData(automation) {
        try {
            const smsAuto = automation.SMS_Automations__r[0];
            const templateId = smsAuto.SMS_Template__c;
            
            if (templateId) {
                // Get template name and body
                const templateData = await getSMSTemplateById({ templateId: templateId });
                
                // Get template preview with merge fields resolved
                let templatePreview = '';
                if (this.recordId) {
                    templatePreview = await getSMSTemplatePreview({ 
                        templateId: templateId, 
                        recordId: this.recordId 
                    });
                }
                
                // Add SMS template data to automation object
                automation.smsTemplateName = templateData.name || '';
                automation.smsTemplateBody = templatePreview || templateData.body || '';
                automation.smsRecipientType = smsAuto.Recipient_Type__c;
                automation.smsCustomMessage = smsAuto.Custom_Message__c;
            }
        } catch (error) {
            console.error('Error loading SMS template data:', error);
        }
    }

    // Close preview modal handler
    handleClosePreview() {
        this.showPreviewModal = false;
        this.selectedAutomation = null;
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