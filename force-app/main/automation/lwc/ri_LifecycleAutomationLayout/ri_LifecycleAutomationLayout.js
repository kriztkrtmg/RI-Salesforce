import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import userId from '@salesforce/user/Id';

// User-specific operations
import getAutomationsForUser from '@salesforce/apex/RI_CommAutoUserActivationController.getAutomationsForUser';
import toggleUserAutomation from '@salesforce/apex/RI_CommAutoUserActivationController.toggleUserAutomation';
import getAutomationSubscribers from '@salesforce/apex/RI_CommAutoUserActivationController.getAutomationSubscribers';
import getSubscriptionCounts from '@salesforce/apex/RI_CommAutoUserActivationController.getSubscriptionCounts';
import startAutomation from '@salesforce/apex/RI_CommAutomationLifecycleController.startAutomation';
import stopAutomation from '@salesforce/apex/RI_CommAutomationLifecycleController.stopAutomation';
import deleteAutomation from '@salesforce/apex/RI_CommAutomationLifecycleController.deleteAutomation';
import getAutomationRecordCountsForSection from '@salesforce/apex/RI_CommAutomationDashboardController.getAutomationRecordCountsForSection';
import getAutomationLogs from '@salesforce/apex/RI_CommAutomationLogController.getAutomationLogs';
import getAutomationRunCounts from '@salesforce/apex/RI_CommAutomationLogController.getAutomationRunCounts';

// SMS template operations
import getSMSTemplatePreview from '@salesforce/apex/RI_CommAutomationSMSTemplateHelper.getSMSTemplatePreview';
import getSMSTemplateById from '@salesforce/apex/RI_CommAutomationSMSTemplateHelper.getSMSTemplateById';

// Lifecycle anchor-date / auto-filter mapping (admin-configurable in Lifecycle_Stage_Mapping__c)
import { hydrateLifecycleFilters, getLifecycleAutoFilter } from 'c/lifecycleAutoFilter';

export default class RiLifecycleAutomationLayout extends LightningElement {
    @api recordId;
    
    @track allAutomations = [];
    @track filteredAutomations = [];
    // Flips to true once the c/lifecycleAutoFilter cache hydrates from
    // Lifecycle_Stage_Mapping__c. Read by the currentAnchorDateLabel /
    // currentDirectionLabel getters so they re-render after async load.
    @track _filtersHydrated = false;
    @track selectedCategory = 'Sales';
    @track selectedPeriod = null;
    @track selectedSubMenu = null;
    @track selectedFilter = 'all';
    @track allEnabled = true;
    @track isLoadingAutomations = false;
    @track loadingAutomationId = null;
    @track isStoppingAll = false;
    @track searchQuery = '';
    currentUserId = userId;
    @track isLoadingCounts = false;
    @track showNewAutomationDropdown = false;

    // Modal state
    @track showAddAutomationModal = false;
    @track isEditing = false;
    @track isViewMode = false;
    @track editingAutomationId = null;
    @track defaultCommunicationType = '';
    
    // Records modal state
    @track showRecordsModal = false;
    @track recordsModalAutomationId = null;
    @track recordsModalAutomationName = '';
    @track targetObject = '';

    // Subscribers modal state
    @track showSubscribersModal = false;
    @track subscriberModalAutomationId = null;
    @track subscriberModalAutomationName = '';
    @track subscriberList = [];
    @track isLoadingSubscribers = false;

    // Log history modal state
    @track showLogHistoryModal = false;
    @track logHistoryModalAutomationId = null;
    @track logHistoryModalAutomationName = '';
    @track logHistoryEntries = [];
    @track isLoadingLogs = false;

    // Audit log modal state (configuration change history)
    @track showAuditLogModal = false;
    @track auditLogAutomationId = null;
    @track auditLogAutomationName = '';
    
    // Preview modal state
    @track showPreviewModal = false;
    @track selectedAutomation = null;
    @track selectedChannel = null;

    // Questions manager state
    @track showQuestionManagerModal = false;

    // Automation drawer state
    @track showAutomationDrawer = false;
    @track drawerCommunicationType = '';

    // Drawer template builder state
    @track showDrawerEmailTemplateBuilder = false;
    @track showDrawerSmsTemplateBuilder = false;
    @track drawerEmailRecipientType = 'Primary Contact';
    @track drawerSmsRecipientType = '';
    @track drawerTargetObjectType = 'VRNA__Policy__c';
    @track drawerTemplateLifecycleStage = '';
    // When the drawer fires `editemailtemplate`, we forward the templateId to the
    // modal which passes it down to ri_EmailTemplateBuilder for edit-mode loading.
    @track drawerEmailEditingTemplateId = '';
    // Same pattern for the SMS template builder.
    @track drawerSmsEditingTemplateId = '';
    
    // Action confirmation modal state
    @track showActionConfirmModal = false;
    @track actionConfirmTitle = '';
    @track actionConfirmSubtitle = '';
    @track actionConfirmIconName = 'utility:block_visitor';
    @track actionConfirmAffectedCount = '0';
    @track actionConfirmScheduleMessage = '';
    @track actionConfirmType = '—';
    @track actionConfirmLifecycle = '—';
    @track actionConfirmTarget = '—';
    @track actionConfirmCtaLabel = 'Yes, Confirm';
    @track actionConfirmIsDeactivate = true;
    _actionConfirmResolver = null;

    isAdmin = false;
    isAgencyManager = false;

    _lifecycleHierarchy = {
        Sales: {
            periods: {
                Prospecting: ['Pre-Qualification', 'Quoting', 'Pending']
            }
        },
        'New Business': {
            periods: {
                Onboarding: ['New Customer', 'Existing Customer']
            }
        },
        Retention: {
            periods: {
                Expiring: ['Personal', 'Commercial', 'Life and Health']
            }
        },
        Renewed: {
            periods: {
                'Renewal Onboarding': ['Personal', 'Commercial', 'Life and Health']
            }
        },
        Service: {
            periods: {
                Cancellation: ['Personal', 'Commercial', 'Life and Health'],
                'Pending Cancellation': ['Personal', 'Commercial', 'Life and Health'],
                'Carrier Non-Renewals': ['Personal', 'Commercial', 'Life and Health']
            }
        },
        // Events (Birthdays, Holidays) hidden in Phase 1 — execution path doesn't yet support
        // running automations against Contact / Holiday objects. Restore when Phase 2 wires those up.
        // The corresponding Lifecycle_Stage_Mapping__c rows remain seeded (Events|Birthdays for
        // Contact, etc.) so admins can still inspect them in the data layer.
        // Events: {
        //     periods: {
        //         Birthdays: [],
        //         Holidays: ['Custom Holiday', 'Labor Day', 'Christmas Day']
        //     }
        // }
    };

    get lifecycleStages() {
        const stages = [];
        for (const [lifecycleValue, config] of Object.entries(this._lifecycleHierarchy)) {
            const isExpanded = this.selectedCategory === lifecycleValue;

            const periods = [];
            if (config.periods) {
                for (const [periodValue, subMenuValues] of Object.entries(config.periods)) {
                    const isPeriodExpanded = isExpanded && this.selectedPeriod === periodValue;
                    const isPeriodSelected = this.selectedPeriod === periodValue && this.selectedCategory === lifecycleValue;

                    const subMenus = (subMenuValues || []).map(sm => ({
                        label: sm,
                        value: sm,
                        itemClass:
                            this.selectedSubMenu === sm && isPeriodSelected
                                ? 'tree-submenu tree-submenu--selected'
                                : 'tree-submenu'
                    }));

                    let periodClass = 'tree-period';
                    if (isPeriodExpanded) {
                        periodClass = 'tree-period tree-period--expanded';
                    } else if (isPeriodSelected && !this.selectedSubMenu) {
                        periodClass = 'tree-period tree-period--selected';
                    }

                    periods.push({
                        label: periodValue,
                        value: periodValue,
                        isExpanded: isPeriodExpanded,
                        hasSubMenus: subMenus.length > 0,
                        subMenus: subMenus,
                        itemClass: periodClass,
                        chevronClass: isPeriodExpanded ? 'tree-chevron tree-chevron--expanded' : 'tree-chevron'
                    });
                }
            }

            stages.push({
                label: lifecycleValue,
                value: lifecycleValue,
                isExpanded: isExpanded,
                periods: periods,
                hasPeriods: periods.length > 0,
                isSales: lifecycleValue === 'Sales',
                isNewBusiness: lifecycleValue === 'New Business',
                isRetention: lifecycleValue === 'Retention',
                isRenewed: lifecycleValue === 'Renewed',
                isService: lifecycleValue === 'Service',
                isEvents: lifecycleValue === 'Events',
                itemClass: isExpanded ? 'tree-item tree-item--expanded' : 'tree-item',
                chevronClass: isExpanded ? 'tree-chevron tree-chevron--expanded' : 'tree-chevron'
            });
        }
        return stages;
    }

