import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import loadFramework from '@salesforce/apex/RI_LifecycleQuestionAnswerController.loadFramework';
import saveFramework from '@salesforce/apex/RI_LifecycleQuestionAnswerController.saveFramework';

export default class RiLifecycleQuestionAnswerFramework extends LightningElement {
    _automationId;
    _hasConnected = false;

    @api
    get automationId() {
        return this._automationId;
    }
    set automationId(value) {
        this._automationId = value;
        if (this._hasConnected) {
            this.loadData();
        }
    }

    @api
    get recordId() {
        return this._automationId;
    }
    set recordId(value) {
        this._automationId = value;
        if (this._hasConnected) {
            this.loadData();
        }
    }

    @track isLoading = false;
    @track isSaving = false;
    @track automationName = '';
    @track targetObject = '';
    @track existingWhereClause = '';
    @track generatedWhereClause = '';
    @track questions = [];
    @api showActions = false;
    @api showCard = false;
    @api panelTitle = 'Question Answer Framework';

    connectedCallback() {
        this._hasConnected = true;
        this.loadData();
    }

    async loadData() {
        if (!this._automationId) {
            this.questions = [];
            return;
        }

        this.isLoading = true;
        try {
            const result = await loadFramework({ automationId: this._automationId });
            this.automationName = result?.automationName || '';
            this.targetObject = result?.targetObject || '';
            this.existingWhereClause = result?.existingWhereClause || '';
            this.questions = this.normalizeQuestions(result?.questions || []);
            this.updateGeneratedWhereClause();
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    normalizeQuestions(rows) {
        return rows.map(row => ({
            ...row,
            answerValue: row.value || '',
            answerValues: Array.isArray(row.values) ? row.values : [],
            answerChecked: row.value === true || row.value === 'true',
            answerRecordId: '',
            pickerFilters: row.pickerFilters || null
        }));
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
            return values.length ? `${row.fieldName} INCLUDES (${values.map(v => `'${this.escapeSingleQuotes(v)}'`).join(', ')})` : '';
        }

        if (type === 'checkbox') {
            return row.answerValue === '' || row.answerValue === null
                ? ''
                : `${row.fieldName} = ${row.answerChecked ? 'true' : 'false'}`;
        }

        if (type === 'number' || type === 'date') {
            return row.answerValue ? `${row.fieldName} = ${row.answerValue}` : '';
        }

        if (type === 'picker') {
            const value = row.answerRecordId || row.answerValue;
            return value ? `${row.fieldName} = '${this.escapeSingleQuotes(value)}'` : '';
        }

        return row.answerValue ? `${row.fieldName} = '${this.escapeSingleQuotes(row.answerValue)}'` : '';
    }

    handleTextChange(event) {
        const rowId = event.target.dataset.id;
        this.updateRow(rowId, { answerValue: event.target.value });
    }

    handleCheckboxChange(event) {
        const rowId = event.target.dataset.id;
        this.updateRow(rowId, {
            answerChecked: event.target.checked,
            answerValue: event.target.checked ? 'true' : 'false'
        });
    }

    handlePicklistChange(event) {
        const rowId = event.target.dataset.id;
        this.updateRow(rowId, { answerValue: event.detail.value });
    }

    handleMultiPicklistChange(event) {
        const rowId = event.target.dataset.id;
        this.updateRow(rowId, { answerValues: event.detail.value || [] });
    }

    handleRecordSelected(event) {
        const rowId = event.target.dataset.id;
        this.updateRow(rowId, {
            answerRecordId: event.detail.recordId,
            answerValue: event.detail.recordId
        });
    }

    updateRow(rowId, patch) {
        this.questions = this.questions.map(row => {
            if (String(row.id) !== String(rowId)) {
                return row;
            }

            const updated = { ...row, ...patch };
            if (patch.answerValue !== undefined && (updated.type || '').toLowerCase() !== 'multi picklist') {
                updated.answerValues = updated.answerValues || [];
            }
            if (patch.answerValues !== undefined && (updated.type || '').toLowerCase() === 'multi picklist') {
                updated.answerValue = '';
            }
            return updated;
        });
        this.updateGeneratedWhereClause();
    }

    async handleSave() {
        if (!this._automationId) {
            this.showToast('Missing automation', 'Select an automation before saving.', 'error');
            return;
        }

        const answers = this.questions
            .map(row => ({
                questionId: String(row.id),
                value: row.answerValue,
                values: row.answerValues,
                recordId: row.answerRecordId
            }))
            .filter(answer => {
                const hasValues = Array.isArray(answer.values) && answer.values.length > 0;
                return Boolean(answer.value) || Boolean(answer.recordId) || hasValues;
            });

        this.isSaving = true;
        try {
            const result = await saveFramework({
                automationId: this._automationId,
                answers
            });
            this.existingWhereClause = result?.whereClause || '';
            this.generatedWhereClause = result?.whereClause || this.generatedWhereClause;
            this.showToast('Saved', 'Lifecycle responses were saved to the automation.', 'success');
        } catch (error) {
            this.showToast('Save failed', this.getErrorMessage(error), 'error');
        } finally {
            this.isSaving = false;
        }
    }

    async handleRefresh() {
        await this.loadData();
    }

    @api
    async saveAnswers() {
        await this.handleSave();
    }

    @api
    async refreshAnswers() {
        await this.handleRefresh();
    }

    get hasQuestions() {
        return this.questions.length > 0;
    }

    get saveDisabled() {
        return this.isLoading || this.isSaving || !this.hasQuestions;
    }

    get frameworkSubtitle() {
        return this.targetObject ? `${this.targetObject} questions` : 'Lifecycle questions';
    }

    getErrorMessage(error) {
        return error?.body?.message || error?.message || 'Unknown error';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    escapeSingleQuotes(value) {
        return String(value || '').replace(/'/g, "\\'");
    }
}
