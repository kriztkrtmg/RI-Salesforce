import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import userId from '@salesforce/user/Id';

import loadQuestionsByObjectType from '@salesforce/apex/RI_LifecycleQuestionAnswerController.loadQuestionsByObjectType';
import saveAutomation from '@salesforce/apex/RI_CommAutomationCoreController.saveAutomation';
import updateAutomation from '@salesforce/apex/RI_CommAutomationCoreController.updateAutomation';
import loadAutomation from '@salesforce/apex/RI_CommAutomationCoreController.loadAutomation';
import getEmailTemplatesByLifecycle from '@salesforce/apex/RI_CommAutomationOptionsController.getEmailTemplatesByLifecycle';
import getSMSTemplates from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplates';
import getEmailTemplatePreview from '@salesforce/apex/RI_OnboardingSequenceController.getEmailTemplatePreview';
import getSMSTemplatePreviewWithRecipient from '@salesforce/apex/RI_CommAutomationOptionsController.getSMSTemplatePreviewWithRecipient';
import getRecordName from '@salesforce/apex/RI_CommAutomationDashboardController.getRecordName';
import getQueueOptions from '@salesforce/apex/RI_CommAutomationLoadHelper.getQueueOptions';
import getTaskRecordTypeOptions from '@salesforce/apex/RI_CommAutomationTaskHelper.getTaskRecordTypeOptions';

import SENDER_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Sender_Type__c';
import RECIPIENT_TYPE_FIELD from '@salesforce/schema/Email_Automation__c.Recipient_Type__c';
import SMS_RECIPIENT_TYPE_FIELD from '@salesforce/schema/SMS_Automation__c.Recipient_Type__c';
import TASK_PRIORITY_FIELD from '@salesforce/schema/Task_Automation__c.Task_Priority__c';
import TASK_TYPE_FIELD from '@salesforce/schema/Task.Type';
import ASSIGNEE_TYPE_FIELD from '@salesforce/schema/Task_Automation__c.Assignee_Type__c';

import { getLifecycleAutoFilter, mergeAutoFilter, stripAutoFilter } from './lifecycleAutoFilter';