    get isSalesCategory() {
        return this.selectedCategory === 'Sales';
    }
    get isNewBusinessCategory() {
        return this.selectedCategory === 'New Business';
    }
    get isRetentionCategory() {
        return this.selectedCategory === 'Retention';
    }
    get isRenewedCategory() {
        return this.selectedCategory === 'Renewed';
    }
    get isServiceCategory() {
        return this.selectedCategory === 'Service';
    }
    get isEventsCategory() {
        return this.selectedCategory === 'Events';
    }

    get displayTitle() {
        return this.selectedSubMenu || this.selectedPeriod || this.selectedCategory || '';
    }

    get hasCurrentAutomations() {
        return this.currentAutomations && this.currentAutomations.length > 0;
    }

    /**
     * Automations in current view with sequence labels and lifecycle list CSS classes for the timeline UI.
     */
    get sequencedAutomations() {
        const list = this.currentAutomations;
        if (!list || list.length === 0) {
            return [];
        }
        return list.map(a => ({
            ...a,
            // Day pill reflects the automation's per-record biz-days offset from the
            // lifecycle anchor (`D1`, `D5`, `D10`). Null Biz_Days_From_Anchor__c → null
            // label → template hides the pill entirely.
            daySequenceLabel: (a.Biz_Days_From_Anchor__c !== null && a.Biz_Days_From_Anchor__c !== undefined)
                ? `D${a.Biz_Days_From_Anchor__c}`
                : null,
            lifecycleListClass: `lifecycle-list lifecycle-list--${a.lifecycleAccent || 'default'}`,
            lifecycleIconClass: `lifecycle-card-icon lifecycle-card-icon--${a.lifecycleAccent || 'default'}`,
            lifecycleChannelIcon: this.resolveLifecycleChannelIcon(a),
            periodFilterLabel: a.Period__c || 'All periods',
            subMenuFilterLabel: a.Sub_Menu__c || 'All types',
            viewedStatDisplay: this.formatLifecycleStatViewed(a),
            respondedStatDisplay: this.formatLifecycleStatResponded(a),
            nextTargetRecordsDisplay: this.formatLifecycleTargetRecords(a),
            totalRunDisplay: this.formatLifecycleRunCount(a),
            totalSuccessDisplay: this.formatLifecycleSuccessCount(a),
            totalFailedDisplay: this.formatLifecycleFailedCount(a)
        }));
    }

    resolveLifecycleChannelIcon(automation) {
        if (automation.hasSMS) {
            return 'utility:sms';
        }
        if (automation.hasEmail) {
            return 'utility:email';
        }
        if (automation.hasTask) {
            return 'utility:task';
        }
        return 'utility:automate';
    }

    formatLifecycleStatViewed(automation) {
        if (!automation.Is_Active__c) {
            return '—';
        }
        if (automation.disableRecordList) {
            return '—';
        }
        if (!automation.recordCountLoaded) {
            return '—';
        }
        return automation.recordCount != null ? String(automation.recordCount) : '—';
    }

    formatLifecycleStatResponded(automation) {
        if (!automation.showSubscriptionPill) {
            return '—';
        }
        return automation.subscriptionCount != null ? String(automation.subscriptionCount) : '—';
    }

    formatLifecycleTargetRecords(automation) {
        if (!automation.recordCountLoaded) {
            return '—';
        }
        return automation.recordCount != null ? String(automation.recordCount) : '0';
    }

    formatLifecycleRunCount(automation) {
        if (!automation.runCountLoaded) {
            return '—';
        }
        return automation.runCount != null ? String(automation.runCount) : '0';
    }

    formatLifecycleSuccessCount(automation) {
        if (!automation.logSummaryLoaded) {
            return '—';
        }
        return automation.successCount != null ? String(automation.successCount) : '0';
    }

    formatLifecycleFailedCount(automation) {
        if (!automation.logSummaryLoaded) {
            return '—';
        }
        return automation.failedCount != null ? String(automation.failedCount) : '0';
    }

    // Get automations for current selected category with filters applied
    get currentAutomations() {
        let automations = this.allAutomations.filter(automation => 
            automation.Lifecycle_Stage__c === this.selectedCategory
        );

        if (this.selectedPeriod) {
            automations = automations.filter(a => a.Period__c === this.selectedPeriod);
        }
        if (this.selectedSubMenu) {
            automations = automations.filter(a => a.Sub_Menu__c === this.selectedSubMenu);
        }

        // Apply filter
        if (this.selectedFilter === 'active') {
            automations = automations.filter(a => a.Is_Active__c === true);
        } else if (this.selectedFilter === 'inactive') {
            automations = automations.filter(a => a.Is_Active__c === false);
        } else if (this.selectedFilter === 'my-automations') {
            automations = automations.filter(a => a.OwnerId === this.currentUserId);
        } else if (this.selectedFilter === 'custom') {
            automations = automations.filter(a => (a.Type__c == null || a.Type__c === 'Custom'));
        } else if (this.selectedFilter === 'library') {
            automations = automations.filter(a => a.Type__c === 'Library');
        } else if (this.selectedFilter === 'standard') {
            automations = automations.filter(a => a.Type__c === 'System Automation');
        } else if (this.selectedFilter === 'triggering-today') {
            const today = new Date().toISOString().split('T')[0];
            automations = automations.filter(a => {
                if (a.Is_Active__c === true && a.Next_Execution_Time__c) {
                    const nextExecutionDate = a.Next_Execution_Time__c.split('T')[0];
                    return nextExecutionDate === today;
                }
                return false;
            });
        }

        // Apply search query (case-insensitive) against Name and Owner.Name
        const query = (this.searchQuery || '').trim().toLowerCase();
        if (query) {
            automations = automations.filter(a => {
                const name = (a.Name || '').toLowerCase();
                const ownerName = (a.Owner && a.Owner.Name ? a.Owner.Name.toLowerCase() : '');
                return name.includes(query) || ownerName.includes(query);
            });
        }

        // Sort so that:
        // 1) Active automations appear before inactive ones.
        // 2) Within each group, automations triggering sooner (Next_Execution_Time__c)
        //    appear first (today and upcoming dates in ascending order).
        automations.sort((a, b) => {
            const activeA = a.Is_Active__c === true ? 1 : 0;
            const activeB = b.Is_Active__c === true ? 1 : 0;

            // Active first
            if (activeA !== activeB) {
                return activeB - activeA;
            }

            // Then by next execution time (earliest first). Ones without a next execution
            // are treated as far in the future so they appear last within their group.
            const tsA = a.Next_Execution_Time__c
                ? new Date(a.Next_Execution_Time__c).getTime()
                : Number.MAX_SAFE_INTEGER;
            const tsB = b.Next_Execution_Time__c
                ? new Date(b.Next_Execution_Time__c).getTime()
                : Number.MAX_SAFE_INTEGER;

            return tsA - tsB;
        });

        return automations;
    }


    // Filter getters
    get selectedFilterLabel() {
        return this.buildFilterLabel(this.selectedFilter);
    }

    get allFilterLabel() {
        return this.buildFilterLabel('all');
    }

    get myAutomationsFilterLabel() {
        return this.buildFilterLabel('my-automations');
    }

