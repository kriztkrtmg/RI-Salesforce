import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAllAutomations from '@salesforce/apex/RI_CommunicationAutomationController.getAllAutomations';
import startAutomation from '@salesforce/apex/RI_CommunicationAutomationController.startAutomation';
import stopAutomation from '@salesforce/apex/RI_CommunicationAutomationController.stopAutomation';
import deleteAutomation from '@salesforce/apex/RI_CommunicationAutomationController.deleteAutomation';
import getAutomationRecords from '@salesforce/apex/RI_CommunicationAutomationController.getAutomationRecords';
import testAgentAgencyFilter from '@salesforce/apex/RI_CommunicationAutomationController.testAgentAgencyFilter';
import getAutomationRecordCounts from '@salesforce/apex/RI_CommunicationAutomationController.getAutomationRecordCounts';
import getAutomationSummaryCounts from '@salesforce/apex/RI_CommunicationAutomationController.getAutomationSummaryCounts';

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
    @track editingAutomationId = null;
    @track searchTerm = '';
    @track selectedFilters = [];
    @track automationRecordCounts = new Map();
    
    // Records modal state
    @track showRecordsModal = false;
    @track recordsModalAutomationId = null;
    @track recordsModalAutomationName = '';
    @track recordsList = [];
    @track isLoadingRecords = false;
    
    // Loading states
    @track isLoadingAutomations = false;
    @track loadingAutomationId = null; // Track which automation is being started/stopped

    // Open modal with records for an automation
    async handleOpenRecordsModal(event) {
        const automationId = event.currentTarget.dataset.id;
        const automationName = event.currentTarget.dataset.name || '';

        this.recordsModalAutomationId = automationId;
        this.recordsModalAutomationName = automationName;
        this.showRecordsModal = true;
        this.isLoadingRecords = true;
        this.recordsList = [];

        try {
            const records = await getAutomationRecords({ automationId: automationId, maxRecords: 200 });
            this.recordsList = Array.isArray(records) ? records : [];
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load records', 'error');
            this.recordsList = [];
        } finally {
            this.isLoadingRecords = false;
        }
    }

    handleCloseRecordsModal() {
        this.showRecordsModal = false;
        this.recordsModalAutomationId = null;
        this.recordsModalAutomationName = '';
        this.recordsList = [];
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
                        case 'lifecycle-prospective':
                            return automation.Lifecycle_Stage__c === 'Prospective';
                        case 'lifecycle-onboarding':
                            return automation.Lifecycle_Stage__c === 'Onboarding';
                        case 'lifecycle-carrier-notices':
                            return automation.Lifecycle_Stage__c === 'Carrier Notices';
                        case 'lifecycle-cancellation':
                            return automation.Lifecycle_Stage__c === 'Cancellation';
                        case 'lifecycle-renewal':
                            return automation.Lifecycle_Stage__c === 'Renewal';
                        case 'lifecycle-cross-sell':
                            return automation.Lifecycle_Stage__c === 'Cross-Sell';
                        case 'lifecycle-non-renewal':
                            return automation.Lifecycle_Stage__c === 'Non-Renewal';
                        case 'lifecycle-rewrite':
                            return automation.Lifecycle_Stage__c === 'Rewrite/Remarket';
                        case 'lifecycle-lost':
                            return automation.Lifecycle_Stage__c === 'Lost';
                        case 'lifecycle-winback':
                            return automation.Lifecycle_Stage__c === 'Winback';
                        case 'lifecycle-custom':
                            return automation.Lifecycle_Stage__c === 'Custom';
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

    // Lifecycle stage filter button classes
    get filterProspectiveButtonClass() {
        return this.selectedFilters.includes('lifecycle-prospective') ? 'filter-tag tag-prospective active' : 'filter-tag tag-prospective';
    }

    get filterOnboardingButtonClass() {
        return this.selectedFilters.includes('lifecycle-onboarding') ? 'filter-tag tag-onboarding active' : 'filter-tag tag-onboarding';
    }

    get filterCarrierNoticesButtonClass() {
        return this.selectedFilters.includes('lifecycle-carrier-notices') ? 'filter-tag tag-carrier-notices active' : 'filter-tag tag-carrier-notices';
    }

    get filterCancellationButtonClass() {
        return this.selectedFilters.includes('lifecycle-cancellation') ? 'filter-tag tag-cancellation active' : 'filter-tag tag-cancellation';
    }

    get filterRenewalButtonClass() {
        return this.selectedFilters.includes('lifecycle-renewal') ? 'filter-tag tag-renewal active' : 'filter-tag tag-renewal';
    }

    get filterCrossSellButtonClass() {
        return this.selectedFilters.includes('lifecycle-cross-sell') ? 'filter-tag tag-cross-sell active' : 'filter-tag tag-cross-sell';
    }

    get filterNonRenewalButtonClass() {
        return this.selectedFilters.includes('lifecycle-non-renewal') ? 'filter-tag tag-non-renewal active' : 'filter-tag tag-non-renewal';
    }

    get filterRewriteButtonClass() {
        return this.selectedFilters.includes('lifecycle-rewrite') ? 'filter-tag tag-rewrite active' : 'filter-tag tag-rewrite';
    }

    get filterLostButtonClass() {
        return this.selectedFilters.includes('lifecycle-lost') ? 'filter-tag tag-lost active' : 'filter-tag tag-lost';
    }

    get filterWinbackButtonClass() {
        return this.selectedFilters.includes('lifecycle-winback') ? 'filter-tag tag-winback active' : 'filter-tag tag-winback';
    }

    get filterCustomButtonClass() {
        return this.selectedFilters.includes('lifecycle-custom') ? 'filter-tag tag-custom active' : 'filter-tag tag-custom';
    }

    handleAutomationSelect(event) {
        const automationId = event.currentTarget.dataset.id;
        this.selectedAutomation = this.allAutomations.find(a => a.Id === automationId);
    }

    // Toggle automation on/off
    async handleToggleAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const newState = event.detail.checked; // This is the new state the user wants
        
        const confirmMessage = newState 
            ? 'Are you sure you want to start this automation?' 
            : 'Are you sure you want to stop this automation?';
        
        if (!confirm(confirmMessage)) {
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
            
            // Refresh the automation list and counts
            await this.loadAllAutomations(false);
        } catch (error) {
            // Revert the toggle state on error
            event.target.checked = !newState;
            console.error('Toggle automation error:', error);
            this.showToast('Error', error.body?.message || error.message || 'Failed to toggle automation', 'error');
        } finally {
            this.loadingAutomationId = null;
        }
    }

    // Delete automation
    async handleDeleteAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const automationName = event.currentTarget.dataset.name || 'this automation';
        
        if (!confirm(`Are you sure you want to delete ${automationName}? This action cannot be undone.`)) {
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

    // Start automation
    async handleStartAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        if (!confirm('Are you sure you want to start this automation?')) {
            return;
        }

        this.loadingAutomationId = automationId;
        
        try {
            await startAutomation({ automationId });
            this.showToast('Success', 'Automation started successfully!', 'success');
            await this.loadAllAutomations(false);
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
            await this.loadAllAutomations(false);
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
        this.editingAutomationId = null; // This resets both editing and cloning state
    }

    handleAutomationCreated(event) {
        const { automationId } = event.detail;
        // Don't show duplicate toast - the modal already shows the appropriate message
        this.loadAllAutomations(false);
        this.isEditing = false;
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
        await this.loadAllAutomations();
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
            this.allAutomations = this.allAutomations.map(automation => ({
                ...automation,
                channels: this.extractChannels(automation),
                targetObjectLabel: this.getTargetObjectLabel(automation.Target_Object__c),
                formattedNextExecution: this.formatDateTime(automation.Next_Execution_Time__c),
                formattedLastExecution: this.formatDateTime(automation.Last_Execution_Time__c),
                recordCount: this.getRecordCountForAutomation(automation.Id)
            }));
            
            this.filterAutomations();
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

    // Load record counts
    async loadRecordCounts() {
        try {
            const summaryCounts = await getAutomationSummaryCounts();
            this.automationRecordCounts = new Map(Object.entries(summaryCounts));
            
            // Also load individual automation record counts
            const individualCounts = await getAutomationRecordCounts();
            if (Array.isArray(individualCounts)) {
                // Update the automations with their record counts
                this.allAutomations = this.allAutomations.map(automation => {
                    const countData = individualCounts.find(count => count.automationId === automation.Id);
                    return {
                        ...automation,
                        recordCount: countData ? countData.recordCount : 0
                    };
                });
                this.filterAutomations();
            }
        } catch (error) {
            console.error('Error loading record counts:', error);
            this.automationRecordCounts = new Map();
        }
    }

    // Refresh record counts
    async refreshRecord() {
        await this.loadAllAutomations();
    }

    // Test agent/agency filter for debugging
    async testAgentAgencyFilter(event) {
        const automationId = event.currentTarget.dataset.id;
        try {
            const result = await testAgentAgencyFilter({ automationId: automationId });
            console.log('Agent/Agency Filter Test Result:', result);
            this.showToast('Debug Info', result, 'info');
        } catch (error) {
            console.error('Error testing agent/agency filter:', error);
            this.showToast('Error', error.body?.message || 'Failed to test filter', 'error');
        }
    }

    // Helper methods
    getTargetObjectLabel(targetObjectValue) {
        const objectMap = {
            'VRNA__Policy__c': 'Policy'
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
            
            return date.toLocaleDateString() + ' ' + date.toLocaleTimeString([], { 
                hour: '2-digit', 
                minute: '2-digit' 
            });
        } catch (error) {
            console.error('Error formatting date:', error);
            return null;
        }
    }

    getRecordCountForAutomation(automationId) {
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
}