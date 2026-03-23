import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getUserRolePermissions from '@salesforce/apex/RI_CommAutomationUserPermissions.getUserRolePermissions';
import getUserAgencies from '@salesforce/apex/RI_CommAutomationUserPermissions.getUserAgencies';
import getAgencyProducers from '@salesforce/apex/RI_CommAutomationUserPermissions.getAgencyProducers';

export default class RiPermissionSection extends LightningElement {
    @api isEditing = false;
    @api isViewMode = false;
    @api ownerId;
    @api automationType = 'Custom';
    @api targetAgencies = '';
    @api targetProducers = '';
    
    @track isExpanded = false;
    @track isSystemAdministrator = false;
    @track canSelectAgencies = false;
    @track canSelectProducers = false;
    @track selectedAgencyPills = [];
    @track selectedProducerPills = [];
    @track availableAgencyOptions = [];
    @track availableProducerOptions = [];
    @track allAgencies = [];
    @track allProducers = [];
    @track isLoadingPermissions = true;
    @track agencySelectionValue;
    @track producerSelectionValue;

    // Wire user permissions
    @wire(getUserRolePermissions)
    wiredPermissions({ error, data }) {
        if (data) {
            this.isSystemAdministrator = data.canSelectAllRoles;
            this.canSelectAgencies = data.canSelectAllRoles || data.canSelectAgencyRoles;
            this.canSelectProducers = data.canSelectAllRoles || data.canSelectAgencyRoles;
            this.isLoadingPermissions = false;
            this.notifyPermissionsReady();
            
            if (this.canSelectAgencies) {
                this.loadUserAgencies();
            }
        } else if (error) {
            this.isLoadingPermissions = false;
            console.error('Error loading permissions:', error);
            this.showError('Error loading permissions: ' + (error.body ? error.body.message : error));
            this.notifyPermissionsReady();
        }
    }

    connectedCallback() {
        // Parse existing target agencies and producers if in edit mode
        if (this.isEditing) {
            this.parseTargetAgenciesFromString();
            this.parseTargetProducersFromString();
        }
    }

    // Load agencies available to the user
    loadUserAgencies() {
        getUserAgencies()
            .then(result => {
                this.allAgencies = result.map(agency => ({
                    id: agency.Name,
                    name: agency.Name,
                    value: agency.Id,
                    key: agency.Id,
                    agencyId: agency.Id
                }));
                this.updateAvailableAgencyOptions();
                this.refreshSelectedAgencyPillsNames();
                
                // If in edit mode and agencies were already parsed, reload producers
                if (this.isEditing && this.selectedAgencyPills.length > 0) {
                    this.loadProducersForAgencies();
                }
            })
            .catch(error => {
                console.error('Error loading agencies:', error);
                this.showError('Error loading agencies: ' + (error.body ? error.body.message : error));
            });
    }

    // Load producers for selected agencies
    loadProducersForAgencies() {
        if (this.selectedAgencyPills.length === 0) {
            this.availableProducerOptions = [];
            this.allProducers = [];
            return;
        }

        const agencyIds = this.selectedAgencyPills.map(a => a.value).join(',');
        
        getAgencyProducers({ agencyIds: agencyIds })
            .then(result => {
                // result is List<Map<String, String>> with id, name, email
                this.allProducers = result.map(producer => ({
                    id: producer.id,
                    name: producer.name,
                    email: producer.email || ''
                }));
                this.updateAvailableProducerOptions();
                this.refreshSelectedProducerPillsNames();
            })
            .catch(error => {
                console.error('Error loading producers:', error);
                this.showError('Error loading producers: ' + (error.body ? error.body.message : error));
            });
    }

    // Helper to get agency display name
    getAgencyDisplayName(agencyId) {
        const matchingAgency = this.allAgencies.find(agency =>
            agency.value === agencyId || agency.id === agencyId || agency.name === agencyId
        );
        if (matchingAgency) {
            return matchingAgency.name;
        }
        return agencyId || '';
    }

    getProducerDisplayName(producerId) {
        const matchingProducer = this.allProducers.find(producer => producer.id === producerId);
        if (matchingProducer) {
            return matchingProducer.email
                ? `${matchingProducer.name} (${matchingProducer.email})`
                : matchingProducer.name;
        }
        return producerId ? 'Member (' + producerId.substring(Math.max(0, producerId.length - 5)) + ')' : '';
    }

    getProducerNameOnly(producerId) {
        const matchingProducer = this.allProducers.find(producer => producer.id === producerId);
        if (matchingProducer) {
            return matchingProducer.name;
        }
        return producerId ? 'Member (' + producerId.substring(Math.max(0, producerId.length - 5)) + ')' : '';
    }