    get customFilterLabel() {
        return this.buildFilterLabel('custom');
    }

    get standardFilterLabel() {
        return this.buildFilterLabel('standard');
    }

    get libraryFilterLabel() {
        return this.buildFilterLabel('library');
    }

    get triggeringTodayFilterLabel() {
        return this.buildFilterLabel('triggering-today');
    }

    get activeFilterLabel() {
        return this.buildFilterLabel('active');
    }

    get inactiveFilterLabel() {
        return this.buildFilterLabel('inactive');
    }

    get canViewHistory() {
        return this.isAdmin || this.isAgencyManager;
    }

    buildFilterLabel(filterKey) {
        const filterLabels = {
            'all': 'All',
            'my-automations': 'My Automations',
            'custom': 'Custom',
            'library': 'Library',
            'standard': 'System Automations',
            'triggering-today': 'Triggering Today',
            'active': 'Active',
            'inactive': 'Inactive'
        };

        const baseLabel = filterLabels[filterKey] || 'All';
        const count = this.getFilterCount(filterKey);

        // Always show count in parentheses for consistency
        return `${baseLabel} (${count})`;
    }

    getFilterCount(filterKey) {
        let automations = this.allAutomations.filter(
            a => a.Lifecycle_Stage__c === this.selectedCategory
        );

        if (this.selectedPeriod) {
            automations = automations.filter(a => a.Period__c === this.selectedPeriod);
        }
        if (this.selectedSubMenu) {
            automations = automations.filter(a => a.Sub_Menu__c === this.selectedSubMenu);
        }

        if (filterKey === 'active') {
            automations = automations.filter(a => a.Is_Active__c === true);
        } else if (filterKey === 'inactive') {
            automations = automations.filter(a => a.Is_Active__c === false);
        } else if (filterKey === 'my-automations') {
            automations = automations.filter(a => a.OwnerId === this.currentUserId);
        } else if (filterKey === 'custom') {
            automations = automations.filter(
                a =>
                    a.Type__c == null ||
                    a.Type__c === 'Custom'
            );
        } else if (filterKey === 'library') {
            automations = automations.filter(a => a.Type__c === 'Library');
        } else if (filterKey === 'standard') {
            automations = automations.filter(a => a.Type__c === 'System Automation');
        } else if (filterKey === 'triggering-today') {
            const today = new Date().toISOString().split('T')[0];
            automations = automations.filter(a => {
                if (a.Is_Active__c === true && a.Next_Execution_Time__c) {
                    const nextExecutionDate = a.Next_Execution_Time__c.split('T')[0];
                    return nextExecutionDate === today;
                }
                return false;
            });
        }

        return automations.length;
    }

    get isAllFilter() {
        return this.selectedFilter === 'all';
    }

    get isMyAutomationsFilter() {
        return this.selectedFilter === 'my-automations';
    }

    get isCustomFilter() {
        return this.selectedFilter === 'custom';
    }

    get isLibraryFilter() {
        return this.selectedFilter === 'library';
    }

    get isStandardFilter() {
        return this.selectedFilter === 'standard';
    }

    get isTodayFilter() {
        return this.selectedFilter === 'triggering-today';
    }

    get isActiveFilter() {
        return this.selectedFilter === 'active';
    }

    get isInactiveFilter() {
        return this.selectedFilter === 'inactive';
    }

    async connectedCallback() {
        // Hydrate the lifecycle anchor-date / filter cache up front so the
        // currentAnchorDateLabel and currentDirectionLabel getters resolve to
        // real values rather than the legacy "Added Date" fallback.
        try {
            await hydrateLifecycleFilters();
            this._filtersHydrated = true;
        } catch (error) {
            // Non-fatal — getters will fall back to "Added Date" / empty.
            // eslint-disable-next-line no-console
            console.error('[ri_LifecycleAutomationLayout] Failed to hydrate lifecycle filters', error);
        }
        await this.loadAllAutomations();
        // After initial load, populate counts for the default lifecycle category
        await this.loadCountsForCurrentLifecycle();
    }

    /**
     * Resolves the active anchor-date mapping for the user's current Lifecycle/Period/Sub-Menu
     * selection on Policy. Returns null until hydration completes or when no row matches.
     */
    _resolveCurrentMapping() {
        if (!this._filtersHydrated) {
            return null;
        }
        return getLifecycleAutoFilter(
            this.selectedCategory,
            this.selectedPeriod,
            this.selectedSubMenu,
            'VRNA__Policy__c'
        );
    }

    /**
     * Anchor-date label shown in the dashboard header (e.g. "Effective Date",
     * "Expiration Date", "Cancellation Notice Date"). Falls back to "Added Date"
     * for unmapped selections so existing UX is preserved.
     */
    get currentAnchorDateLabel() {
        const mapping = this._resolveCurrentMapping();
        return mapping && mapping.anchorDateLabel ? mapping.anchorDateLabel : 'Added Date';
    }

    /**
     * Anchor-date label prefixed with the Direction (e.g. "BEFORE Expiration Date",
     * "FROM Effective Date"). Falls back to plain anchor label when no mapping exists.
     */
    get currentDirectionLabel() {
        const mapping = this._resolveCurrentMapping();
        return mapping && mapping.directionLabel ? mapping.directionLabel : this.currentAnchorDateLabel;
    }

    /**
     * Lower-cased direction preposition used in inline sentences like
     * "Add automations that will trigger {from|before} the Expiration Date."
     * (e.g. Retention/Expiring) it should read "trigger before".
     */
    get currentDirectionPreposition() {
        const mapping = this._resolveCurrentMapping();
        if (mapping && mapping.direction === 'BEFORE') {
            return 'before';
        }
        return 'from';
    }