export default class RiLifecycleAutomationDrawer extends LightningElement {
    _showDrawer = false;
    _editingAutomationId = null;
    @track isViewMode = false;
    @track isEditMode = false;
    @track isCloneMode = false;
    @track isLoadingAutomation = false;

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
        }
    }

    // Left panel state
    @track selectedObjectType = 'VRNA__Policy__c';
    @track automationName = '';
    @track questions = [];
    @track isLoadingQuestions = false;
    @track generatedWhereClause = '';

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

    async connectedCallback() {
        await this.loadTaskRecordTypeOptions();
        await this.loadQuestions();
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
            { label: 'CSR', value: 'CSR' },
            { label: 'Owner', value: 'Owner' },
            { label: 'Custom Field', value: 'Custom Field' }
        ];
    }

    get emailTemplateOptions() {
        return this.emailTemplates.map(t => ({ label: t.label, value: t.value }));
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
        return getLifecycleAutoFilter(this.lifecycleStage, this.period, this.selectedObjectType);
    }

    get hasLifecycleAutoFilter() {
        return Boolean(this.lifecycleAutoFilter);
    }

    /**
     * The exact where clause that will be persisted on save — user's conditions
     * ANDed with any lifecycle auto-filter. Drives the Generated Where Clause
     * preview so the user sees exactly what runs.
     */
    get mergedWhereClausePreview() {
        return mergeAutoFilter(
            this.generatedWhereClause,
            this._lifecycleStage,
            this._period,
            this.selectedObjectType
        );
    }

    get hasMergedWhereClausePreview() {
        return Boolean(this.mergedWhereClausePreview && this.mergedWhereClausePreview.trim());
    }

    get groupedQuestions() {
        const groups = [];
        const groupMap = new Map();

        this.questions.forEach(row => {
            const key = row.header || 'Other';
            if (!groupMap.has(key)) {
                const group = { header: key, questions: [] };
                groupMap.set(key, group);
                groups.push(group);
            }

            const isPicklistType = row.isPicklist || row.isMultiPicklist;
            let pills = [];
            if (isPicklistType && row.picklistValues) {
                const type = (row.type || '').toLowerCase();
                pills = row.picklistValues.map(opt => {
                    const selected = type === 'multi picklist'
                        ? (row.answerValues || []).includes(opt.value)
                        : row.answerValue === opt.value;
                    return {
                        label: opt.label,
                        value: opt.value,
                        pillClass: selected ? 'pill pill--selected' : 'pill'
                    };
                });
            }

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
                pills,
                sanitizedFilters: isValidPicker && row.pickerFilters && Object.keys(row.pickerFilters).length > 0
                    ? row.pickerFilters
                    : undefined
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

        // Email config
        this.emailTemplateId = '';
        this.emailSenderType = 'DoNotReply';
        this.emailRecipientType = 'Primary Contact';
        this.emailContactField = '';
        this.emailTemplateWarning = '';
        this.emailTemplates = [];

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

        // Mode
        this._editingAutomationId = null;
        this.isViewMode = false;
        this.isEditMode = false;
        this.isCloneMode = false;
        this.isLoadingAutomation = false;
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
            const data = await loadAutomation({ automationId });

            // Basic fields
            this.automationName = data.automationName || '';
            this.selectedObjectType = data.targetObject || 'VRNA__Policy__c';
            this._lifecycleStage = data.lifecycleStage || '';
            this._period = data.period || '';
            this._subMenu = data.subMenu || '';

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
            // Strip the auto-applied lifecycle filter first so the user sees only
            // their own conditions; it will be re-prepended automatically on save.
            await this.loadTemplates();
            await this.loadQuestions();
            const userOnlyClause = stripAutoFilter(
                data.whereClause || '',
                this._lifecycleStage,
                this._period,
                this.selectedObjectType
            );
            this._parseWhereClauseIntoAnswers(userOnlyClause);
            this.generatedWhereClause = userOnlyClause;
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

            // Multi picklist: Field INCLUDES ('val1', 'val2')
            const includesRegex = new RegExp(`${this._escRegex(field)}\\s+INCLUDES\\s*\\(([^)]+)\\)`, 'i');
            const includesMatch = whereClause.match(includesRegex);
            if (includesMatch && (type === 'multi picklist')) {
                const values = includesMatch[1].match(/'([^']*)'/g)?.map(v => v.replace(/'/g, '')) || [];
                return { ...row, answerValues: values };
            }

            // Picker multi: Field IN ('id1', 'id2')
            const inRegex = new RegExp(`${this._escRegex(field)}\\s+IN\\s*\\(([^)]+)\\)`, 'i');
            const inMatch = whereClause.match(inRegex);
            if (inMatch && type === 'picker') {
                const ids = inMatch[1].match(/'([^']*)'/g)?.map(v => v.replace(/'/g, '')) || [];
                return { ...row, selectedRecords: ids.map(id => ({ id, name: id })), answerValue: ids[0] || '' };
            }

            // Single value: Field = 'value' or Field = value
            const eqRegex = new RegExp(`${this._escRegex(field)}\\s*=\\s*(?:'([^']*)'|(\\S+))`, 'i');
            const eqMatch = whereClause.match(eqRegex);
            if (eqMatch) {
                const val = eqMatch[1] !== undefined ? eqMatch[1] : eqMatch[2];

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
            this.emailTemplates = emailResults || [];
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

    handleMultiPicklistChange(event) {
        this.updateRow(event.target.dataset.id, { answerValues: event.detail.value || [] });
    }

    handlePillClick(event) {
        const rowId = event.currentTarget.dataset.rowId;
        const pillValue = event.currentTarget.dataset.value;
        const row = this.questions.find(r => String(r.id) === String(rowId));
        if (!row) return;

        const type = (row.type || '').toLowerCase();
        if (type === 'multi picklist') {
            const current = row.answerValues || [];
            const updated = current.includes(pillValue)
                ? current.filter(v => v !== pillValue)
                : [...current, pillValue];
            this.updateRow(rowId, { answerValues: updated });
        } else {
            const newValue = row.answerValue === pillValue ? '' : pillValue;
            this.updateRow(rowId, { answerValue: newValue });
        }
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

    buildClauseFromRow(row) {
        if (!row?.fieldName) {
            return '';
        }
        const type = (row.type || 'Text').toLowerCase();

        if (type === 'multi picklist') {
            const values = row.answerValues || [];
            return values.length
                ? `${row.fieldName} INCLUDES (${values.map(v => `'${this.esc(v)}'`).join(', ')})`
                : '';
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

    handleCreateEmailTemplate() {
        this.dispatchEvent(new CustomEvent('createemailtemplate', {
            detail: {
                recipientType: this.emailRecipientType,
                targetObjectType: this.selectedObjectType,
                lifecycleStage: this._lifecycleStage
            }
        }));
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
                executionTime: new Date().toISOString(),
                isActive: true,
                description: '',
                ownerId: userId,
                automationType: 'Custom',
                targetAgencies: '',
                targetProducers: '',
                whereClause: mergeAutoFilter(
                    this.generatedWhereClause,
                    this._lifecycleStage,
                    this._period,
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
