import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import userId from '@salesforce/user/Id';

import loadQuestionsByObjectType from '@salesforce/apex/RI_LifecycleQuestionAnswerController.loadQuestionsByObjectType';
import saveAutomation from '@salesforce/apex/RI_CommAutomationCoreController.saveAutomation';
import updateAutomation from '@salesforce/apex/RI_CommAutomationCoreController.updateAutomation';
import loadAutomation from '@salesforce/apex/RI_CommAutomationCoreController.loadAutomation';
import getEmailTemplatesByLifecycle from '@salesforce/apex/RI_CommAutomationOptionsController.getEmailTemplatesByLifecycle';
import getAutomationsUsingTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.getAutomationsUsingTemplate';
import deleteEmailTemplateApex from '@salesforce/apex/RI_EmailTemplateBuilderController.deleteEmailTemplate';
import getAutomationsUsingSmsTemplate from '@salesforce/apex/RI_SmsTemplateBuilderController.getAutomationsUsingSmsTemplate';
import deleteSmsTemplateApex from '@salesforce/apex/RI_SmsTemplateBuilderController.deleteSmsTemplate';
import getSMSTemplates from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplates';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
import getSMSTemplatePreviewWithRecipient from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplatePreviewWithRecipient';
import getRecordName from '@salesforce/apex/RI_CommAutomationDashboardController.getRecordName';
import getQueueOptions from '@salesforce/apex/RI_CommAutomationLoadHelper.getQueueOptions';
import getTaskRecordTypeOptions from '@salesforce/apex/RI_CommAutomationTaskHelper.getTaskRecordTypeOptions';
import getUserAgencies from '@salesforce/apex/RI_CommAutomationUserPermissions.getUserAgencies';
import getAgencyProducers from '@salesforce/apex/RI_CommAutomationUserPermissions.getAgencyProducers';

import SENDER_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Sender_Type__c';
import RECIPIENT_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Recipient_Type__c';
import SMS_RECIPIENT_TYPE_FIELD from '@salesforce/schema/SMS_Automation__c.Recipient_Type__c';
import TASK_PRIORITY_FIELD from '@salesforce/schema/Task_Automation__c.Task_Priority__c';
import TASK_TYPE_FIELD from '@salesforce/schema/Task.Type';
import ASSIGNEE_TYPE_FIELD from '@salesforce/schema/Task_Automation__c.Assignee_Type__c';

import { hydrateLifecycleFilters, getLifecycleAutoFilter, mergeAutoFilter, stripAutoFilter, extractLockedFields } from 'c/lifecycleAutoFilter';

export default class RiLifecycleAutomationDrawer extends LightningElement {
    _showDrawer = false;
    _editingAutomationId = null;
    @track isViewMode = false;
    @track isEditMode = false;
    @track isCloneMode = false;
    @track isLoadingAutomation = false;
    // Flips to true once Lifecycle_Stage_Mapping__c rows are loaded into the
    // c/lifecycleAutoFilter cache; the lifecycleAutoFilter / mergedWhereClausePreview
    // getters read this so they re-render after async hydration completes.
    @track _filtersHydrated = false;

    _lifecycleStage = '';
    _period = '';
    _subMenu = '';

    @api
    get lifecycleStage() { return this._lifecycleStage; }
    set lifecycleStage(value) { this._lifecycleStage = value || ''; }

    @api
    get period() { return this._period; }
    set period(value) { this._period = value || ''; }

    @api
    get subMenu() { return this._subMenu; }
    set subMenu(value) { this._subMenu = value || ''; }

    @api
    get communicationType() {
        return this._communicationType;
    }
    set communicationType(value) {
        this._communicationType = value;
        if (value) {
            this.enableEmail = value === 'Email';
            this.enableSMS = value === 'SMS';
            this.enableTask = value === 'Task';
        }
    }
    _communicationType = '';

    @api
    get showDrawer() {
        return this._showDrawer;
    }
    set showDrawer(value) {
        this._showDrawer = Boolean(value);
        if (this._showDrawer) {
            this.resetForm();
            this.loadQuestions();
            this.loadTemplates();
            this._loadAgencyOptions();
            // Hydrate the lifecycle-filter cache. Fire-and-forget — the getters
            // gate on _filtersHydrated and re-render once this resolves.
            hydrateLifecycleFilters()
                .then(() => {
                    this._filtersHydrated = true;
                })
                .catch(error => {
                    // eslint-disable-next-line no-console
                    console.error('[ri_LifecycleAutomationDrawer] Failed to hydrate lifecycle filters', error);
                });
        }
    }

    // Left panel state
    @track selectedObjectType = 'VRNA__Policy__c';
    @track automationName = '';
    @track questions = [];
    @track isLoadingQuestions = false;
    @track generatedWhereClause = '';

    // Timing inputs (Figma: per-record offset + daily fire time).
    // _bizDaysFromAnchor: number of business days FROM/BEFORE the anchor (Direction comes
    //   from Lifecycle_Stage_Mapping__c). Default 0 for new automations; null when loaded
    //   from a legacy record that never had the field set.
    // _executionTime: 24-hour HH:mm string fed to a 15-minute combobox; composed into a
    //   full ISO datetime at save time (today's date + picked time, user's local TZ).
    @track _bizDaysFromAnchor = 0;
    @track _executionTime = '09:00';

    // Communication type toggles
    @track enableEmail = false;
    @track enableSMS = false;
    @track enableTask = false;

    // Email config
    @track emailTemplateId = '';
    @track emailSenderType = 'DoNotReply';
    @track emailRecipientType = 'Primary Contact';
    @track emailContactField = '';
    @track emailTemplateWarning = '';
    @track emailTemplates = [];
    // Email template Edit / Delete UI state.
    @track showDeleteEmailTemplateConfirm = false;
    @track showEmailTemplateInUseModal = false;
    @track emailTemplateInUseAutomations = [];
    // SMS template Edit / Delete UI state (mirrors the email-side fields above).
    @track showDeleteSmsTemplateConfirm = false;
    @track showSmsTemplateInUseModal = false;
    @track smsTemplateInUseAutomations = [];

    // Pills = currently-selected items. Available = combobox options.
    // _allAgencies caches the raw response so we can rehydrate display names on load.
    @track _selectedAgencyPills = [];          // [{ id, name }]
    @track _selectedProducerPills = [];        // [{ id, name }]
    @track _availableAgencyOptions = [];       // [{ label, value }] for the agency combobox
    @track _availableProducerOptions = [];     // [{ label, value }] for the producer combobox
    @track _isLoadingProducers = false;
    _allAgencies = [];                         // raw [{ Id, Name }] from getUserAgencies

    // SMS config
    @track smsTemplate = '';
    @track smsRecipientType = '';
    @track smsCustomMessage = '';
    @track smsTemplateWarning = '';
    @track smsTemplates = [];

    // Task config
    @track taskSubject = '';
    @track taskType = 'Call';
    @track taskPriority = 'Normal';
    @track taskAssigneeType = 'Record Owner';
    @track taskAssigneeQueue = '';
    @track taskDescription = '';
    @track taskDueDateValue = '';
    @track taskDueDateLiteral = '';
    @track taskDynamicDays = '';
    @track taskRecordType = '';
    @track taskRecordTypeOptions = [];
    @track showDueDateModal = false;

    dateLiteralOptions = [
        { label: 'Today', value: 'TODAY' }
    ];

    get dueDateButtonLabel() {
        if (this.taskDueDateValue) {
            return `Due Date: ${this.taskDueDateValue}`;
        }
        if (this.taskDueDateLiteral) {
            const literalLabel = this.dateLiteralOptions.find(
                option => option.value === this.taskDueDateLiteral
            )?.label || this.taskDueDateLiteral;
            if (this.taskDueDateLiteral === 'TODAY' && this.taskDynamicDays) {
                const days = parseInt(this.taskDynamicDays, 10);
                const operator = days >= 0 ? '+' : '';
                return `Due Date: ${literalLabel} ${operator}${days} days`;
            }
            return `Due Date: ${literalLabel}`;
        }
        return '+ Configure Due Date';
    }

    @track isSaving = false;

    // Preview modal state
    @track showPreviewModal = false;
    @track previewTitle = '';
    @track previewBody = '';
    @track isLoadingPreview = false;

    // Phase 1 allowlist for the Target Object dropdown.
    // Contact and Holiday exist in the underlying picklist (and in
    // Lifecycle_Stage_Mapping__c rows seeded for Birthdays / Holidays) but are
    // intentionally hidden here because the execution path doesn't yet support
    // running automations against those objects. Phase 2 wires up Birthday +
    // Holiday execution and will widen this list.
    objectTypeOptions = [
        { label: 'Policy', value: 'VRNA__Policy__c' },
        { label: 'Account', value: 'Account' },
        { label: 'Policy Change', value: 'VRNA__Change_Request_Endorsement__c' }
    ];