    async loadAllAutomations() {
        this.isLoadingAutomations = true;
        
        try {
            const result = await getAutomationsForUser();
            this.allAutomations = Array.isArray(result) ? result : [];
            this.isAdmin = this.allAutomations.some(wrapper => wrapper?.isAdmin);
            this.isAgencyManager = this.allAutomations.some(wrapper => wrapper?.isAgencyManager);
            
            // Add computed properties to each automation
            this.allAutomations = this.allAutomations.map(wrapper => {
                const automation = wrapper.automation;
                const channels = this.extractChannels(automation);
                const scheduleFrequencyLabel = this.normalizeLabel(automation.Schedule_Frequency__c);
                const scheduleFrequencyIcon = automation.Schedule_Frequency__c === 'Daily'
                    ? 'utility:real_time'
                    : 'utility:clock';
                const automationTypeLabel = this.normalizeLabel(automation.Type__c || 'Custom');
                const automationTypeIcon = this.getAutomationTypeIcon(automation.Type__c);
                const isOwner = automation.OwnerId === this.currentUserId;
                const isAutomationActive = automation.Is_Active__c;
                const isUserActivated = wrapper.isUserActivated;
                const isSystemAutomation = automation.Type__c === 'System Automation';

                // Determine which datetime and label to show in the UI:
                // 1) If Next_Execution_Time__c exists, show "Next Execution"
                // 2) Else, for Once automations, show "Last Execution" using Last_Execution_Time__c (or Execution_Time__c as fallback)
                // 3) Else, fall back to Execution_Time__c with "Next Execution" (if present)
                let scheduleLabel = 'Next Execution';
                let scheduleSource = automation.Next_Execution_Time__c;

                if (!scheduleSource) {
                    if (automation.Schedule_Frequency__c === 'Once') {
                        scheduleLabel = 'Last Execution';
                        scheduleSource = automation.Last_Execution_Time__c || automation.Execution_Time__c;
                    } else {
                        scheduleLabel = 'Next Execution';
                        scheduleSource = automation.Execution_Time__c;
                    }
                }

                // Determine status icon based on global active flag and schedule
                // - Active (any frequency): generic send icon
                // - Inactive & Once & no Next_Execution_Time__c: success (completed)
                // - Inactive & Daily: pause
                // - Other inactive: pause (fallback)
                let statusIconName = 'utility:send';
                let statusIconCssClass = 'card-icon';

                if (!isAutomationActive) {
                    statusIconCssClass = 'card-icon inactive';
                    const freq = automation.Schedule_Frequency__c;
                    if (freq === 'Once' && !automation.Next_Execution_Time__c) {
                        statusIconName = 'utility:success';
                    } else if (freq === 'Daily') {
                        statusIconName = 'utility:pause';
                    } else {
                        statusIconName = 'utility:pause';
                    }
                }
                
                // For System Automations, show automation's active state to everyone.
                // For Custom/Library automations:
                // - Admins and owners see the automation's active state.
                // - Non-owners see active = (automation is active AND user is subscribed).
                const displayActiveState = isSystemAutomation
                    ? isAutomationActive
                    : (this.isAdmin
                        ? isAutomationActive
                        : (isOwner ? isAutomationActive : (isAutomationActive && isUserActivated)));
                
                const disableEdit = !this.canEditAutomation(automation);
                const disableDelete = !this.canDeleteAutomation(automation);
                const disableClone = !this.canCloneAutomation(automation);
                const disableRecordList = !this.canViewRecordList(automation);
                const disableToggle = this.shouldDisableToggle(automation);
                const toggleTooltip = this.getToggleTooltip(automation, disableToggle, isOwner);
                // subscriptionCount will be loaded lazily when the subscriber pill is opened
                const showSubscriptionPill = wrapper.showSubscriptionPill === true;

                const scheduleLabelShort =
                    scheduleLabel === 'Last Execution' ? 'Last' : 'Next';

                const formattedNextExecution = this.formatDateTime(scheduleSource);

                let lifecycleAccent = 'default';
                if (channels.includes('SMS')) {
                    lifecycleAccent = 'sms';
                } else if (channels.includes('Email')) {
                    lifecycleAccent = 'email';
                } else if (channels.includes('Task')) {
                    lifecycleAccent = 'task';
                }

                const timingBadgeText = formattedNextExecution
                    ? `${scheduleLabelShort}: ${formattedNextExecution}`
                    : 'Not scheduled';

                return {
                    ...automation,
                    userActivationId: wrapper.userActivationId,
                    isUserActivated,
                    isAutomationActive,
                    Is_Active__c: displayActiveState,
                    channels: channels,
                    hasEmail: channels.includes('Email'),
                    hasSMS: channels.includes('SMS'),
                    hasTask: channels.includes('Task'),
                    targetObjectLabel: this.getTargetObjectLabel(automation.Target_Object__c),
                    formattedNextExecution,
                    scheduleLabel,
                    scheduleLabelShort,
                    scheduleFrequencyLabel,
                    scheduleFrequencyIcon,
                    automationTypeLabel,
                    automationTypeIcon,
                    statusIconName,
                    statusIconCssClass,
                    disableEdit,
                    disableDelete,
                    disableClone,
                    disableRecordList,
                    disableToggle,
                    toggleTooltip,
                    // subscriptionCount and recordCount are loaded lazily on demand
                    subscriptionCount: null,
                    showSubscriptionPill,
                    recordCount: '-',
                    recordCountLoaded: false,
                    // history (run) counts are loaded lazily per lifecycle slice
                    runCount: 0,
                    runCountLoaded: false,
                    successCount: 0,
                    failedCount: 0,
                    logSummaryLoaded: false,
                    lifecycleAccent,
                    timingBadgeText
                };
            });

            // For non-admin users, hide inactive automations they do NOT own.
            // This ensures that when an agency manager (or admin) deactivates an automation,
            // it no longer appears in the members' lifecycle view unless they are the owner.
            if (!this.isAdmin) {
                this.allAutomations = this.allAutomations.filter(a =>
                    a.isAutomationActive || a.OwnerId === this.currentUserId
                );
            }
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load automations', 'error');
            this.allAutomations = [];
        } finally {
            this.isLoadingAutomations = false;
        }
    }

        /**
         * @description Loads record counts and, when applicable, subscriber counts for automations in
         *              the currently selected lifecycle and target object. This is invoked when a
         *              lifecycle tab is clicked so that we only query counts for visible automations.
         */
    async loadCountsForCurrentLifecycle() {
        this.isLoadingCounts = true;
        try {
            let scopedAutomations = this.allAutomations.filter(
                a => a.Lifecycle_Stage__c === this.selectedCategory
            );

            if (this.selectedPeriod) {
                scopedAutomations = scopedAutomations.filter(
                    a => a.Period__c === this.selectedPeriod
                );
            }
            if (this.selectedSubMenu) {
                scopedAutomations = scopedAutomations.filter(
                    a => a.Sub_Menu__c === this.selectedSubMenu
                );
            }

            // Record counts for all scoped automations (used by Next target records metric)
            const scopedAutomationIds = scopedAutomations.map(a => a.Id);

            scopedAutomations.forEach(a => {
                a.recordCountLoaded = false;
            });

            if (scopedAutomationIds.length > 0) {
                // Record counts (per automation) for this lifecycle section
                const recordCounts = await getAutomationRecordCountsForSection({ automationIds: scopedAutomationIds });
                if (Array.isArray(recordCounts)) {
                    recordCounts.forEach(countWrapper => {
                        this.updateAutomationRecordCount(
                            countWrapper.automationId,
                            countWrapper.recordCount,
                            true
                        );
                    });
                }

                // Subscriber counts are needed wherever a subscription pill is visible:
                // - Admins for admin-owned Custom automations
                // - Agency managers for their own Custom automations
                const activeScopedAutomations = scopedAutomations.filter(a => a.Is_Active__c === true);
                const activeAutomationIds = activeScopedAutomations.map(a => a.Id);
                const anyPills = activeScopedAutomations.some(a => a.showSubscriptionPill);
                if (anyPills) {
                    const subscriptionCounts = await getSubscriptionCounts({ automationIds: activeAutomationIds });
                    if (subscriptionCounts) {
                        activeScopedAutomations.forEach(a => {
                            if (a.showSubscriptionPill) {
                                const count = subscriptionCounts[a.Id] != null ? subscriptionCounts[a.Id] : 0;
                                a.subscriptionCount = count;
                            }
                        });
                    }
                }
            }

            // Load history run counts for ALL scoped automations (active + inactive)
            const runAutomationIds = scopedAutomations.map(a => a.Id);
            if (runAutomationIds.length > 0) {
                scopedAutomations.forEach(a => {
                    a.runCountLoaded = false;
                });

                const runCounts = await getAutomationRunCounts({ automationIds: runAutomationIds });
                if (runCounts) {
                    Object.keys(runCounts).forEach(id => {
                        const count = runCounts[id];
                        this.updateAutomationRunCount(id, count, true);
                    });
                }

                // Load success/failed totals from existing log-history endpoint
                scopedAutomations.forEach(a => {
                    a.logSummaryLoaded = false;
                });
                const summaryResults = await Promise.all(
                    runAutomationIds.map((automationId) =>
                        getAutomationLogs({ automationId, maxRecords: 500 })
                            .then((logs) => ({ automationId, logs: Array.isArray(logs) ? logs : [] }))
                            .catch(() => ({ automationId, logs: [] }))
                    )
                );
                summaryResults.forEach(({ automationId, logs }) => {
                    let successCount = 0;
                    let failedCount = 0;
                    logs.forEach((entry) => {
                        const normalized = (entry.status || '').toLowerCase();
                        if (normalized === 'success') {
                            successCount++;
                        } else {
                            failedCount++;
                        }
                    });
                    this.updateAutomationLogSummary(automationId, successCount, failedCount, true);
                });
            }
        } catch (error) {
            console.error('Error loading counts for lifecycle section:', error);
        } finally {
            let scopedAutomations = this.allAutomations.filter(
                a => a.Lifecycle_Stage__c === this.selectedCategory
            );
            if (this.selectedPeriod) {
                scopedAutomations = scopedAutomations.filter(
                    a => a.Period__c === this.selectedPeriod
                );
            }
            if (this.selectedSubMenu) {
                scopedAutomations = scopedAutomations.filter(
                    a => a.Sub_Menu__c === this.selectedSubMenu
                );
            }
            scopedAutomations.forEach(a => {
                if (!a.recordCountLoaded) {
                    a.recordCount = a.recordCount ?? '-';
                    a.recordCountLoaded = true;
                }
                if (!a.runCountLoaded) {
                    a.runCount = a.runCount ?? 0;
                    a.runCountLoaded = true;
                }
                if (!a.logSummaryLoaded) {
                    a.successCount = a.successCount ?? 0;
                    a.failedCount = a.failedCount ?? 0;
                    a.logSummaryLoaded = true;
                }
            });

            this.isLoadingCounts = false;
        }
    }