    // Update available agency options (exclude already selected)
    updateAvailableAgencyOptions() {
        this.availableAgencyOptions = this.allAgencies.map(agency => ({
            label: agency.name,
            value: agency.value
        }));
    }

    refreshSelectedAgencyPillsNames() {
        if (!this.selectedAgencyPills || this.selectedAgencyPills.length === 0) {
            return;
        }

        this.selectedAgencyPills = this.selectedAgencyPills.map(pill => {
            const matchingAgency = this.allAgencies.find(agency =>
                agency.value === pill.value ||
                agency.id === pill.id ||
                agency.name === pill.name ||
                agency.value === pill.id
            );

            if (matchingAgency) {
                return {
                    id: matchingAgency.id,
                    name: matchingAgency.name,
                    value: matchingAgency.value,
                    key: matchingAgency.key,
                    agencyId: matchingAgency.agencyId
                };
            }

            const pillName = pill.name || pill.id;
            return {
                id: pill.id || pillName,
                name: pillName,
                value: pill.value,
                key: pill.key || pill.id || pillName,
                agencyId: pill.agencyId
            };
        });

        this.updateTargetAgenciesString();
    }

    refreshSelectedProducerPillsNames() {
        if (!this.selectedProducerPills || this.selectedProducerPills.length === 0) {
            return;
        }

        this.selectedProducerPills = this.selectedProducerPills.map(pill => {
            const label = this.getProducerNameOnly(pill.id);
            return {
                id: pill.id,
                name: label
            };
        });
    }

    notifyPermissionsReady() {
        const canShowPermissionSection = this.isSystemAdministrator || this.canSelectAgencies;
        const canShowBackButton = canShowPermissionSection;
        this.dispatchEvent(new CustomEvent('permissionsready', {
            detail: {
                showBackButton: canShowBackButton,
                showPermissionSection: canShowPermissionSection
            }
        }));
    }

    get agencyContainerClass() {
        return this.selectedAgencyPills.length > 0 ? 'has-pill-selection' : '';
    }

    get memberContainerClass() {
        return this.selectedProducerPills.length > 0 ? 'has-pill-selection' : '';
    }

    // Update available producer options (exclude already selected)
    updateAvailableProducerOptions() {
        this.availableProducerOptions = this.allProducers.map(producer => ({
            label: producer.email ? `${producer.name} (${producer.email})` : producer.name,
            value: producer.id
        }));
    }

    // Parse target agencies from comma-separated string
    parseTargetAgenciesFromString() {
        if (this.targetAgencies) {
            const ids = this.targetAgencies.split(',').map(id => id.trim()).filter(id => id);
            this.selectedAgencyPills = ids.map(id => ({
                id: id,
                name: id,
                value: id,
                key: id
            }));
        }
    }

    // Parse target producers from comma-separated string
    parseTargetProducersFromString() {
        if (this.targetProducers) {
            const ids = this.targetProducers.split(',').map(id => id.trim()).filter(id => id);
            this.selectedProducerPills = ids.map(id => ({ 
                id: id, 
                name: this.getProducerNameOnly(id)
            }));
        }
    }

    // Event Handlers
    handleToggle() {
        this.isExpanded = !this.isExpanded;
    }

    handleAutomationTypeChange(event) {
        this.automationType = event.detail.value;
        this.dispatchEvent(new CustomEvent('automationtypechange', {
            detail: { value: this.automationType }
        }));
    }

    handleOwnerChange(event) {
        const recordId = event.detail.recordId || event.detail.value;
        this.ownerId = recordId;
        this.dispatchEvent(new CustomEvent('ownerchange', {
            detail: { value: this.ownerId }
        }));
    }

    handleAgencySelect(event) {
        const agencyId = event.detail.value;
        if (agencyId) {
            const alreadySelected = this.selectedAgencyPills.some(a => a.value === agencyId);
            this.agencySelectionValue = undefined;
            this.resetComboboxValue('agencyCombo');
            if (alreadySelected) {
                return;
            }
            const agency = this.allAgencies.find(a => a.value === agencyId);
            if (agency) {
                const newSelection = {
                    id: agency.id,
                    name: agency.name,
                    value: agency.value,
                    key: agency.key,
                    agencyId: agency.agencyId
                };
                this.selectedAgencyPills = [...this.selectedAgencyPills, newSelection];
                this.updateTargetAgenciesString();
                
                // Reload producers when agencies change
                this.loadProducersForAgencies();
                
                // Clear producer selection when agencies change
                this.selectedProducerPills = [];
                this.updateTargetProducersString();
                this.producerSelectionValue = null;
                this.agencySelectionValue = undefined;
            }
        }
    }