    // Wire picklist values for communication types section
    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SENDER_TYPE_FIELD })
    senderTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: RECIPIENT_TYPE_FIELD })
    recipientTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: SMS_RECIPIENT_TYPE_FIELD })
    smsRecipientTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: TASK_TYPE_FIELD })
    taskTypePicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: TASK_PRIORITY_FIELD })
    taskPriorityPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '012000000000000AAA', fieldApiName: ASSIGNEE_TYPE_FIELD })
    assigneeTypePicklistValues;

    @wire(getQueueOptions)
    wiredQueueOptions;

    @track currentEstTime = '';
    _estTimeInterval = null;

    // Custom multi-picklist dropdown state. Keyed by row id so each long
    // multi-picklist (option count > MULTI_PICKLIST_DROPDOWN_THRESHOLD) manages its
    // own open/closed flag and filter input independently.
    @track _multiPicklistOpenMap = {};
    @track _multiPicklistFilters = {};
    _documentMousedownHandler = null;

    async connectedCallback() {
        await this.loadTaskRecordTypeOptions();
        await this.loadQuestions();
        this._updateCurrentEstTime();
        // Refresh the EST display every second so admins always see the live clock
        // when configuring an automation. Matches the pattern in ri_BasicInfoSection.
        this._estTimeInterval = setInterval(() => this._updateCurrentEstTime(), 1000);
        // Outside-click close for the custom multi-picklist panels. Uses
        // composedPath() to penetrate the shadow boundary (event.target is
        // retargeted to the LWC host by the time it reaches document).
        this._documentMousedownHandler = this._handleDocumentMousedown.bind(this);
        document.addEventListener('mousedown', this._documentMousedownHandler);
    }

    disconnectedCallback() {
        if (this._estTimeInterval) {
            clearInterval(this._estTimeInterval);
            this._estTimeInterval = null;
        }
        if (this._documentMousedownHandler) {
            document.removeEventListener('mousedown', this._documentMousedownHandler);
            this._documentMousedownHandler = null;
        }
    }

    /**
     * Formats `new Date()` as "MM/DD/YYYY hh:mm:ss AM EST" using America/New_York
     * (Intl handles DST automatically, so the suffix is logically EST/EDT but we
     * stamp "EST" for consistency with the rest of the platform).
     */
    _updateCurrentEstTime() {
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
        const parts = formatter.formatToParts(new Date());
        const get = type => parts.find(p => p.type === type)?.value || '';
        this.currentEstTime =
            `${get('month')}/${get('day')}/${get('year')} ` +
            `${get('hour')}:${get('minute')}:${get('second')} ${get('dayPeriod')} EST`;
    }

    // --- Option getters for communication types section ---

    get emailSenderTypeOptions() {
        if (this.senderTypePicklistValues?.data) {
            return this.senderTypePicklistValues.data.values.map(o => ({ label: o.label, value: o.value }));
        }
        return [
            { label: 'Do Not Reply', value: 'DoNotReply' },
            { label: 'Primary Producer', value: 'PrimaryProducer' },
            { label: 'Account Manager', value: 'AccountManager' },
            { label: 'Owner', value: 'Owner' }
        ];
    }

    get emailRecipientTypeOptions() {
        if (this.recipientTypePicklistValues?.data) {
            return this.recipientTypePicklistValues.data.values.map(o => ({ label: o.label, value: o.value }));
        }
        return [
            { label: 'Primary Contact', value: 'Primary Contact' },
            { label: 'Account Manager', value: 'Account Manager' },
            { label: 'Primary Producer', value: 'Primary Producer' },
            { label: 'Owner', value: 'Owner' },
            { label: 'Custom Field', value: 'Custom Field' }
        ];
    }

    // Cached options array for the Email Template lightning-combobox. Stored as a
    // reactive field (not a getter) so the reference stays stable across renders —
    // a fresh array on every render makes lightning-combobox treat options as
    // "changed" and re-anchor its dropdown panel, which on a long template list
    // visibly scrolls the dropdown back to the selected template.
    @track emailTemplateOptions = [];

    _setEmailTemplates(templates) {
        this.emailTemplates = templates || [];
        this.emailTemplateOptions = this.emailTemplates.map(t => ({ label: t.label, value: t.value }));
    }

    // CSV serializations used by the save payload.
    get _targetAgenciesCsv() {
        return this._selectedAgencyPills.map(p => p.id).join(',');
    }
    get _targetProducersCsv() {
        return this._selectedProducerPills.map(p => p.id).join(',');
    }
    get _isProducerComboboxDisabled() {
        // Producer combobox is disabled when no agencies are picked yet (matches legacy modal UX).
        return this._selectedAgencyPills.length === 0;
    }
    get _hasAgencyPills() {
        return this._selectedAgencyPills.length > 0;
    }
    get _hasProducerPills() {
        return this._selectedProducerPills.length > 0;
    }

    get smsTemplateOptions() {
        return this.smsTemplates.map(t => ({ label: t.label, value: t.value, body: t.body }));
    }

    get smsRecipientTypeOptions() {
        if (this.smsRecipientTypePicklistValues?.data) {
            return this.smsRecipientTypePicklistValues.data.values.map(o => ({ label: o.label, value: o.value }));
        }
        return [];
    }

    get taskTypeOptionsComputed() {
        if (this.taskTypePicklistValues?.data) {
            return this.taskTypePicklistValues.data.values.map(o => ({ label: o.label, value: o.value }));
        }
        return [];
    }

    get taskPriorityOptionsComputed() {
        if (this.taskPriorityPicklistValues?.data) {
            return this.taskPriorityPicklistValues.data.values.map(o => ({ label: o.label, value: o.value }));
        }
        return [];
    }

    get taskAssigneeTypeOptionsComputed() {
        if (this.assigneeTypePicklistValues?.data) {
            return this.assigneeTypePicklistValues.data.values.map(o => ({ label: o.label, value: o.value }));
        }
        return [];
    }

    get taskAssigneeQueueOptionsComputed() {
        return this.wiredQueueOptions?.data || [{ label: 'Select Queue', value: '' }];
    }

    get isQueueAssigneeType() {
        return this.taskAssigneeType === 'Queue';
    }

    get isTemplateSelected() {
        return Boolean(this.emailTemplateId);
    }

    get isSmsTemplateSelected() {
        return Boolean(this.smsTemplate);
    }

    get showContactField() {
        return this.emailRecipientType === 'Custom Field';
    }

    get hasQuestions() {
        return this.questions.length > 0;
    }

    /**
     * Auto-applied lifecycle filter for the currently selected stage + period + target object.
     * Returns null when the combo has no auto-filter mapping (non-Policy target,
     * unmapped stage/period). AND-prepended into the persisted Where_Clause__c at save
     * time and surfaced to the user via the merged Where Clause preview.
     */
    get lifecycleAutoFilter() {
        // Reading _filtersHydrated keeps this getter reactive — it re-evaluates after
        // hydrateLifecycleFilters resolves and flips the flag.
        if (!this._filtersHydrated) {
            return null;
        }
        return getLifecycleAutoFilter(this._lifecycleStage, this._period, this._subMenu, this.selectedObjectType);
    }

    get hasLifecycleAutoFilter() {
        return Boolean(this.lifecycleAutoFilter);
    }

    /**
     * Plain anchor-date label used in the "Scheduling relative to {label}" info banner.
     * Falls back to "Added Date" so the legacy copy renders for unmapped combos.
     */
    get anchorBannerLabel() {
        const mapping = this.lifecycleAutoFilter;
        return mapping && mapping.anchorDateLabel ? mapping.anchorDateLabel : 'Added Date';
    }

    /**
     * Dynamic label for the Biz Days input, derived from the mapping's Direction
     * (BEFORE vs FROM) and Anchor_Date_Label__c. Bug #49: Retention rows use
     * Direction=BEFORE; the old hardcoded "From Anchor Date" misled admins.
     */
    get bizDaysInputLabel() {
        const mapping = this.lifecycleAutoFilter;
        if (!mapping || !mapping.direction || !mapping.anchorDateLabel) {
            return 'Biz Days From Anchor Date';
        }
        const directionWord = mapping.direction === 'BEFORE' ? 'Before' : 'From';
        return `Biz Days ${directionWord} ${mapping.anchorDateLabel}`;
    }

    /**
     * The exact where clause that will be persisted on save — user's conditions
     * ANDed with any lifecycle auto-filter. Drives the Generated Where Clause
     * preview so the user sees exactly what runs.
     */
    get mergedWhereClausePreview() {
        if (!this._filtersHydrated) {
            return this.generatedWhereClause || '';
        }
        return mergeAutoFilter(
            this.generatedWhereClause,
            this._lifecycleStage,
            this._period,
            this._subMenu,
            this.selectedObjectType
        );
    }

    get hasMergedWhereClausePreview() {
        return Boolean(this.mergedWhereClausePreview && this.mergedWhereClausePreview.trim());
    }

    get groupedQuestions() {
        const groups = [];
        const groupMap = new Map();

        // Fields constrained by the active Lifecycle_Stage_Mapping__c. We pre-fill
        // and lock matching questions so the user can't double-AND the same predicate
        // onto their filter clause (and so they see what the mapping is enforcing).
        const lockedFields = (this.lifecycleAutoFilter && this.lifecycleAutoFilter.whereClause)
            ? extractLockedFields(this.lifecycleAutoFilter.whereClause)
            : new Map();
        // Tooltip suffix shows the stage / period / sub-menu the lock is coming from.
        const lockSource = [this._lifecycleStage, this._period, this._subMenu]
            .filter(Boolean)
            .join(' · ');
        const lockTooltipFor = (label) =>
            lockSource ? `${label} — set by the lifecycle mapping (${lockSource})` : `${label} — set by the lifecycle mapping`;

        this.questions.forEach(row => {
            const key = row.header || 'Other';
            if (!groupMap.has(key)) {
                const group = { header: key, questions: [] };
                groupMap.set(key, group);
                groups.push(group);
            }

            const isPicklistType = row.isPicklist || row.isMultiPicklist;
            const allOptions = isPicklistType && row.picklistValues ? row.picklistValues : [];

            // Lock detection. A question is locked when the active mapping's
            // composed where clause constrains its `fieldName`.
            const lockedConstraint = row.fieldName ? lockedFields.get(row.fieldName) : null;
            const isLocked = Boolean(lockedConstraint);
            // Single-picklist questions can't represent a multi-value IN — render as
            // read-only display text in that one specific case.
            const isLockedReadOnlyText = isLocked
                && lockedConstraint.operator === 'IN'
                && lockedConstraint.values.length > 1
                && row.isPicklist
                && !row.isMultiPicklist;
            // Effective answer values from the lock override whatever was loaded —
            // mapping is authoritative (matches stale-prefix fix from earlier).
            const effectiveAnswerValue = isLocked && !isLockedReadOnlyText
                ? (lockedConstraint.values[0] || '')
                : row.answerValue;
            const effectiveAnswerValues = isLocked && row.isMultiPicklist
                ? lockedConstraint.values.slice()
                : (row.answerValues || []);
            const lockedDisplayValue = isLocked && lockedConstraint.values.length > 0
                ? lockedConstraint.values.join(', ')
                : '';
            const lockedTooltip = isLocked ? lockTooltipFor(row.label || row.name || 'This field') : '';
            // Single-picklist combobox sees all options; multi-picklist combobox filters
            // out already-selected values so the user can't pick the same one twice.
            // For locked rows we operate on the lock-derived answerValues.
            const selectedSet = new Set(effectiveAnswerValues);
            const availableMultiOptions = row.isMultiPicklist
                ? allOptions.filter(o => !selectedSet.has(o.value))
                : [];
            // Long multi-picklists (e.g. Policy Type with 50+ options) use a custom
            // dropdown instead of lightning-combobox because the latter's panel resets
            // its scroll position when the parent .drawer-panel scroll triggers a
            // re-anchor. Threshold of 10 keeps the common short lists (Billing Types,
            // Pay Modes, Departments) on the native combobox.
            const useCustomDropdown = row.isMultiPicklist && allOptions.length > 10;
            const isOpen = !!this._multiPicklistOpenMap[row.id];
            const filterValue = this._multiPicklistFilters[row.id] || '';
            const filterLower = filterValue.toLowerCase();
            const filteredOptions = useCustomDropdown
                ? availableMultiOptions.filter(o => !filterLower || (o.label || '').toLowerCase().includes(filterLower))
                : [];
            // Pills shown below the multi-picklist combobox = currently-selected values.
            // Look up the label from picklistValues; fall back to the raw value if the
            // admin has since removed the option from Lifecycle_Question__c.Picklist_Values__c.
            const selectedPills = row.isMultiPicklist
                ? effectiveAnswerValues.map(v => {
                    const match = allOptions.find(o => o.value === v);
                    return { value: v, label: match ? match.label : v };
                })
                : [];

            // Picker is only valid if pickerObjectApiName differs from the question's own objectType
            // (meaning the Apex describe successfully resolved the lookup reference)
            const isValidPicker = row.isPicker
                && row.pickerObjectApiName
                && row.pickerObjectApiName !== row.objectType;

            groupMap.get(key).questions.push({
                ...row,
                isPicklistType,
                isValidPicker,
                isTextFallback: row.isPicker && !isValidPicker,
                comboboxOptions: allOptions,
                availableMultiOptions,
                useCustomDropdown,
                useLightningCombobox: row.isMultiPicklist && !useCustomDropdown,
                isMultiPicklistOpen: isOpen,
                multiPicklistFilter: filterValue,
                filteredMultiOptions: filteredOptions,
                hasFilteredMultiOptions: filteredOptions.length > 0,
                selectedPills,
                hasSelectedPills: selectedPills.length > 0,
                sanitizedFilters: isValidPicker && row.pickerFilters && Object.keys(row.pickerFilters).length > 0
                    ? row.pickerFilters
                    : undefined,
                // Lock state. `answerValue` / `answerValues` are overridden so the
                // template binds to the mapping value; `isLockedOrDisabled` is what
                // every input's disabled binding should consult instead of plain
                // `isFormDisabled` so view mode + lock both deactivate the control.
                isLocked,
                isLockedReadOnlyText,
                lockedTooltip,
                lockedDisplayValue,
                isLockedOrDisabled: isLocked || this.isFormDisabled,
                answerValue: effectiveAnswerValue,
                answerValues: effectiveAnswerValues
            });
        });

        return groups;
    }

    get isFormDisabled() {
        return this.isViewMode;
    }

    get drawerTitle() {
        if (this.isViewMode) return 'View Automation';
        if (this.isEditMode) return 'Edit Automation';
        if (this.isCloneMode) return 'Clone Automation';
        const typeLabel = this._communicationType || 'Automation';
        return `Send an automated ${typeLabel.toLowerCase()}`;
    }

    get drawerSubtitle() {
        const descriptions = {
            Email: 'Sends an automated email when something happens.',
            SMS: 'Sends an automated SMS when something happens.',
            Task: 'Creates an automated task when something happens.'
        };
        return descriptions[this._communicationType] || 'Creates an automation when something happens.';
    }

    get isEmailType() {
        return this._communicationType === 'Email';
    }

    get isSmsType() {
        return this._communicationType === 'SMS';
    }

    get isTaskType() {
        return this._communicationType === 'Task';
    }

    get isSaveDisabled() {
        if (this.isSaving || this.isLoadingQuestions || this.isLoadingAutomation || this.isViewMode) {
            return true;
        }
        if (!this.automationName || !this.automationName.trim()) {
            return true;
        }
        if (!this.enableEmail && !this.enableSMS && !this.enableTask) {
            return true;
        }
        if (this.enableEmail && !this.emailTemplateId) {
            return true;
        }
        if (this.enableSMS && !this.smsTemplate) {
            return true;
        }
        if (this.enableTask && (!this.taskSubject || !this.taskSubject.trim())) {
            return true;
        }
        return false;
    }

    get showSaveButton() {
        return !this.isViewMode;
    }

    // --- Data loading ---

    resetForm() {
        // Left panel
        this.selectedObjectType = 'VRNA__Policy__c';
        this.automationName = '';
        this.questions = [];
        this.generatedWhereClause = '';

        // Timing — explicit defaults for new automations (legacy rows preserve null on load).
        this._bizDaysFromAnchor = 0;
        this._executionTime = '09:00';

        // Email config
        this.emailTemplateId = '';
        this.emailSenderType = 'DoNotReply';
        this.emailRecipientType = 'Primary Contact';
        this.emailContactField = '';
        this.emailTemplateWarning = '';
        this._setEmailTemplates([]);

        // SMS config
        this.smsTemplate = '';
        this.smsRecipientType = '';
        this.smsCustomMessage = '';
        this.smsTemplateWarning = '';
        this.smsTemplates = [];

        // Task config
        this.taskSubject = '';
        this.taskType = 'Call';
        this.taskPriority = 'Normal';
        this.taskAssigneeType = 'Record Owner';
        this.taskAssigneeQueue = '';
        this.taskDescription = '';
        this.taskDueDateValue = '';
        this.taskDueDateLiteral = '';
        this.taskDynamicDays = '';
        this.taskRecordType = '';
        this.showDueDateModal = false;

        // Preview
        this.showPreviewModal = false;
        this.previewTitle = '';
        this.previewBody = '';

        // Saving
        this.isSaving = false;

        // Targeting
        this._selectedAgencyPills = [];
        this._selectedProducerPills = [];
        this._availableProducerOptions = [];
        // Note: _availableAgencyOptions is repopulated by _loadAgencyOptions on each drawer-open;
        // resetting it here would race with the in-flight Apex call.

        // Mode
        this._editingAutomationId = null;
        this.isViewMode = false;
        this.isEditMode = false;
        this.isCloneMode = false;
        this.isLoadingAutomation = false;
    }

    /**
     * Loads the agencies the running user can see, populating the agency combobox source list.
     * Fire-and-forget — failure leaves the picker empty, which is non-fatal.
     */
    _loadAgencyOptions() {
        getUserAgencies()
            .then(agencies => {
                this._allAgencies = agencies || [];
                this._availableAgencyOptions = this._allAgencies.map(a => ({
                    label: a.Name,
                    value: a.Id
                }));
            })
            .catch(error => {
                // eslint-disable-next-line no-console
                console.error('[ri_LifecycleAutomationDrawer] getUserAgencies failed', error);
                this._allAgencies = [];
                this._availableAgencyOptions = [];
            });
    }

    /**
     * Agency combobox change → add pill, remove from options, refresh producer list.
     */
    handleAgencySelect(event) {
        const target = event.target;
        const agencyId = event.detail.value;
        if (!agencyId) {
            return;
        }
        const agency = this._allAgencies.find(a => a.Id === agencyId);
        if (!agency) {
            return;
        }
        this._selectedAgencyPills = [...this._selectedAgencyPills, { id: agency.Id, name: agency.Name }];
        this._availableAgencyOptions = this._availableAgencyOptions.filter(o => o.value !== agencyId);
        this._refreshProducerOptions();
        // Clear the combobox display imperatively. The template binds value="" but
        // LWC's reactive diff sees no change (it was "" before too), so the
        // component would otherwise keep showing the just-picked agency in its
        // trigger — and when the user removes the pill the stale label persists.
        target.value = '';
    }

    /**
     * Agency pill X → remove pill, restore to options, refresh producer list, strip orphan producer pills.
     */
    handleAgencyPillRemove(event) {
        const agencyId = event.currentTarget.dataset.id;
        const pill = this._selectedAgencyPills.find(p => p.id === agencyId);
        if (!pill) {
            return;
        }
        this._selectedAgencyPills = this._selectedAgencyPills.filter(p => p.id !== agencyId);
        this._availableAgencyOptions = [...this._availableAgencyOptions, { label: pill.name, value: pill.id }]
            .sort((a, b) => a.label.localeCompare(b.label));
        this._refreshProducerOptions(/* stripOrphans */ true);
    }

    /**
     * Producer combobox change → add pill, remove from options.
     */
    handleProducerSelect(event) {
        const target = event.target;
        const producerId = event.detail.value;
        if (!producerId) {
            return;
        }
        const option = this._availableProducerOptions.find(o => o.value === producerId);
        if (!option) {
            return;
        }
        this._selectedProducerPills = [...this._selectedProducerPills, { id: option.value, name: option.label }];
        this._availableProducerOptions = this._availableProducerOptions.filter(o => o.value !== producerId);
        // Same value-sticky reset as handleAgencySelect — keeps the trigger clear so
        // the just-picked producer doesn't visually persist after its pill is removed.
        target.value = '';
    }

    /**
     * Producer pill X → remove pill, restore to options.
     */
    handleProducerPillRemove(event) {
        const producerId = event.currentTarget.dataset.id;
        const pill = this._selectedProducerPills.find(p => p.id === producerId);
        if (!pill) {
            return;
        }
        this._selectedProducerPills = this._selectedProducerPills.filter(p => p.id !== producerId);
        this._availableProducerOptions = [...this._availableProducerOptions, { label: pill.name, value: pill.id }]
            .sort((a, b) => a.label.localeCompare(b.label));
    }

    /**
     * Fetches the active producers across the currently-selected agencies and updates
     * `_availableProducerOptions`. When `stripOrphans` is true, also drops any
     * currently-selected producer pills that aren't in the new reachable set —
     * used when an agency is REMOVED to clean up out-of-scope producers.
     */
    _refreshProducerOptions(stripOrphans) {
        const agenciesCsv = this._targetAgenciesCsv;
        if (!agenciesCsv) {
            this._availableProducerOptions = [];
            if (stripOrphans) {
                this._selectedProducerPills = [];
            }
            return;
        }
        this._isLoadingProducers = true;
        getAgencyProducers({ agencyIds: agenciesCsv })
            .then(producers => {
                const list = producers || [];
                const reachableIds = new Set(list.map(p => p.id));

                if (stripOrphans) {
                    this._selectedProducerPills = this._selectedProducerPills.filter(p => reachableIds.has(p.id));
                }

                const selectedIds = new Set(this._selectedProducerPills.map(p => p.id));
                this._availableProducerOptions = list
                    .filter(p => !selectedIds.has(p.id))
                    .map(p => ({ label: p.name, value: p.id }))
                    .sort((a, b) => a.label.localeCompare(b.label));
            })
            .catch(error => {
                // eslint-disable-next-line no-console
                console.error('[ri_LifecycleAutomationDrawer] getAgencyProducers failed', error);
                this._availableProducerOptions = [];
            })
            .finally(() => {
                this._isLoadingProducers = false;
            });
    }

    @api
    async loadAutomationForViewing(automationId) {
        this._editingAutomationId = automationId;
        this.isViewMode = true;
        this.isEditMode = false;
        await this._loadExistingAutomation(automationId);
    }

    @api
    async loadAutomationForEditing(automationId) {
        this._editingAutomationId = automationId;
        this.isViewMode = false;
        this.isEditMode = true;
        await this._loadExistingAutomation(automationId);
    }

    @api
    async loadAutomationForCloning(automationId) {
        this._editingAutomationId = null;
        this.isViewMode = false;
        this.isEditMode = false;
        this.isCloneMode = true;
        await this._loadExistingAutomation(automationId);
        // Append (Copy) to the name and ensure it saves as new
        this.automationName = this.automationName ? `${this.automationName} (Copy)` : 'New Automation (Copy)';
    }

    async _loadExistingAutomation(automationId) {
        this.isLoadingAutomation = true;
        try {
            // stripAutoFilter below depends on the filter cache being populated.
            await hydrateLifecycleFilters();
            this._filtersHydrated = true;
            const data = await loadAutomation({ automationId });

            // Basic fields
            this.automationName = data.automationName || '';
            this.selectedObjectType = data.targetObject || 'VRNA__Policy__c';
            this._lifecycleStage = data.lifecycleStage || '';
            this._period = data.period || '';
            this._subMenu = data.subMenu || '';

            // Timing fields. bizDaysFromAnchor: preserve null for legacy records (don't coerce
            // to 0 — the user will see the input blank and the save payload will pass null
            // through, leaving the legacy record's null in place). For records that already
            // have a value, render it. executionTime: parse the HH:mm portion out of the
            // yyyy-MM-dd'T'HH:mm string the load DTO returns; fall back to '09:00'.
            this._bizDaysFromAnchor = data.bizDaysFromAnchor === null || data.bizDaysFromAnchor === undefined
                ? null
                : data.bizDaysFromAnchor;
            if (data.executionTime && typeof data.executionTime === 'string') {
                const t = data.executionTime.split('T')[1];
                this._executionTime = t ? t.substring(0, 5) : '09:00';
            } else {
                this._executionTime = '09:00';
            }

            // Determine communication type from loaded data
            if (data.enableEmail) this._communicationType = 'Email';
            else if (data.enableSMS) this._communicationType = 'SMS';
            else if (data.enableTask) this._communicationType = 'Task';

            this.enableEmail = data.enableEmail || false;
            this.enableSMS = data.enableSMS || false;
            this.enableTask = data.enableTask || false;

            // Email config
            this.emailTemplateId = data.emailTemplateId || '';
            this.emailSenderType = data.emailSenderType || 'DoNotReply';
            this.emailRecipientType = data.emailRecipientType || 'Primary Contact';
            this.emailContactField = data.emailContactField || '';

            // SMS config
            this.smsTemplate = data.smsTemplate || '';
            this.smsRecipientType = data.smsRecipientType || '';
            this.smsCustomMessage = data.smsCustomMessage || '';

            // Task config
            this.taskSubject = data.taskSubject || '';
            this.taskType = data.taskType || 'Call';
            this.taskPriority = data.taskPriority || 'Normal';
            this.taskAssigneeType = data.taskAssigneeType || 'Record Owner';
            this.taskAssigneeQueue = data.taskAssigneeQueue || '';
            this.taskDescription = data.taskDescription || '';
            this.taskRecordType = data.taskRecordType || '';

            // Load templates and questions, then parse WHERE clause into answers.
            // Strip the auto-applied lifecycle filter first so the parser only sees
            // the user's own conditions; it will be re-prepended automatically on save.
            await this.loadTemplates();
            await this.loadQuestions();
            const userOnlyClause = stripAutoFilter(
                data.whereClause || '',
                this._lifecycleStage,
                this._period,
                this._subMenu,
                this.selectedObjectType
            );
            this._parseWhereClauseIntoAnswers(userOnlyClause);
            // Regenerate from the freshly-parsed question state instead of caching the
            // strip output. If an admin edited Lifecycle_Stage_Mapping__c since this
            // automation was saved, the stored prefix no longer matches the current one,
            // stripAutoFilter falls through to its "could not strip" branch, and the full
            // stored clause (with the stale prefix) would otherwise carry forward — causing
            // the merge preview to layer the new prefix on top of the old one.
            this.updateGeneratedWhereClause();

            // Targeting: hydrate pills from the CSV fields.
            // We need the agency name lookup AND the agency-scoped producer list before rendering pills.
            const targetAgenciesCsv = data.targetAgencies || '';
            const targetProducersCsv = data.targetProducers || '';

            if (targetAgenciesCsv) {
                // _allAgencies should already be populated by _loadAgencyOptions() fired in the showDrawer setter,
                // but await it explicitly here in case the user opens a record before that resolves.
                if (this._allAgencies.length === 0) {
                    try {
                        const fetched = await getUserAgencies();
                        this._allAgencies = fetched || [];
                        this._availableAgencyOptions = this._allAgencies.map(a => ({ label: a.Name, value: a.Id }));
                    } catch (e) {
                        // eslint-disable-next-line no-console
                        console.error('[ri_LifecycleAutomationDrawer] getUserAgencies (load path) failed', e);
                    }
                }
                const agencyIds = targetAgenciesCsv.split(',').map(s => s.trim()).filter(Boolean);
                this._selectedAgencyPills = agencyIds
                    .map(id => {
                        const agency = this._allAgencies.find(a => a.Id === id);
                        return agency ? { id: agency.Id, name: agency.Name } : null;
                    })
                    .filter(Boolean);
                this._availableAgencyOptions = this._availableAgencyOptions.filter(
                    o => !this._selectedAgencyPills.find(p => p.id === o.value)
                );

                // Now fetch the agency-scoped producers, then hydrate producer pills.
                try {
                    const producers = await getAgencyProducers({ agencyIds: targetAgenciesCsv });
                    const list = producers || [];
                    const producerIds = targetProducersCsv
                        ? targetProducersCsv.split(',').map(s => s.trim()).filter(Boolean)
                        : [];
                    this._selectedProducerPills = producerIds
                        .map(id => {
                            const p = list.find(x => x.id === id);
                            return p ? { id: p.id, name: p.name } : { id, name: id };
                        });
                    const selectedIds = new Set(this._selectedProducerPills.map(p => p.id));
                    this._availableProducerOptions = list
                        .filter(p => !selectedIds.has(p.id))
                        .map(p => ({ label: p.name, value: p.id }))
                        .sort((a, b) => a.label.localeCompare(b.label));
                } catch (e) {
                    // eslint-disable-next-line no-console
                    console.error('[ri_LifecycleAutomationDrawer] getAgencyProducers (load path) failed', e);
                }
            }
        } catch (error) {
            this.showToast('Error', error?.body?.message || 'Failed to load automation', 'error');
        } finally {
            this.isLoadingAutomation = false;
        }
    }

    _parseWhereClauseIntoAnswers(whereClause) {
        if (!whereClause || !this.questions.length) return;

        // Parse "Field = 'value'" and "Field INCLUDES ('a', 'b')" and "Field IN ('id1', 'id2')"
        this.questions = this.questions.map(row => {
            const field = row.fieldName;
            if (!field) return row;

            const type = (row.type || 'Text').toLowerCase();

            // Multi picklist UX: accept either `INCLUDES (...)` (true MULTIPICKLIST fields) or
            // `IN (...)` (single-value picklists with multi-select pill UX). Use a quote-aware
            // scan instead of a greedy regex so we stop at the matching `)` and don't bleed
            // into downstream `IN (...)` clauses when several are AND'd together.
            const multiInBody = this._extractInOrIncludesBody(whereClause, field);
            if (multiInBody !== null && (type === 'multi picklist')) {
                const values = this._parseQuotedSoqlValues(multiInBody);
                return { ...row, answerValues: values };
            }

            // Picker multi: Field IN ('id1', 'id2')
            if (multiInBody !== null && type === 'picker') {
                const ids = this._parseQuotedSoqlValues(multiInBody);
                return { ...row, selectedRecords: ids.map(id => ({ id, name: id })), answerValue: ids[0] || '' };
            }

            // Single value: Field = 'value' or Field = value. Quoted values may contain escaped
            // apostrophes (e.g. Worker\'s), so use a balanced-escape pattern instead of [^'].
            const eqRegex = new RegExp(
                `${this._escRegex(field)}\\s*=\\s*(?:'((?:[^'\\\\]|\\\\.)*)'|(\\S+))`,
                'i'
            );
            const eqMatch = whereClause.match(eqRegex);
            if (eqMatch) {
                const rawVal = eqMatch[1] !== undefined ? eqMatch[1] : eqMatch[2];
                const val = eqMatch[1] !== undefined ? this._unescapeSoqlString(rawVal) : rawVal;

                if (type === 'checkbox') {
                    const checked = val === 'true';
                    return { ...row, answerChecked: checked, answerValue: val };
                }
                if (type === 'picker') {
                    return { ...row, selectedRecords: [{ id: val, name: val }], answerValue: val };
                }
                if (type === 'picklist') {
                    return { ...row, answerValue: val };
                }
                return { ...row, answerValue: val };
            }

            return row;
        });

        // Resolve record names for picker fields
        this.questions.forEach(row => {
            if (row.isPicker && row.selectedRecords?.length) {
                row.selectedRecords.forEach(async (rec) => {
                    if (rec.name === rec.id) {
                        try {
                            const name = await getRecordName({ recordId: rec.id, targetObject: row.pickerObjectApiName });
                            if (name) rec.name = name;
                        } catch (e) { /* keep ID as name */ }
                    }
                });
            }
        });
    }

    _escRegex(str) {
        return str.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    }

    /**
     * Reverses SOQL single-quote escaping: \' → ', \\ → \.
     * Matches the inverse of esc() used at save time.
     */
    _unescapeSoqlString(s) {
        return String(s || '').replace(/\\(.)/g, '$1');
    }

    /**
     * Locates `field IN (...)` / `field INCLUDES (...)` in a WHERE clause and returns the body
     * between the matching parens, ignoring `)` chars inside SOQL-quoted strings. Returns null
     * when no match is found. Used instead of a greedy regex because the greedy form bleeds
     * past the field's closing `)` when multiple IN clauses are AND'd together — every quoted
     * value downstream gets attributed to the first matched field.
     */
    _extractInOrIncludesBody(whereClause, fieldName) {
        const startRegex = new RegExp(`${this._escRegex(fieldName)}\\s+(?:INCLUDES|IN)\\s*\\(`, 'i');
        const startMatch = whereClause.match(startRegex);
        if (!startMatch) {
            return null;
        }
        const bodyStart = startMatch.index + startMatch[0].length;
        let inQuote = false;
        for (let i = bodyStart; i < whereClause.length; i++) {
            const ch = whereClause[i];
            if (inQuote) {
                if (ch === '\\' && i + 1 < whereClause.length) {
                    i++;
                } else if (ch === "'") {
                    inQuote = false;
                }
                continue;
            }
            if (ch === "'") {
                inQuote = true;
            } else if (ch === ')') {
                return whereClause.substring(bodyStart, i);
            }
        }
        return null;
    }

    /**
     * Parses a comma-joined sequence of SOQL-quoted strings into an array of unescaped values.
     * Tolerates escaped apostrophes and backslashes inside values (e.g. 'Worker\'s Compensation'
     * → "Worker's Compensation"). Avoids the classic [^']* trap that splits on escaped quotes.
     */
    _parseQuotedSoqlValues(body) {
        const out = [];
        const re = /'((?:[^'\\]|\\.)*)'/g;
        let m;
        while ((m = re.exec(body)) !== null) {
            out.push(this._unescapeSoqlString(m[1]));
        }
        return out;
    }

    async loadQuestions() {
        if (!this.selectedObjectType) {
            this.questions = [];
            return;
        }

        this.isLoadingQuestions = true;
        try {
            const rows = await loadQuestionsByObjectType({ objectType: this.selectedObjectType });
            this.questions = (rows || []).map(row => ({
                ...row,
                answerValue: '',
                answerValues: [],
                answerChecked: false,
                answerRecordId: '',
                selectedRecords: [],
                pickerFilters: row.pickerFilters && row.pickerFilters.criteria ? row.pickerFilters : undefined
            }));
            this.updateGeneratedWhereClause();
        } catch (error) {
            this.showToast('Error', error?.body?.message || error?.message || 'Failed to load questions', 'error');
        } finally {
            this.isLoadingQuestions = false;
        }
    }

    async loadTemplates() {
        const stage = this.lifecycleStage || 'Custom';
        try {
            const [emailResults, smsResults] = await Promise.all([
                this.lifecycleStage
                    ? getEmailTemplatesByLifecycle({ lifecycleStage: this.lifecycleStage })
                    : Promise.resolve([]),
                getSMSTemplates({ folder: stage })
            ]);
            this._setEmailTemplates(emailResults || []);
            this.smsTemplates = smsResults || [];
        } catch (error) {
            console.error('Error loading templates:', error);
        }
    }

    async loadTaskRecordTypeOptions() {
        try {
            const options = await getTaskRecordTypeOptions();
            this.taskRecordTypeOptions = (options || []).map(opt => ({ label: opt.label, value: opt.value }));
        } catch (error) {
            this.taskRecordTypeOptions = [];
        }
    }

    // --- Question answer handlers ---

    handleObjectTypeChange(event) {
        this.selectedObjectType = event.detail.value;
        this.loadQuestions();
    }

    handleNameChange(event) {
        this.automationName = event.target.value;
    }

    // --- Timing handlers (Biz Days + Send Email At) ---

    handleBizDaysChange(event) {
        const raw = event.target.value;
        // Empty input → null (legacy mode); otherwise parse to non-negative integer.
        if (raw === '' || raw === null || raw === undefined) {
            this._bizDaysFromAnchor = null;
        } else {
            const parsed = parseInt(raw, 10);
            this._bizDaysFromAnchor = Number.isNaN(parsed) ? null : Math.max(0, parsed);
        }
    }

    handleExecutionTimeChange(event) {
        const raw = event.detail.value || '';
        this._executionTime = raw ? raw.substring(0, 5) : '09:00';
    }

    /**
     * 96 quarter-hour slots from 12:00 AM to 11:45 PM.
     * value is 24-hour HH:mm (cron-friendly); label is 12-hour h:mm AM/PM (human-friendly).
     */
    get executionTimeLabel() {
        if (this._communicationType === 'Task') {
            return 'Create Task At';
        }
        if (this._communicationType === 'SMS') {
            return 'Send SMS At';
        }
        return 'Send Email At';
    }

    get timeSlotOptions() {
        const options = [];
        for (let h = 0; h < 24; h++) {
            for (let m = 0; m < 60; m += 15) {
                const hh = String(h).padStart(2, '0');
                const mm = String(m).padStart(2, '0');
                const value = `${hh}:${mm}`;
                const period = h < 12 ? 'AM' : 'PM';
                const display12 = h === 0 ? 12 : h > 12 ? h - 12 : h;
                const label = `${display12}:${mm} ${period}`;
                options.push({ label, value });
            }
        }
        return options;
    }

    /**
     * Returns the picked time-of-day as a bare 'HH:mm' string. Apex
     * RI_CommAutomationSaveUtil.parseExecutionTime detects the no-'T' format and
     * composes Execution_Time__c using Date.today() in the user's SF timezone +
     * the picked HH:mm — bypassing convertToUtc's double-shift bug. Critical when
     * the developer's browser TZ doesn't match the SF user's TZ.
     */
    _composeExecutionDateTime() {
        return this._executionTime || '09:00';
    }

    handleTextChange(event) {
        this.updateRow(event.target.dataset.id, { answerValue: event.target.value });
    }

    handleCheckboxChange(event) {
        this.updateRow(event.target.dataset.id, {
            answerChecked: event.target.checked,
            answerValue: event.target.checked ? 'true' : 'false'
        });
    }

    handlePicklistChange(event) {
        this.updateRow(event.target.dataset.id, { answerValue: event.detail.value });
    }

    // Multi-picklist UI: the combobox is a transient picker (always renders with
    // value=""). Picking a value appends it to answerValues. A row of × pills below
    // shows what's currently selected.
    handleMultiPicklistAdd(event) {
        const target = event.target;
        const rowId = target.dataset.id;
        const picked = event.detail.value;
        if (!picked) return;
        const row = this.questions.find(r => String(r.id) === String(rowId));
        if (!row) return;
        const current = row.answerValues || [];
        if (!current.includes(picked)) {
            this.updateRow(rowId, { answerValues: [...current, picked] });
        }
        // Clear the combobox's display imperatively so the "Broker" label doesn't stick
        // around after the pick. The template binds value="", but LWC's reactive diff
        // sees no change ("" → "") and doesn't tell the combobox to refresh its display;
        // the component's internal state has already advanced to the picked value. Writing
        // value="" on the component instance forces it to reset back to the placeholder.
        target.value = '';
    }

    handleMultiPicklistRemove(event) {
        const rowId = event.currentTarget.dataset.rowId;
        const removed = event.currentTarget.dataset.value;
        const row = this.questions.find(r => String(r.id) === String(rowId));
        if (!row) return;
        const current = row.answerValues || [];
        this.updateRow(rowId, { answerValues: current.filter(v => v !== removed) });
    }

    // ---- Custom multi-picklist dropdown (used when option count > 10) ----
    // The native lightning-combobox dropdown panel re-anchors on parent scroll, which
    // resets its scroll position when long lists are scrolled. The custom dropdown is
    // a plain DOM panel whose scroll is fully contained.

    handleCustomMultiPicklistOpen(event) {
        const rowId = event.target.dataset.id;
        if (!rowId) return;
        this._multiPicklistOpenMap = { ...this._multiPicklistOpenMap, [rowId]: true };
    }

    handleCustomMultiPicklistFilter(event) {
        const rowId = event.target.dataset.id;
        if (!rowId) return;
        this._multiPicklistFilters = { ...this._multiPicklistFilters, [rowId]: event.target.value || '' };
        if (!this._multiPicklistOpenMap[rowId]) {
            this._multiPicklistOpenMap = { ...this._multiPicklistOpenMap, [rowId]: true };
        }
    }

    // mousedown (not click) so the option-pick fires before the input's blur closes
    // the panel; otherwise the document-mousedown handler kills the click.
    handleCustomMultiPicklistSelect(event) {
        event.preventDefault();
        const rowId = event.currentTarget.dataset.rowId;
        const picked = event.currentTarget.dataset.value;
        const row = this.questions.find(r => String(r.id) === String(rowId));
        if (!row || !picked) return;
        const current = row.answerValues || [];
        if (!current.includes(picked)) {
            this.updateRow(rowId, { answerValues: [...current, picked] });
        }
        this._closeMultiPicklistRow(rowId);
    }

    _closeMultiPicklistRow(rowId) {
        if (this._multiPicklistOpenMap[rowId]) {
            const next = { ...this._multiPicklistOpenMap };
            delete next[rowId];
            this._multiPicklistOpenMap = next;
        }
        if (this._multiPicklistFilters[rowId]) {
            const next = { ...this._multiPicklistFilters };
            delete next[rowId];
            this._multiPicklistFilters = next;
        }
    }

    _handleDocumentMousedown(event) {
        if (Object.keys(this._multiPicklistOpenMap).length === 0) {
            return;
        }
        // composedPath() crosses the shadow boundary so we can tell whether the click
        // landed inside any of our custom dropdowns; event.target by itself is
        // retargeted to the LWC host on document.
        const path = typeof event.composedPath === 'function' ? event.composedPath() : [];
        const clickedInside = path.some(el => el && el.classList && el.classList.contains('custom-multi-dropdown'));
        if (clickedInside) {
            return;
        }
        this._multiPicklistOpenMap = {};
        this._multiPicklistFilters = {};
    }

    async handlePickerRecordSelected(event) {
        const rowId = event.target.dataset.id;
        const recordId = event.detail.recordId;
        if (!recordId) return;

        const row = this.questions.find(r => String(r.id) === String(rowId));
        if (!row) return;

        if (row.selectedRecords.some(r => r.id === recordId)) return;

        // Fetch the record name from the pickerObjectApiName
        let recordName = recordId;
        try {
            const name = await getRecordName({ recordId, targetObject: row.pickerObjectApiName });
            if (name) {
                recordName = name;
            }
        } catch (e) {
            // Fallback to ID if name fetch fails
        }

        const updated = [...row.selectedRecords, { id: recordId, name: recordName }];
        this.updateRow(rowId, { selectedRecords: updated });

        // Clear the picker input after selection
        const picker = this.template.querySelector(`lightning-record-picker[data-id="${rowId}"]`);
        if (picker) {
            picker.clearSelection();
        }
    }

    handleRemovePickerRecord(event) {
        const rowId = event.currentTarget.dataset.rowId;
        const recordId = event.currentTarget.dataset.recordId;
        const row = this.questions.find(r => String(r.id) === String(rowId));
        if (!row) return;

        const updated = row.selectedRecords.filter(r => r.id !== recordId);
        this.updateRow(rowId, { selectedRecords: updated });
    }

    updateRow(rowId, patch) {
        this.questions = this.questions.map(row => {
            if (String(row.id) !== String(rowId)) {
                return row;
            }
            return { ...row, ...patch };
        });
        this.updateGeneratedWhereClause();
    }

    updateGeneratedWhereClause() {
        const parts = [];
        this.questions.forEach(row => {
            const clause = this.buildClauseFromRow(row);
            if (clause) {
                parts.push(clause);
            }
        });
        this.generatedWhereClause = parts.join(' AND ');
    }

    // Returns true when the running Lifecycle_Stage_Mapping__c prefix already
    // constrains this field. Consulted by buildClauseFromRow to avoid emitting a
    // duplicate predicate, and by groupedQuestions to flag the row as locked.
    _isFieldLockedByMapping(fieldName) {
        if (!fieldName) return false;
        const mapping = this.lifecycleAutoFilter;
        if (!mapping || !mapping.whereClause) return false;
        return extractLockedFields(mapping.whereClause).has(fieldName);
    }

    buildClauseFromRow(row) {
        if (!row?.fieldName) {
            return '';
        }
        // If this question's field is constrained by the active mapping prefix,
        // skip emission — the prefix already AND's the predicate into the merged
        // where clause and re-emitting it here would duplicate it (the bug we
        // are fixing).
        if (this._isFieldLockedByMapping(row.fieldName)) {
            return '';
        }
        const type = (row.type || 'Text').toLowerCase();

        if (type === 'multi picklist') {
            const values = row.answerValues || [];
            if (!values.length) {
                return '';
            }
            // INCLUDES only for genuine MULTIPICKLIST fields; for single-value picklist fields
            // configured with multi-select pill UX, use IN (INCLUDES throws MALFORMED_QUERY at runtime).
            const operator = row.isFieldMultiPicklist ? 'INCLUDES' : 'IN';
            return `${row.fieldName} ${operator} (${values.map(v => `'${this.esc(v)}'`).join(', ')})`;
        }
        if (type === 'checkbox') {
            return row.answerValue ? `${row.fieldName} = ${row.answerChecked ? 'true' : 'false'}` : '';
        }
        if (type === 'number' || type === 'date') {
            return row.answerValue ? `${row.fieldName} = ${row.answerValue}` : '';
        }
        if (type === 'picker') {
            const records = row.selectedRecords || [];
            if (records.length === 0) return '';
            if (records.length === 1) return `${row.fieldName} = '${this.esc(records[0].id)}'`;
            return `${row.fieldName} IN (${records.map(r => `'${this.esc(r.id)}'`).join(', ')})`;
        }
        return row.answerValue ? `${row.fieldName} = '${this.esc(row.answerValue)}'` : '';
    }

    esc(value) {
        return String(value || '').replace(/'/g, "\\'");
    }

    // --- Communication config handlers ---

    handleEmailTemplateChange(event) {
        this.emailTemplateId = event.detail.value;
    }
    handleEmailSenderTypeChange(event) {
        this.emailSenderType = event.detail.value;
    }
    handleEmailRecipientTypeChange(event) {
        this.emailRecipientType = event.detail.value;
    }
    handleEmailContactFieldChange(event) {
        this.emailContactField = event.target.value;
    }
    handleSMSTemplateChange(event) {
        this.smsTemplate = event.detail.value;
    }
    handleSMSRecipientTypeChange(event) {
        this.smsRecipientType = event.detail.value;
    }
    handleSMSCustomMessageChange(event) {
        this.smsCustomMessage = event.target.value;
    }
    handleTaskSubjectChange(event) {
        this.taskSubject = event.target.value;
    }
    handleTaskTypeChange(event) {
        this.taskType = event.detail.value;
    }
    handleTaskPriorityChange(event) {
        this.taskPriority = event.detail.value;
    }
    handleTaskAssigneeTypeChange(event) {
        this.taskAssigneeType = event.detail.value;
        // Clear the queue selection when switching away from Queue — prevents stale Id from
        // persisting on save and creating tasks owned by a queue the user didn't intend.
        if (this.taskAssigneeType !== 'Queue') {
            this.taskAssigneeQueue = '';
        }
    }
    handleTaskAssigneeQueueChange(event) {
        this.taskAssigneeQueue = event.detail.value;
    }
    handleTaskDescriptionChange(event) {
        this.taskDescription = event.target.value;
    }

    handleOpenDueDateModal() {
        this.showDueDateModal = true;
        // Refresh the modal's internal state so edit/clone values load correctly.
        Promise.resolve().then(() => {
            const modal = this.template.querySelector('c-ri_-task-due-date-modal');
            if (modal && modal.refreshValues) {
                modal.refreshValues();
            }
        });
    }

    handleDueDateModalApply(event) {
        const detail = event.detail || {};
        this.taskDueDateValue = detail.dueDateValue || '';
        this.taskDueDateLiteral = detail.dueDateLiteral || '';
        this.taskDynamicDays = detail.dynamicDays || '';
        this.showDueDateModal = false;
    }

    handleDueDateModalCancel() {
        this.showDueDateModal = false;
    }

    // --- Preview handlers ---

    async handlePreviewEmail() {
        if (!this.emailTemplateId) return;

        this.isLoadingPreview = true;
        this.showPreviewModal = true;
        this.previewTitle = 'Email Template Preview';
        this.previewBody = '';

        try {
            const result = await getEmailTemplatePreview({
                templateId: this.emailTemplateId,
                recordId: null,
                recipientType: this.emailRecipientType || 'Primary Contact',
                senderType: this.emailSenderType || 'DoNotReply'
            });
            this.previewTitle = result?.subject || 'Email Template Preview';
            this.previewBody = result?.body || 'No preview content available.';
        } catch (error) {
            this.previewBody = 'Unable to load preview.';
        } finally {
            this.isLoadingPreview = false;
        }
    }

    async handlePreviewSMS() {
        if (!this.smsTemplate) return;

        this.isLoadingPreview = true;
        this.showPreviewModal = true;
        this.previewTitle = 'SMS Template Preview';
        this.previewBody = '';

        try {
            const preview = await getSMSTemplatePreviewWithRecipient({
                templateId: this.smsTemplate,
                recordId: null,
                recipientType: this.smsRecipientType || 'Primary Contact'
            });
            this.previewBody = preview || 'No preview content available.';
        } catch (error) {
            this.previewBody = 'Unable to load preview.';
        } finally {
            this.isLoadingPreview = false;
        }
    }

    handleClosePreview() {
        this.showPreviewModal = false;
        this.previewTitle = '';
        this.previewBody = '';
    }

    // --- Template builder handlers ---

    get isEmailTemplateActionDisabled() {
        // Edit / Delete are no-ops without a selected template, and editing while
        // the drawer is in View mode would be confusing.
        return !this.emailTemplateId || this.isFormDisabled;
    }

    handleCreateEmailTemplate() {
        this.dispatchEvent(new CustomEvent('createemailtemplate', {
            detail: {
                recipientType: this.emailRecipientType,
                targetObjectType: this.selectedObjectType,
                lifecycleStage: this._lifecycleStage
            }
        }));
    }

    handleEditEmailTemplate() {
        if (!this.emailTemplateId) return;
        // Layout opens the builder modal in edit mode using this templateId.
        this.dispatchEvent(new CustomEvent('editemailtemplate', {
            detail: {
                templateId: this.emailTemplateId,
                recipientType: this.emailRecipientType,
                targetObjectType: this.selectedObjectType,
                lifecycleStage: this._lifecycleStage
            }
        }));
    }

    async handleDeleteEmailTemplate() {
        if (!this.emailTemplateId) return;
        try {
            // Pre-check: which automations currently reference this template? If any,
            // we block the deletion outright and show the offending list — admins
            // must reassign/stop those automations first. This mirrors the Apex
            // safety check, but lets us show a useful UI before the delete fires.
            const rows = await getAutomationsUsingTemplate({ templateId: this.emailTemplateId });
            if (rows && rows.length > 0) {
                this.emailTemplateInUseAutomations = rows;
                this.showEmailTemplateInUseModal = true;
                return;
            }
            this.showDeleteEmailTemplateConfirm = true;
        } catch (error) {
            const msg = (error && error.body && error.body.message) || 'Unable to check template usage';
            this._showToast('Error', msg, 'error');
        }
    }

    handleCloseDeleteEmailTemplate() {
        this.showDeleteEmailTemplateConfirm = false;
    }

    handleCloseEmailTemplateInUseModal() {
        this.showEmailTemplateInUseModal = false;
        this.emailTemplateInUseAutomations = [];
    }

    async handleConfirmDeleteEmailTemplate() {
        const deletedId = this.emailTemplateId;
        if (!deletedId) {
            this.showDeleteEmailTemplateConfirm = false;
            return;
        }
        try {
            await deleteEmailTemplateApex({ templateId: deletedId });
            // Drop the deleted entry locally so the combobox updates immediately
            // without a full reload round-trip.
            this._setEmailTemplates(this.emailTemplates.filter(t => t.value !== deletedId));
            this.emailTemplateId = '';
            this.showDeleteEmailTemplateConfirm = false;
            this._showToast('Success', 'Email template deleted.', 'success');
        } catch (error) {
            const msg = (error && error.body && error.body.message) || 'Failed to delete email template';
            this.showDeleteEmailTemplateConfirm = false;
            this._showToast('Error', msg, 'error');
        }
    }

    _showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleCreateSmsTemplate() {
        this.dispatchEvent(new CustomEvent('createsmstemplate', {
            detail: {
                recipientType: this.smsRecipientType,
                targetObjectType: this.selectedObjectType,
                lifecycleStage: this._lifecycleStage
            }
        }));
    }

    // --- SMS template Edit / Delete (mirror of email-side handlers above) ---

    get isSmsTemplateActionDisabled() {
        return !this.smsTemplate || this.isFormDisabled;
    }

    handleEditSmsTemplate() {
        if (!this.smsTemplate) return;
        this.dispatchEvent(new CustomEvent('editsmstemplate', {
            detail: {
                templateId: this.smsTemplate,
                recipientType: this.smsRecipientType,
                targetObjectType: this.selectedObjectType,
                lifecycleStage: this._lifecycleStage
            }
        }));
    }

    async handleDeleteSmsTemplate() {
        if (!this.smsTemplate) return;
        try {
            const rows = await getAutomationsUsingSmsTemplate({ templateId: this.smsTemplate });
            if (rows && rows.length > 0) {
                this.smsTemplateInUseAutomations = rows;
                this.showSmsTemplateInUseModal = true;
                return;
            }
            this.showDeleteSmsTemplateConfirm = true;
        } catch (error) {
            const msg = (error && error.body && error.body.message) || 'Unable to check template usage';
            this._showToast('Error', msg, 'error');
        }
    }

    handleCloseDeleteSmsTemplate() {
        this.showDeleteSmsTemplateConfirm = false;
    }

    handleCloseSmsTemplateInUseModal() {
        this.showSmsTemplateInUseModal = false;
        this.smsTemplateInUseAutomations = [];
    }

    async handleConfirmDeleteSmsTemplate() {
        const deletedId = this.smsTemplate;
        if (!deletedId) {
            this.showDeleteSmsTemplateConfirm = false;
            return;
        }
        try {
            await deleteSmsTemplateApex({ templateId: deletedId });
            // Drop the deleted entry locally so the combobox updates immediately.
            this.smsTemplates = (this.smsTemplates || []).filter(t => t.value !== deletedId);
            this.smsTemplate = '';
            this.showDeleteSmsTemplateConfirm = false;
            this._showToast('Success', 'SMS template deleted.', 'success');
        } catch (error) {
            const msg = (error && error.body && error.body.message) || 'Failed to delete SMS template';
            this.showDeleteSmsTemplateConfirm = false;
            this._showToast('Error', msg, 'error');
        }
    }

    @api
    async onEmailTemplateCreated(templateId) {
        await this.loadTemplates();
        if (templateId) {
            this.emailTemplateId = templateId;
        }
    }

    @api
    async onSmsTemplateCreated(detail) {
        if (detail?.templateId && detail?.templateName) {
            const newTemplate = {
                value: detail.templateId,
                label: detail.templateName,
                body: detail.body || ''
            };
            const existingIndex = this.smsTemplates.findIndex(t => t.value === newTemplate.value);
            if (existingIndex >= 0) {
                this.smsTemplates[existingIndex] = newTemplate;
            } else {
                this.smsTemplates = [...this.smsTemplates, newTemplate];
            }
            this.smsTemplates.sort((a, b) => a.label.localeCompare(b.label));
            this.smsTemplate = detail.templateId;
        } else {
            await this.loadTemplates();
        }
    }

    renderedCallback() {
        if (this.showPreviewModal && this.previewBody && !this.isLoadingPreview) {
            const container = this.template.querySelector('.preview-content');
            if (container) {
                container.innerHTML = this.previewBody;
            }
        }
    }

    // --- Save ---

    async handleSave() {
        if (!this.automationName || !this.automationName.trim()) {
            this.showToast('Missing field', 'Automation Name is required.', 'error');
            return;
        }

        // mergeAutoFilter below requires the filter cache; the showDrawer setter
        // already kicks off hydration but we await here so a fast-clicker never
        // saves with a cold cache.
        await hydrateLifecycleFilters();
        this._filtersHydrated = true;

        if (!this.enableEmail && !this.enableSMS && !this.enableTask) {
            this.showToast('Missing configuration', 'Enable at least one communication type.', 'error');
            return;
        }

        this.isSaving = true;
        try {
            const automationData = {
                automationName: this.automationName.trim(),
                targetObject: this.selectedObjectType,
                lifecycleStage: this.lifecycleStage,
                period: this.period,
                subMenu: this.subMenu,
                scheduleFrequency: 'Daily',
                executionTime: this._composeExecutionDateTime(),
                bizDaysFromAnchor: this._bizDaysFromAnchor,
                isActive: true,
                description: '',
                ownerId: userId,
                // Drawer-created automations are tagged as 'System Automation' for now.
                // 'Custom' wiring (with targeting/agency UI) is parked for a follow-up.
                automationType: 'System Automation',
                targetAgencies: this._targetAgenciesCsv,
                targetProducers: this._targetProducersCsv,
                whereClause: mergeAutoFilter(
                    this.generatedWhereClause,
                    this._lifecycleStage,
                    this._period,
                    this._subMenu,
                    this.selectedObjectType
                ),

                enableEmail: this.enableEmail,
                emailTemplateId: this.emailTemplateId,
                emailSenderType: this.emailSenderType,
                emailRecipientType: this.emailRecipientType,
                emailContactField: this.emailContactField,

                enableSMS: this.enableSMS,
                smsTemplate: this.smsTemplate,
                smsRecipientType: this.smsRecipientType,
                smsCustomMessage: this.smsCustomMessage,

                enableTask: this.enableTask,
                taskSubject: this.taskSubject,
                taskType: this.taskType,
                taskPriority: this.taskPriority,
                taskAssigneeType: this.taskAssigneeType,
                taskAssigneeQueue: this.taskAssigneeQueue,
                taskDescription: this.taskDescription,
                taskDueDateValue: this.taskDueDateValue,
                taskDueDateLiteral: this.taskDueDateLiteral,
                taskDynamicDays: this.taskDynamicDays
            };

            let automationId;
            if (this.isEditMode && this._editingAutomationId) {
                automationId = await updateAutomation({
                    automationId: this._editingAutomationId,
                    automationData
                });
                this.showToast('Success', 'Automation updated successfully!', 'success');
            } else {
                automationId = await saveAutomation({ automationData });
                this.showToast('Success', 'Automation created successfully!', 'success');
            }
            this.dispatchEvent(new CustomEvent('automationcreated', { detail: { automationId: automationId || this._editingAutomationId } }));
            this.handleClose();
        } catch (error) {
            this.showToast('Error', error?.body?.message || error?.message || 'Failed to create automation.', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick() {
        this.handleClose();
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