    updateAutomationRecordCount(automationId, recordCount, recordCountLoaded = true) {
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (automation) {
            automation.recordCount = recordCount;
            automation.recordCountLoaded = recordCountLoaded;
        }
    }

    updateAutomationRunCount(automationId, runCount, runCountLoaded = true) {
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (automation) {
            automation.runCount = runCount;
            automation.runCountLoaded = runCountLoaded;
        }
    }

    updateAutomationLogSummary(
        automationId,
        successCount,
        failedCount,
        logSummaryLoaded = true
    ) {
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (automation) {
            automation.successCount = successCount;
            automation.failedCount = failedCount;
            automation.logSummaryLoaded = logSummaryLoaded;
        }
    }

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

    getTargetObjectLabel(targetObjectValue) {
        const objectMap = {
            'VRNA__Policy__c': 'Policy',
            'Account': 'Account',
            'VRNA__Change_Request_Endorsement__c': 'Policy Change'
        };
        return objectMap[targetObjectValue] || targetObjectValue;
    }

    normalizeLabel(value) {
        if (!value) {
            return '';
        }

        const label = value.replace(/_/g, ' ').toLowerCase();
        return label.replace(/\b\w/g, char => char.toUpperCase());
    }

    /**
     * @description Returns the appropriate icon name for a given automation type.
     * - System/Standard automations: shield icon
     * - Custom automations (or null type): component customization icon
     * - Library automations: record collection icon
     * - Fallback: generic button choice icon
     */
    getAutomationTypeIcon(typeValue) {
        if (!typeValue || typeValue === 'Custom') {
            return 'utility:component_customization';
        }

        if (typeValue === 'System Automation' || typeValue === 'Standard') {
            return 'utility:shield';
        }

        if (typeValue === 'Library') {
            return 'utility:record_collection';
        }

        return 'utility:button_choice';
    }

    canEditAutomation(automation) {
        // Admin can edit all automations
        if (this.isAdmin) {
            return true;
        }
        // Non-admins cannot edit System Automations
        if (automation.Type__c === 'System Automation') {
            return false;
        }
        // Owners can only edit their own automations
        const isOwner = automation.OwnerId === this.currentUserId;
        return isOwner;
    }

    canDeleteAutomation(automation) {
        // Admin can delete all automations
        if (this.isAdmin) {
            return true;
        }
        // Non-admins cannot delete System Automations
        if (automation.Type__c === 'System Automation') {
            return false;
        }
        // Owners can only delete their own automations
        const isOwner = automation.OwnerId === this.currentUserId;
        return isOwner;
    }

    canCloneAutomation(automation) {
        // Admin can clone all automations
        if (this.isAdmin) {
            return true;
        }
        // Non-admin users (standard + agency roles) can clone any visible automation.
        return true;
    }

    canViewRecordList(automation) {
        // All users can view the record list
        return true;
    }

    shouldDisableToggle(automation) {
        if (this.isAdmin) {
            return false;
        }
        
        // For System Automations, disable toggle for non-admins
        if (automation.Type__c === 'System Automation') {
            return true;
        }

        // For Custom automations (admin-owned or agency-manager-owned), always allow
        // non-admin users (members/producers) to toggle their own subscription state.
        // The toggle controls the viewer's user-activation only and does not change
        // the automation's global active state.
        return false;
    }

    getToggleTooltip(automation, disableToggle, isOwner) {
        if (!disableToggle) {
            return '';
        }

        const isSystemAutomation = automation.Type__c === 'System Automation';
        if (isSystemAutomation && !this.isAdmin) {
            return 'System automation controlled by admin.';
        }

        const owner = automation.Owner || {};
        const ownerProfile = owner.Profile ? owner.Profile.Name : '';
        const ownerName = owner.Name || 'the owner';

        if (!this.isAdmin && ownerProfile === 'System Administrator') {
            return 'Automation controlled by admin.';
        }

        if (!this.isAdmin && !isOwner) {
            return `Automation controlled by ${ownerName}.`;
        }

        return '';
    }

    /**
     * @description Whether the current user can add new automations.
     *              Only admins and agency managers can add automations.
     */
    get canAddAutomation() {
        if (!this.selectedSubMenu) {
            return false;
        }
        return this.isAdmin || this.isAgencyManager || this.allAutomations.length <= 0;
    }

    handleAutomationMenuSelect(event) {
        const action = event.detail.value;
        const automationId = event.currentTarget.dataset.id;

        if (!automationId) {
            return;
        }

        switch (action) {
            case 'view':
                this.handleViewAutomation(automationId);
                break;
            case 'edit':
                this.handleEditAutomation({ currentTarget: { dataset: { id: automationId } } });
                break;
            case 'clone':
                this.handleCloneAutomationQuick(automationId);
                break;
            case 'audit':
                this.handleOpenAuditLog(automationId);
                break;
            case 'delete':
                this.handleDeleteAutomation({ currentTarget: { dataset: { id: automationId } } });
                break;
            default:
                break;
        }
    }

    handleOpenAuditLog(automationId) {
        if (!automationId) {
            return;
        }
        const automation = this.allAutomations.find(a => a.Id === automationId);
        this.auditLogAutomationId = automationId;
        this.auditLogAutomationName = automation ? (automation.Name || '') : '';
        this.showAuditLogModal = true;
    }

    handleCloseAuditLogModal() {
        this.showAuditLogModal = false;
        this.auditLogAutomationId = null;
        this.auditLogAutomationName = '';
    }

    handleViewAutomation(automationId) {
        if (!automationId) {
            return;
        }
        this.showAutomationDrawer = true;
        this.drawerCommunicationType = '';
        setTimeout(() => {
            const drawer = this.template.querySelector('c-ri-_-lifecycle-automation-drawer');
            if (drawer) {
                drawer.loadAutomationForViewing(automationId);
            }
        }, 100);
    }

    async handleEditAutomation(event) {
        const automationId = event.currentTarget.dataset.id;

        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (automation && automation.Is_Active__c) {
            this.showToast(
                'Warning',
                'Please deactivate the automation before editing. Active automations cannot be modified.',
                'warning'
            );
            return;
        }

        this.showAutomationDrawer = true;
        this.drawerCommunicationType = '';
        setTimeout(() => {
            const drawer = this.template.querySelector('c-ri-_-lifecycle-automation-drawer');
            if (drawer) {
                drawer.loadAutomationForEditing(automationId);
            }
        }, 100);
    }

    handleCloneAutomationQuick(automationId) {
        if (!automationId) {
            return;
        }

        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (automation && !this.canCloneAutomation(automation)) {
            return;
        }

        this.showAutomationDrawer = true;
        this.drawerCommunicationType = '';
        setTimeout(() => {
            const drawer = this.template.querySelector('c-ri-_-lifecycle-automation-drawer');
            if (drawer) {
                drawer.loadAutomationForCloning(automationId);
            }
        });
    }

    handleOpenQuestionManager() {
        this.showQuestionManagerModal = true;
    }

    handleCloseQuestionManager() {
        this.showQuestionManagerModal = false;
    }

    handleQuestionManagerSaved() {}