    handleRemoveAgency(event) {
        const agencyId = event.currentTarget.dataset.agencyKey || event.currentTarget.dataset.agencyId;
        this.selectedAgencyPills = this.selectedAgencyPills.filter(a => a.value !== agencyId);
        this.updateTargetAgenciesString();
        
        // Reload producers when agencies change
        this.loadProducersForAgencies();
        
        // Clear producer selection when agencies change
        this.selectedProducerPills = [];
        this.updateTargetProducersString();
        this.producerSelectionValue = null;
        this.agencySelectionValue = undefined;
        this.resetComboboxValue('agencyCombo');
    }

    handleProducerSelect(event) {
        const producerId = event.detail.value;
        if (producerId) {
            const alreadySelected = this.selectedProducerPills.some(p => p.id === producerId);
            this.producerSelectionValue = undefined;
            this.resetComboboxValue('memberCombo');
            if (alreadySelected) {
                return;
            }
            const producer = this.allProducers.find(p => p.id === producerId);
            if (producer) {
                this.selectedProducerPills = [...this.selectedProducerPills, producer];
                this.updateTargetProducersString();
                this.refreshSelectedProducerPillsNames();
                this.producerSelectionValue = undefined;
            }
        }
    }

    handleRemoveProducer(event) {
        const producerId = event.currentTarget.dataset.producerId;
        this.selectedProducerPills = this.selectedProducerPills.filter(p => p.id !== producerId);
        this.updateTargetProducersString();
        this.refreshSelectedProducerPillsNames();
        this.producerSelectionValue = undefined;
        this.resetComboboxValue('memberCombo');
    }

    handleNext() {
        if (!this.ownerId) {
            this.showError('Please select an Owner before proceeding.');
            return;
        }

        this.dispatchEvent(new CustomEvent('navigatenext'));
    }

    // Update target agencies string for saving
    updateTargetAgenciesString() {
        this.targetAgencies = this.selectedAgencyPills.map(a => a.id).join(',');
        this.dispatchEvent(new CustomEvent('targetagencieschange', {
            detail: { value: this.targetAgencies }
        }));
    }

    // Update target producers string for saving
    updateTargetProducersString() {
        this.targetProducers = this.selectedProducerPills.map(p => p.id).join(',');
        this.dispatchEvent(new CustomEvent('targetproducerschange', {
            detail: { value: this.targetProducers }
        }));
    }

    // Getters
    get accordionIcon() {
        return this.isExpanded ? 'utility:collapse_all' : 'utility:expand_all';
    }

    get contentClass() {
        return this.isExpanded ? 'section-content expanded' : 'section-content collapsed';
    }

    @api
    expandAndScroll() {
        this.isExpanded = true;
        setTimeout(() => {
            const section = this.template.querySelector('.modal-section-box');
            if (section) {
                section.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }, 150);
    }

    get producerPlaceholder() {
        if (this.selectedAgencyPills.length === 0) {
            return 'Select agencies first...';
        }
        return 'Select members...';
    }

    get isProducerDisabled() {
        return this.isViewMode || this.selectedAgencyPills.length === 0;
    }

    get producerHelpText() {
        if (this.selectedAgencyPills.length === 0) {
            return 'Select agencies first to choose specific members.';
        }
        return 'Leave empty to apply to all members of selected agencies.';
    }

    get automationTypeOptions() {
        return [
            { label: 'Custom', value: 'Custom' },
            { label: 'Library', value: 'Library' },
            { label: 'System Automation', value: 'System Automation' }
        ];
    }

    get userFilterCriteria() {
        return {
            criteria: [
                {
                    fieldPath: 'IsActive',
                    operator: 'eq',
                    value: true
                }
            ]
        };
    }

    // Show owner field for:
    // - Admins (always)
    // - Agency managers/owners (users who can select agency roles), both when creating and editing
    // Regular users should not see the owner/members targeting controls.
    get showOwnerField() {
        return this.isSystemAdministrator || this.canSelectAgencies;
    }

    // Disable owner field:
    // - In view mode: always disabled
    // - For admins: disabled for Standard (or any non-Custom) automation types
    // - For non-admins: disabled while editing
    get isOwnerFieldDisabled() {
        if (this.isViewMode) {
            return true;
        }
        const typeValue = (this.automationType || '').toLowerCase();

        if (this.isSystemAdministrator) {
            // Only allow editing when explicitly Custom
            return typeValue !== 'custom';
        }

        // Non-admins cannot change owner when editing
        return this.isEditing;
    }

    // Show error toast
    showError(message) {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error'
        }));
    }

    resetComboboxValue(dataId) {
        requestAnimationFrame(() => {
            const combo = this.template.querySelector(`lightning-combobox[data-id="${dataId}"]`);
            if (combo) {
                combo.value = undefined;
            }
        });
    }
}

