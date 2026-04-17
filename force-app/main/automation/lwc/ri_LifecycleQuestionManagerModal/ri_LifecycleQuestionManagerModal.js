import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import loadQuestionAdmin from '@salesforce/apex/RI_LifecycleQuestionAnswerController.loadQuestionAdmin';
import saveQuestionDefinition from '@salesforce/apex/RI_LifecycleQuestionAnswerController.saveQuestionDefinition';

export default class RiLifecycleQuestionManagerModal extends LightningElement {
    _showModal = false;

    @track isLoading = false;
    @track isSaving = false;
    @track questions = [];
    @track selectedQuestionId = null;

    @track selectedObjectType = '';

    @track header = '';
    @track objectType = '';
    @track fieldName = '';
    @track label = '';
    @track type = 'Text';
    @track isActive = true;
    @track sortOrder = '';
    @track picklistValuesText = '';
    @track pickerConditionJson = '';

    objectTypeOptions = [
        { label: 'Policy', value: 'VRNA__Policy__c' },
        { label: 'Account', value: 'Account' },
        { label: 'Policy Change', value: 'VRNA__Change_Request_Endorsement__c' }
    ];

    typeOptions = [
        { label: 'Text', value: 'Text' },
        { label: 'Picklist', value: 'Picklist' },
        { label: 'Multi Picklist', value: 'Multi Picklist' },
        { label: 'Picker', value: 'Picker' },
        { label: 'Checkbox', value: 'Checkbox' },
        { label: 'Number', value: 'Number' },
        { label: 'Date', value: 'Date' }
    ];

    @api
    get showModal() {
        return this._showModal;
    }
    set showModal(value) {
        this._showModal = Boolean(value);
        if (this._showModal && this.selectedObjectType) {
            this.loadData();
        }
    }

    get hasQuestions() {
        return this.questions.length > 0;
    }

    get isFormDisabled() {
        return this.isLoading || this.isSaving || !this.selectedObjectType;
    }

    get formTitle() {
        return this.selectedQuestionId ? 'Edit Question' : 'New Question';
    }

    get pickerConditionPlaceholder() {
        return '{"criteria":[{"fieldPath":"IsActive","operator":"eq","value":true}]}';
    }

    get showPicklistValues() {
        return this.type === 'Picklist' || this.type === 'Multi Picklist';
    }

    get modalTitle() {
        const selected = this.objectTypeOptions.find(opt => opt.value === this.selectedObjectType);
        const objectLabel = selected ? selected.label : '';
        return objectLabel ? `Manage Questions — ${objectLabel}` : 'Manage Lifecycle Questions';
    }

    handleObjectTypeChange(event) {
        this.selectedObjectType = event.detail.value;
        this.questions = [];
        this.selectedQuestionId = null;
        this.createNewQuestion();
        this.loadData();
    }

    async loadData() {
        if (!this.selectedObjectType) {
            this.questions = [];
            return;
        }

        this.isLoading = true;
        try {
            const result = await loadQuestionAdmin({ objectType: this.selectedObjectType });
            this.questions = (result?.questions || []).map(row => this.normalizeRow(row));
            if (!this.selectedQuestionId && this.questions.length > 0) {
                this.selectQuestion(this.questions[0]);
            }
            if (!this.selectedQuestionId && this.questions.length === 0) {
                this.createNewQuestion();
            }
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    normalizeRow(row) {
        return {
            ...row,
            sortOrder: row.sortOrder ?? '',
            picklistValuesText: row.picklistValuesText || '',
            pickerConditionJson: row.pickerConditionJson || '',
            statusLabel: row.isActive ? 'Active' : 'Inactive',
            rowClass: this.getRowClass(row)
        };
    }

    createNewQuestion() {
        this.selectedQuestionId = null;
        this.header = '';
        this.objectType = this.selectedObjectType || '';
        this.fieldName = '';
        this.label = '';
        this.type = 'Text';
        this.isActive = true;
        this.sortOrder = '';
        this.picklistValuesText = '';
        this.pickerConditionJson = '';
    }

    selectQuestion(question) {
        if (!question) {
            return;
        }
        this.selectedQuestionId = question.id;
        this.header = question.header || '';
        this.objectType = question.objectType || '';
        this.fieldName = question.fieldName || '';
        this.label = question.label || '';
        this.type = question.type || 'Text';
        this.isActive = question.isActive !== false;
        this.sortOrder = question.sortOrder ?? '';
        this.picklistValuesText = question.picklistValuesText || '';
        this.pickerConditionJson = question.pickerConditionJson || '';
        this.questions = this.questions.map(row => ({
            ...row,
            rowClass: this.getRowClass(row)
        }));
    }

    handleRowClick(event) {
        const rowId = event.currentTarget.dataset.id;
        const question = this.questions.find(row => String(row.id) === String(rowId));
        if (question) {
            this.selectQuestion(question);
        }
    }

    handleNewQuestion() {
        this.createNewQuestion();
        this.questions = this.questions.map(row => ({
            ...row,
            rowClass: this.getRowClass(row)
        }));
    }

    handleFieldChange(event) {
        const { name, value, checked, type } = event.target;
        if (name === 'isActive') {
            this.isActive = checked;
            return;
        }
        if (name === 'sortOrder') {
            this.sortOrder = value;
            return;
        }
        this[name] = value;
    }

    async handleSave() {
        if (!this.header.trim()) {
            this.showToast('Missing field', 'Header is required.', 'error');
            return;
        }
        if (!this.objectType.trim()) {
            this.showToast('Missing field', 'Object Type is required.', 'error');
            return;
        }
        if (!this.fieldName.trim()) {
            this.showToast('Missing field', 'Field Name is required.', 'error');
            return;
        }

        this.isSaving = true;
        try {
            const saved = await saveQuestionDefinition({
                input: {
                    id: this.selectedQuestionId,
                    header: this.header.trim(),
                    objectType: this.objectType.trim(),
                    fieldName: this.fieldName.trim(),
                    label: this.label?.trim() || '',
                    type: this.type,
                    isActive: this.isActive,
                    sortOrder: this.sortOrder === '' || this.sortOrder === null ? null : Number(this.sortOrder),
                    picklistValuesText: this.picklistValuesText || '',
                    pickerConditionJson: this.pickerConditionJson || ''
                }
            });

            this.showToast('Saved', `${saved.header} was saved.`, 'success');
            await this.loadData();
            this.selectedQuestionId = saved.id;
            const selected = this.questions.find(row => String(row.id) === String(saved.id));
            if (selected) {
                this.selectQuestion(selected);
            }
            this.dispatchEvent(new CustomEvent('saved', { detail: { id: saved.id } }));
        } catch (error) {
            this.showToast('Save failed', this.getErrorMessage(error), 'error');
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

    getErrorMessage(error) {
        return error?.body?.message || error?.message || 'Unknown error';
    }

    getRowClass(row) {
        const baseClass = 'questions-modal-list-item';
        return String(row?.id) === String(this.selectedQuestionId)
            ? `${baseClass} questions-modal-list-item--selected`
            : baseClass;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