    async handleDeleteAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        
        // Find the automation details
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        // Check if automation is active (only block non-admins)
        if (automation.Is_Active__c && !this.isAdmin) {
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

            // Refresh the automation list and lifecycle counts so pills stop "loading"
            await this.loadAllAutomations();
            await this.loadCountsForCurrentLifecycle();
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to delete automation', 'error');
        } finally {
            this.loadingAutomationId = null;
        }
    }

    showDeleteConfirmation(automation) {
        const typeLabel = (automation.channels && automation.channels.length > 0)
            ? automation.channels.join(' / ')
            : '—';
        const affectedCount = automation.recordCountLoaded ? String(automation.recordCount ?? 0) : '0';
        const scheduleMessage = `Next scheduled execution: ${automation.formattedNextExecution || 'Not scheduled'} will be skipped`;

        return this.openActionConfirmationModal({
            title: `Delete "${automation.Name}"?`,
            subtitle: 'This action cannot be undone',
            affectedCount,
            scheduleMessage,
            type: typeLabel,
            lifecycle: automation.Lifecycle_Stage__c || this.selectedCategory || '—',
            target: automation.targetObjectLabel || this.getTargetObjectLabel(automation.Target_Object__c) || '—',
            ctaLabel: 'Yes, Delete',
            isDeactivate: true,
            iconName: 'utility:delete'
        });
    }

    formatDateTime(dateTimeString) {
        if (!dateTimeString) return null;

        try {
            const date = new Date(dateTimeString);
            if (isNaN(date.getTime())) return null;

            // Lock the dashboard display to America/New_York so every viewer sees the
            // same trigger time regardless of their SF TZ. Hardcode "EST" suffix to
            // match the rest of the platform (legacy modal also stamps EST during EDT).
            const formatter = new Intl.DateTimeFormat('en-US', {
                timeZone: 'America/New_York',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            });

            const parts = formatter.formatToParts(date);
            const hour = parts.find(p => p.type === 'hour').value;
            const minute = parts.find(p => p.type === 'minute').value;
            const dayPeriod = parts.find(p => p.type === 'dayPeriod').value;

            return `${hour}:${minute} ${dayPeriod} EST`;
        } catch (error) {
            console.error('Error formatting date:', error);
            return null;
        }
    }

    handleLifecycleClick(event) {
        const lifecycle = event.currentTarget.dataset.lifecycle;
        if (this.selectedCategory === lifecycle) {
            return;
        }
        // Auto-jump to the first period + first sub-menu under this lifecycle.
        const config = this._lifecycleHierarchy[lifecycle];
        const firstPeriod = config && config.periods ? Object.keys(config.periods)[0] || null : null;
        const subMenus = firstPeriod ? config.periods[firstPeriod] : null;
        const firstSubMenu = subMenus && subMenus.length > 0 ? subMenus[0] : null;

        this.selectedCategory = lifecycle;
        this.selectedPeriod = firstPeriod;
        this.selectedSubMenu = firstSubMenu;
        this.selectedFilter = 'all';
        this.loadCountsForCurrentLifecycle();
    }

    handlePeriodClick(event) {
        event.stopPropagation();
        const period = event.currentTarget.dataset.period;
        if (this.selectedPeriod === period) {
            this.selectedPeriod = null;
            this.selectedSubMenu = null;
        } else {
            this.selectedPeriod = period;
            this.selectedSubMenu = null;
        }
        this.loadCountsForCurrentLifecycle();
    }

    handleSubMenuClick(event) {
        event.stopPropagation();
        const subMenu = event.currentTarget.dataset.submenu;
        this.selectedSubMenu = this.selectedSubMenu === subMenu ? null : subMenu;
        this.loadCountsForCurrentLifecycle();
    }

    handleFilterSelect(event) {
        this.selectedFilter = event.detail.value;
        // Reset page state or other computations if required
    }

    handleSearchChange(event) {
        this.searchQuery = event.target.value;
    }

    handleAddAutomation() {
        // QA #24 deferred: keep legacy Add Automation modal as the primary entry point
        // for the header "New Automation" button + the empty-state CTA until the new
        // drawer is fully verified. The QA team will flip this back when ready.
        // QA #15 (+Add Step) routes through handleAddStepNewAutomation below.
        this.isEditing = false;
        this.editingAutomationId = null;
        this.defaultCommunicationType = 'SMS';
        this.showAddAutomationModal = true;
        this.showNewAutomationDropdown = false;
    }

    handleAddStepNewAutomation() {
        // QA #15: +Add Step (inside a workflow card) opens the new drawer's
        // Email/SMS/Task type-picker dropdown. Kept separate from handleAddAutomation
        // so the QA #24 legacy-modal revert doesn't drag this path back too.
        this.showAddAutomationModal = false;
        this.showNewAutomationDropdown = true;
    }

    handleToggleNewAutomationDropdown() {
        this.showNewAutomationDropdown = !this.showNewAutomationDropdown;
    }

    handleSelectEmailAutomation() {
        this.showNewAutomationDropdown = false;
        this.drawerCommunicationType = 'Email';
        this.showAutomationDrawer = true;
    }

    handleSelectSmsAutomation() {
        this.showNewAutomationDropdown = false;
        this.drawerCommunicationType = 'SMS';
        this.showAutomationDrawer = true;
    }

    handleSelectTaskAutomation() {
        this.showNewAutomationDropdown = false;
        this.drawerCommunicationType = 'Task';
        this.showAutomationDrawer = true;
    }

    handleCloseAutomationDrawer() {
        this.showAutomationDrawer = false;
        this.drawerCommunicationType = '';
    }

    async handleDrawerAutomationCreated(event) {
        const automationId = event?.detail?.automationId;
        this.showAutomationDrawer = false;
        this.drawerCommunicationType = '';

        if (automationId) {
            await this.loadSingleAutomation(automationId);
        } else {
            await this.loadAllAutomations();
        }
        await this.loadCountsForCurrentLifecycle();
    }

    // Drawer template builder handlers
    handleDrawerCreateEmailTemplate(event) {
        const detail = event.detail || {};
        this.drawerEmailRecipientType = detail.recipientType || 'Primary Contact';
        this.drawerTargetObjectType = detail.targetObjectType || 'VRNA__Policy__c';
        this.drawerTemplateLifecycleStage = detail.lifecycleStage || this.selectedCategory || '';
        this.drawerEmailEditingTemplateId = '';
        this.showDrawerEmailTemplateBuilder = true;
    }

    // Opens the same email template builder modal in edit mode. editingTemplateId
    // tells the embedded builder to fetch the existing template's fields and route
    // Save to updateEmailTemplate instead of createEmailTemplate.
    handleDrawerEditEmailTemplate(event) {
        const detail = event.detail || {};
        if (!detail.templateId) return;
        this.drawerEmailRecipientType = detail.recipientType || 'Primary Contact';
        this.drawerTargetObjectType = detail.targetObjectType || 'VRNA__Policy__c';
        this.drawerTemplateLifecycleStage = detail.lifecycleStage || this.selectedCategory || '';
        this.drawerEmailEditingTemplateId = detail.templateId;
        this.showDrawerEmailTemplateBuilder = true;
    }

    handleCloseDrawerEmailTemplateBuilder() {
        this.showDrawerEmailTemplateBuilder = false;
        // Reset editing state so the next "+ Create New Template" click opens the
        // builder in create mode, not stuck in edit mode.
        this.drawerEmailEditingTemplateId = '';
    }

    async handleDrawerEmailTemplateCreated(event) {
        this.showDrawerEmailTemplateBuilder = false;
        this.drawerEmailEditingTemplateId = '';
        const drawer = this.template.querySelector('c-ri-_-lifecycle-automation-drawer');
        if (drawer) {
            await drawer.onEmailTemplateCreated(event.detail?.templateId);
        }
    }

    handleDrawerCreateSmsTemplate(event) {
        const detail = event.detail || {};
        this.drawerSmsRecipientType = detail.recipientType || '';
        this.drawerTargetObjectType = detail.targetObjectType || 'VRNA__Policy__c';
        this.drawerTemplateLifecycleStage = detail.lifecycleStage || this.selectedCategory || '';
        this.drawerSmsEditingTemplateId = '';
        this.showDrawerSmsTemplateBuilder = true;
    }

    // Opens the same SMS template builder modal in edit mode. editingTemplateId
    // tells the embedded builder to fetch the existing template's fields and route
    // Save to updateSmsTemplate instead of createSmsTemplate.
    handleDrawerEditSmsTemplate(event) {
        const detail = event.detail || {};
        if (!detail.templateId) return;
        this.drawerSmsRecipientType = detail.recipientType || '';
        this.drawerTargetObjectType = detail.targetObjectType || 'VRNA__Policy__c';
        this.drawerTemplateLifecycleStage = detail.lifecycleStage || this.selectedCategory || '';
        this.drawerSmsEditingTemplateId = detail.templateId;
        this.showDrawerSmsTemplateBuilder = true;
    }

    handleCloseDrawerSmsTemplateBuilder() {
        this.showDrawerSmsTemplateBuilder = false;
        // Reset editing state so the next "+ Create New Template" click opens the
        // builder in create mode, not stuck in edit mode.
        this.drawerSmsEditingTemplateId = '';
    }

    async handleDrawerSmsTemplateCreated(event) {
        this.showDrawerSmsTemplateBuilder = false;
        this.drawerSmsEditingTemplateId = '';
        const drawer = this.template.querySelector('c-ri-_-lifecycle-automation-drawer');
        if (drawer) {
            await drawer.onSmsTemplateCreated(event.detail);
        }
    }

    handleDropdownBackdropClick() {
        this.showNewAutomationDropdown = false;
    }

    handleCloseAddAutomationModal() {
        this.showAddAutomationModal = false;
        this.isEditing = false;
        this.isViewMode = false;
        this.editingAutomationId = null;
        this.defaultCommunicationType = '';
    }

    async handleAutomationCreated(event) {
        const automationId = event?.detail?.automationId;
        
        if (automationId) {
            await this.loadSingleAutomation(automationId);
        } else {
            await this.loadAllAutomations();
        }
        // After creating or updating an automation, reload counts for the
        // currently selected lifecycle/target slice so pills stop spinning.
        await this.loadCountsForCurrentLifecycle();

        this.isEditing = false;
    }

    async loadSingleAutomation(automationId) {
        try {
            // Reload all automations to get updated user activation status
            await this.loadAllAutomations();
        } catch (error) {
            console.error('Error loading single automation:', error);
            await this.loadAllAutomations();
        }
    }

    async handleRefresh() {
        // Reload automations and then reload counts for the currently selected lifecycle slice
        await this.loadAllAutomations();
        await this.loadCountsForCurrentLifecycle();
        this.showToast('Success', 'Refreshed automation sequence', 'success');
    }

    handleOpenRecordsModal(event) {
        const automationId = event.currentTarget.dataset.id;
        
        // Check if user can view record list for this automation (pill should already be non-clickable, but check as safety)
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (automation && !this.canViewRecordList(automation)) {
            return;
        }
        
        this.recordsModalAutomationId = automationId;
        this.recordsModalAutomationName = event.currentTarget.dataset.name || '';
        this.targetObject = event.currentTarget.dataset.targetObject || '';
        this.showRecordsModal = true;
        // Lazily load the record count for this specific automation
        this.loadSingleAutomationRecordCount(automationId);
    }

    async handleOpenSubscribersModal(event) {
        const automationId = event.currentTarget.dataset.id;
        const automationName = event.currentTarget.dataset.name || '';

        if (!automationId) {
            return;
        }

        this.subscriberModalAutomationId = automationId;
        this.subscriberModalAutomationName = automationName;
        this.showSubscribersModal = true;
        this.isLoadingSubscribers = true;
        this.subscriberList = [];

        try {
            const subscribers = await getAutomationSubscribers({ automationId });
            const list = Array.isArray(subscribers) ? subscribers : [];
            this.subscriberList = list;
            // Lazily update the subscription count on the card for this automation
            const automation = this.allAutomations.find(a => a.Id === automationId);
            if (automation) {
                automation.subscriptionCount = list.length;
            }
        } catch (error) {
            console.error('Error loading automation subscribers:', error);
            this.showToast('Error', error.body?.message || 'Failed to load subscribers', 'error');
        } finally {
            this.isLoadingSubscribers = false;
        }
    }

    handleCloseRecordsModal() {
        this.showRecordsModal = false;
        this.recordsModalAutomationId = null;
        this.recordsModalAutomationName = '';
        this.targetObject = '';
    }

    handleCloseSubscribersModal() {
        this.showSubscribersModal = false;
        this.subscriberModalAutomationId = null;
        this.subscriberModalAutomationName = '';
        this.subscriberList = [];
        this.isLoadingSubscribers = false;
    }

    async handleOpenLogHistoryModal(event) {
        const automationId = event.currentTarget.dataset.id;
        const automationName = event.currentTarget.dataset.name || '';

        if (!automationId || !this.canViewHistory) {
            return;
        }

        this.showLogHistoryModal = true;
        this.logHistoryModalAutomationId = automationId;
        this.logHistoryModalAutomationName = automationName;
        this.isLoadingLogs = true;
        this.logHistoryEntries = [];

        try {
            const logs = await getAutomationLogs({ automationId, maxRecords: 200 });
            this.logHistoryEntries = Array.isArray(logs) ? logs : [];
        } catch (error) {
            // Log to console and show lightweight toast; history is non-critical
            // so we do not block the main UI.
            // eslint-disable-next-line no-console
            console.error('Error loading automation logs', error);
            this.showToast('Error', error.body?.message || 'Failed to load automation history', 'error');
        } finally {
            this.isLoadingLogs = false;
        }
    }

    handleCloseLogHistoryModal() {
        this.showLogHistoryModal = false;
        this.logHistoryModalAutomationId = null;
        this.logHistoryModalAutomationName = '';
        this.logHistoryEntries = [];
        this.isLoadingLogs = false;
    }

    async handleChannelClick(event) {
        event.stopPropagation();
        const automationId = event.currentTarget.dataset.id;
        const channelType = event.currentTarget.dataset.channel;
        
        const automation = this.allAutomations.find(a => a.Id === automationId);
        
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        // Load SMS template data if SMS channel is clicked
        if (channelType === 'sms' && automation.SMS_Automations__r && automation.SMS_Automations__r.length > 0) {
            await this.loadSMSTemplateData(automation);
        }

        this.selectedAutomation = automation;
        this.selectedChannel = channelType; // Set the specific channel clicked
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
        this.selectedChannel = null;
    }

    async handleStopAll() {
        // Get active automations for current view (respects lifecycle, target object, and filter)
        const activeAutomations = this.currentAutomations.filter(a => a.Is_Active__c === true);
        
        if (activeAutomations.length === 0) {
            this.showToast('Info', 'No active automations to stop in the current view', 'info');
            return;
        }

        const totalAffected = activeAutomations.reduce((sum, automation) => {
            const parsed = Number(automation.recordCount);
            return sum + (Number.isFinite(parsed) ? parsed : 0);
        }, 0);

        const typeSet = new Set();
        activeAutomations.forEach(a => {
            (a.channels || []).forEach(channel => typeSet.add(channel));
        });
        const typeLabel = typeSet.size > 0 ? Array.from(typeSet).join(' / ') : 'Multiple';

        const targetSet = new Set(
            activeAutomations.map(a => a.targetObjectLabel || this.getTargetObjectLabel(a.Target_Object__c)).filter(Boolean)
        );
        const targetLabel = targetSet.size > 0 ? Array.from(targetSet).join(', ') : '—';

        const confirmed = await this.openActionConfirmationModal({
            title: `De-activate ${activeAutomations.length} Automation${activeAutomations.length === 1 ? '' : 's'}?`,
            affectedCount: String(totalAffected),
            scheduleMessage: 'Next scheduled executions for selected automations will be skipped',
            type: typeLabel,
            lifecycle: this.selectedCategory || '—',
            target: targetLabel,
            ctaLabel: 'Yes, Deactivate',
            isDeactivate: true
        });

        if (!confirmed) {
            return;
        }

        this.isStoppingAll = true;
        let successCount = 0;
        let errorCount = 0;

        try {
            // Stop all active automations
            for (const automation of activeAutomations) {
                try {
                    const isOwner = automation.OwnerId === this.currentUserId;
                    const isAdmin = this.isAdmin;
                    
                    // If admin or owner, stop the actual automation job
                    if (isOwner || isAdmin) {
                        await stopAutomation({ automationId: automation.Id });
                        
                        // Update automation state
                        automation.isAutomationActive = false;
                        automation.Is_Active__c = false;
                        
                        // Ensure user activation is synced for owner
                        if (isOwner && automation.isUserActivated) {
                            await toggleUserAutomation({ 
                                automationId: automation.Id,
                                isActive: false 
                            });
                        }
                        
                        automation.isUserActivated = false;
                    } else {
                        // For non-owners, just toggle user activation
                        await toggleUserAutomation({ 
                            automationId: automation.Id,
                            isActive: false 
                        });
                        
                        automation.isUserActivated = false;
                    }
                    
                    // Update local state
                    this.updateAutomationRecordCount(automation.Id, 0, true);
                    
                    successCount++;
                } catch (error) {
                    console.error('Error stopping automation:', automation.Name, error);
                    errorCount++;
                }
            }

            // Show result message
            if (errorCount === 0) {
                this.showToast('Success', `Successfully stopped ${successCount} automation(s)`, 'success');
            } else {
                this.showToast(
                    'Partial Success', 
                    `Stopped ${successCount} automation(s), ${errorCount} failed`, 
                    'warning'
                );
            }

            // Reload automations to reflect updated state
            await this.loadAllAutomations();

        } catch (error) {
            this.showToast('Error', 'Failed to stop automations: ' + error.message, 'error');
        } finally {
            this.isStoppingAll = false;
        }
    }

    async handleToggleAll(event) {
        this.allEnabled = event.target.checked;
        
        // Toggle all automation steps for current category
        for (const automation of this.currentAutomations) {
            try {
                if (this.allEnabled) {
                    await startAutomation({ automationId: automation.Id });
                } else {
                    await stopAutomation({ automationId: automation.Id });
                }
                automation.Is_Active__c = this.allEnabled;
            } catch (error) {
                console.error('Error toggling automation:', error);
            }
        }
        
        this.showToast('Success', `All automations ${this.allEnabled ? 'enabled' : 'disabled'}`, 'success');
    }

    async handleToggleAutomation(event) {
        const automationId = event.currentTarget.dataset.id;
        const newState = event.detail.checked;
        const toggleElement = event.target;
        
        const automation = this.allAutomations.find(a => a.Id === automationId);
        if (!automation) {
            this.showToast('Error', 'Automation not found', 'error');
            return;
        }

        const isOwner = automation.OwnerId === this.currentUserId;
        const isAdmin = this.isAdmin;
        const isAutomationActive = automation.isAutomationActive;
        const isSystemAutomation = automation.Type__c === 'System Automation';

        // Prevent toggling System Automations for non-admins
        if (isSystemAutomation && !isAdmin) {
            event.target.checked = !newState; // Revert toggle
            return;
        }

        // For Custom/Library automations, prevent toggling if not owner/admin and automation is inactive
        if (!isSystemAutomation && !isAdmin && !isOwner && !isAutomationActive) {
            event.target.checked = false;
            return;
        }

        const isDeactivate = !newState;
        const typeLabel = (automation.channels && automation.channels.length > 0)
            ? automation.channels.join(' / ')
            : '—';
        const affectedCount = automation.recordCountLoaded ? String(automation.recordCount ?? 0) : '0';
        const scheduleMessage = isDeactivate
            ? `Next scheduled execution: ${automation.formattedNextExecution || 'Not scheduled'} will be skipped`
            : `Next scheduled execution: ${automation.formattedNextExecution || 'Not scheduled'} will be enabled`;

        const confirmed = await this.openActionConfirmationModal({
            title: `${isDeactivate ? 'De-activate' : 'Activate'} "${automation.Name}"?`,
            affectedCount,
            scheduleMessage,
            type: typeLabel,
            lifecycle: automation.Lifecycle_Stage__c || this.selectedCategory || '—',
            target: automation.targetObjectLabel || this.getTargetObjectLabel(automation.Target_Object__c) || '—',
            ctaLabel: isDeactivate ? 'Yes, Deactivate' : 'Yes, Activate',
            isDeactivate
        });
        if (!confirmed) {
            // Revert the toggle state since user cancelled
            event.target.checked = !newState;
            return;
        }

        this.loadingAutomationId = automationId;
        if (toggleElement) {
            toggleElement.disabled = true;
        }
        
        try {
            if (isOwner || isAdmin) {
                if (newState) {
                    await startAutomation({ automationId });
                } else {
                    await stopAutomation({ automationId });
                }

                automation.isAutomationActive = newState;
                automation.Is_Active__c = newState;
                automation.disableToggle = this.shouldDisableToggle(automation);

                // Ensure the owner has a user activation record mirroring the automation state
                if (!isAdmin) {
                    if (automation.isUserActivated !== newState) {
                        await toggleUserAutomation({
                            automationId,
                            isActive: newState
                        });
                    }
                } else if (!isOwner && newState && automation.isUserActivated !== newState) {
                    // Ensure admin sees automation as active in personal view
                    await toggleUserAutomation({
                        automationId,
                        isActive: true
                    });
                }

                automation.isUserActivated = newState;
                automation.userActivationId = newState ? automation.userActivationId : null;

                this.showToast(
                    'Success',
                    `Automation ${newState ? 'activated' : 'deactivated'} successfully!`,
                    'success'
                );

                // Reload automations and refresh counts for the current lifecycle slice
                await this.loadAllAutomations();
                await this.loadCountsForCurrentLifecycle();
                return;
            } else {
                const activationId = await toggleUserAutomation({ 
                    automationId: automationId,
                    isActive: newState 
                });
                
                this.showToast(
                    'Success', 
                    `Automation ${newState ? 'activated' : 'deactivated'} for your records!`, 
                    'success'
                );

                automation.isUserActivated = newState;
                automation.userActivationId = activationId;
                automation.Is_Active__c = newState;
            }

            // Load record count if activated; for non-owner/non-admin path only
            if (newState) {
                // show loading state in the pill until count comes back
                this.updateAutomationRecordCount(automationId, '-', false);
                await this.loadSingleAutomationRecordCount(automationId);
            } else {
                this.updateAutomationRecordCount(automationId, 0, true);
            }
        } catch (error) {
            event.target.checked = !newState;
            console.error('Toggle automation error:', error);
            this.showToast('Error', error.body?.message || error.message || 'Failed to toggle automation', 'error');
        } finally {
            this.loadingAutomationId = null;
            if (toggleElement) {
                toggleElement.disabled = automation.disableToggle;
            }
        }
    }

    openActionConfirmationModal({
        title,
        subtitle,
        affectedCount,
        scheduleMessage,
        type,
        lifecycle,
        target,
        ctaLabel,
        isDeactivate,
        iconName
    }) {
        return new Promise((resolve) => {
            this.actionConfirmTitle = title;
            this.actionConfirmSubtitle = subtitle || '';
            this.actionConfirmAffectedCount = affectedCount;
            this.actionConfirmScheduleMessage = scheduleMessage;
            this.actionConfirmType = type;
            this.actionConfirmLifecycle = lifecycle;
            this.actionConfirmTarget = target;
            this.actionConfirmCtaLabel = ctaLabel;
            this.actionConfirmIsDeactivate = isDeactivate;
            this.actionConfirmIconName = iconName || 'utility:block_visitor';
            this.showActionConfirmModal = true;
            this._actionConfirmResolver = resolve;
        });
    }

    handleActionConfirmCancel() {
        this.resolveActionConfirmation(false);
    }

    handleActionConfirmProceed() {
        this.resolveActionConfirmation(true);
    }

    resolveActionConfirmation(result) {
        this.showActionConfirmModal = false;
        const resolver = this._actionConfirmResolver;
        this._actionConfirmResolver = null;
        if (resolver) {
            resolver(result);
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

}
