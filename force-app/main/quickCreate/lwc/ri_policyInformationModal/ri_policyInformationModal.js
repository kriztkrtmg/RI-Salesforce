/**
 * Policy Information modal – New Policy / Won Policy tabs per Figma design.
 * Fires savenewpolicy (with newPolicyId) when Save is clicked on New Policy tab,
 * savewonpolicy on Won Policy tab.
 *
 * @module ri_policyInformationModal
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import ACCOUNT_PRIMARY_PRODUCER_FIELD from '@salesforce/schema/Account.VRNA__Primary_Producer__c';
import ACCOUNT_MANAGER_FIELD from '@salesforce/schema/Account.VRNA__Account_Manager__c';
import ACCOUNT_SHIPPING_STATE_FIELD from '@salesforce/schema/Account.ShippingStateCode';
import USER_ID from '@salesforce/user/Id';
import createPolicy from '@salesforce/apex/RI_QuickCreateController.createPolicy';
import createWonPolicy from '@salesforce/apex/RI_QuickCreateController.createWonPolicy';
import createChildPolicies from '@salesforce/apex/RI_QuickCreateController.createChildPolicies';
import getLoggedInUserEmployeeInfo from '@salesforce/apex/RI_QuickCreateController.getLoggedInUserEmployeeInfo';
import checkDuplicatePolicy from '@salesforce/apex/RI_QuickCreateController.checkDuplicatePolicy';
import updateExistingPolicy from '@salesforce/apex/RI_QuickCreateController.updateExistingPolicy';

const TAB_NEW = 'new';
const TAB_WON = 'won';
const PL_RT_LABEL = 'Prospective PL';
const CL_RT_LABEL = 'Prospective CL';
const PACKAGE_TYPE_CONFIG = {
    'Personal Package': { autoChildren: [] },
    'Commercial Package': { autoChildren: [] },
    'Agriculture Package': { autoChildren: [] },
    'Business Owners': { autoChildren: ['BOP Liability', 'BOP Property'] }
};

export default class Ri_policyInformationModal extends LightningElement {
    @api accountId;

    @api
    get isOpen() {
        return this._isOpen;
    }
    set isOpen(value) {
        const wasOpen = this._isOpen;
        this._isOpen = value;
        if (value && !wasOpen) {
            this._resetForm();
        }
    }
    _isOpen = false;

    // Setter ensures _policyRecordTypeId is re-resolved if accountType arrives
    // after getObjectInfo has already fired.
    @api
    get accountType() {
        return this._accountType;
    }
    set accountType(value) {
        this._accountType = value;
        this._resolvePolicyRecordTypeId();
    }

    @track activeTab = TAB_NEW;
    @track isLoading = false;
    @track errorMessage = '';
    @track policyTypeOptions = [{ label: 'Select...', value: '' }];

    @track newPolicy = {
        policyCoverageType: '',
        effectiveDate: '',
        expirationDate: '',
        targetPremium: '',
        primaryProducerId: '',
        accountManagerId: ''
    };
    @track wonPolicy = {
        policyCoverageType: '',
        effectiveDate: '',
        expirationDate: '',
        carrierId: '',
        premiumAmount: '',
        policyNumber: '',
        policyBoundDate: '',
        primaryProducerId: '',
        accountManagerId: ''
    };

    @track showDuplicatePolicyWarning = false;
    @track duplicatePolicy = null;

    @track newPolicyChildren = [];
    @track wonPolicyChildren = [];
    _childIdCounter = 0;
    _skipDuplicatePolicyCheck = false;
    _pendingSaveTab = null;

    _accountType;
    _policyObjectInfoData;
    _policyRecordTypeId;
    _accountPrimaryProducerId;
    _accountManagerId;
    _accountShippingState;
    _defaultProducerId = '';
    _defaultManagerId = '';

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    wiredPolicyObjectInfo({ data }) {
        if (data) {
            this._policyObjectInfoData = data;
            this._resolvePolicyRecordTypeId();
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '$_policyRecordTypeId',
        fieldApiName: POLICY_TYPE_FIELD
    })
    wiredPolicyTypeOptions({ data }) {
        if (data) {
            this.policyTypeOptions = [
                { label: 'Select...', value: '' },
                ...data.values.map((opt) => ({ label: opt.label, value: opt.value }))
            ];
        }
    }

    @wire(getRecord, { recordId: '$accountId', fields: [ACCOUNT_PRIMARY_PRODUCER_FIELD, ACCOUNT_MANAGER_FIELD, ACCOUNT_SHIPPING_STATE_FIELD] })
    wiredAccount({ data }) {
        if (data) {
            this._accountPrimaryProducerId = getFieldValue(data, ACCOUNT_PRIMARY_PRODUCER_FIELD) || '';
            this._accountManagerId = getFieldValue(data, ACCOUNT_MANAGER_FIELD) || '';
            this._accountShippingState = getFieldValue(data, ACCOUNT_SHIPPING_STATE_FIELD) || '';
        }
    }

    @wire(getLoggedInUserEmployeeInfo, { isCommercial: '$isCommercial' })
    wiredEmployeeInfo({ data }) {
        if (data) {
            this._defaultProducerId = data.primaryProducerId || '';
            this._defaultManagerId = data.accountManagerId || '';
            this.newPolicy = { ...this.newPolicy, primaryProducerId: this._defaultProducerId, accountManagerId: this._defaultManagerId };
            this.wonPolicy = { ...this.wonPolicy, primaryProducerId: this._defaultProducerId, accountManagerId: this._defaultManagerId };
        }
    }

    get primaryProducerId() {
        return this._accountPrimaryProducerId || USER_ID;
    }

    get accountManagerId() {
        return this._accountManagerId || USER_ID;
    }

    get isCommercial() {
        return this._accountType === 'Business';
    }

    _resolvePolicyRecordTypeId() {
        if (!this._policyObjectInfoData) {
            return;
        }
        const targetLabel = this.isCommercial ? CL_RT_LABEL : PL_RT_LABEL;
        const rtInfo = Object.values(this._policyObjectInfoData.recordTypeInfos).find(
            (rt) => rt.name === targetLabel
        );
        this._policyRecordTypeId = rtInfo
            ? rtInfo.recordTypeId
            : this._policyObjectInfoData.defaultRecordTypeId;
    }

    get isNewPolicyTab() {
        return this.activeTab === TAB_NEW;
    }

    get isWonPolicyTab() {
        return this.activeTab === TAB_WON;
    }

    get newPolicyTabClass() {
        return this.activeTab === TAB_NEW ? 'policy-info-tab policy-info-tab--active' : 'policy-info-tab';
    }

    get wonPolicyTabClass() {
        return this.activeTab === TAB_WON ? 'policy-info-tab policy-info-tab--active' : 'policy-info-tab';
    }

    get isSaveDisabled() {
        return this.isLoading;
    }

    get newPolicyFormClass() {
        return this.activeTab === TAB_NEW
            ? 'policy-modal-tab-content'
            : 'policy-modal-tab-content policy-modal-form--hidden';
    }

    get wonPolicyFormClass() {
        return this.activeTab === TAB_WON
            ? 'policy-modal-tab-content'
            : 'policy-modal-tab-content policy-modal-form--hidden';
    }

    _getPackageConfig(value) {
        if (!value) return null;
        const opt = this.policyTypeOptions.find((o) => o.value === value);
        return opt ? PACKAGE_TYPE_CONFIG[opt.label] || null : null;
    }

    _isPackageType(value) {
        return this._getPackageConfig(value) !== null;
    }

    get isNewPolicyPackageType() {
        return this._isPackageType(this.newPolicy.policyCoverageType);
    }

    get isWonPolicyPackageType() {
        return this._isPackageType(this.wonPolicy.policyCoverageType);
    }

    get newPolicyAutoChildren() {
        const config = this._getPackageConfig(this.newPolicy.policyCoverageType);
        return config ? config.autoChildren : [];
    }

    get wonPolicyAutoChildren() {
        const config = this._getPackageConfig(this.wonPolicy.policyCoverageType);
        return config ? config.autoChildren : [];
    }

    get hasNewPolicyAutoChildren() {
        return this.newPolicyAutoChildren.length > 0;
    }

    get hasWonPolicyAutoChildren() {
        return this.wonPolicyAutoChildren.length > 0;
    }

    get newPolicyAutoChildRows() {
        return this.newPolicyAutoChildren.map((type) => ({ policyCoverageType: type }));
    }

    get wonPolicyAutoChildRows() {
        return this.wonPolicyAutoChildren.map((type) => ({ policyCoverageType: type }));
    }

    get newPolicyChildTypeOptions() {
        const autoTypes = new Set(this.newPolicyAutoChildren);
        return this.policyTypeOptions.filter(
            (opt) => opt.value !== '' && !PACKAGE_TYPE_CONFIG[opt.label] && !autoTypes.has(opt.value)
        );
    }

    get wonPolicyChildTypeOptions() {
        const autoTypes = new Set(this.wonPolicyAutoChildren);
        return this.policyTypeOptions.filter(
            (opt) => opt.value !== '' && !PACKAGE_TYPE_CONFIG[opt.label] && !autoTypes.has(opt.value)
        );
    }

    get carrierFilter() {
        return {
            criteria: [
                { fieldPath: 'VRNA__Issuing_Carrier__c', operator: 'eq', value: true }
            ]
        };
    }

    get carrierDisplayInfo() {
        return { primaryField: 'Name' };
    }

    get carrierMatchingInfo() {
        return { primaryField: { fieldPath: 'Name' } };
    }

    get primaryProducerFilter() {
        return {
            criteria: [
                { fieldPath: 'VRNA__Producer__c', operator: 'eq', value: true }
            ]
        };
    }

    get accountManagerFilter() {
        return {
            criteria: [
                { fieldPath: 'VRNA__Account_Manager__c', operator: 'eq', value: true }
            ]
        };
    }

    handleTabNewPolicy() {
        this.activeTab = TAB_NEW;
        this.errorMessage = '';
    }

    handleTabWonPolicy() {
        this.activeTab = TAB_WON;
        this.errorMessage = '';
    }

    handleNewPolicyFieldChange(event) {
        const name = event.target.name;
        const value =
            event.target.type === 'checkbox' || event.target.type === 'toggle'
                ? event.target.checked
                : (event.target.value || '');
        this.newPolicy = { ...this.newPolicy, [name]: value };

        if (name === 'policyCoverageType' && !this._isPackageType(value)) {
            this.newPolicyChildren = [];
        }

        if (name === 'effectiveDate' || name === 'expirationDate') {
            this.validateDateField('newExpirationDate', this.newPolicy.expirationDate, this.newPolicy.effectiveDate, null);
        }
    }

    handlePrimaryProducerChange(event) {
        const recordId = event.detail?.recordId || '';
        this.newPolicy = { ...this.newPolicy, primaryProducerId: recordId };
    }

    handleAccountManagerChange(event) {
        const recordId = event.detail?.recordId || '';
        this.newPolicy = { ...this.newPolicy, accountManagerId: recordId };
    }

    handleCarrierChange(event) {
        const recordId = event.detail?.recordId || '';
        this.wonPolicy = { ...this.wonPolicy, carrierId: recordId };
    }

    handleWonPrimaryProducerChange(event) {
        const recordId = event.detail?.recordId || '';
        this.wonPolicy = { ...this.wonPolicy, primaryProducerId: recordId };
    }

    handleWonAccountManagerChange(event) {
        const recordId = event.detail?.recordId || '';
        this.wonPolicy = { ...this.wonPolicy, accountManagerId: recordId };
    }

    handleWonPolicyFieldChange(event) {
        const name = event.target.name;
        const value = event.target.value || '';
        this.wonPolicy = { ...this.wonPolicy, [name]: value };

        if (name === 'policyCoverageType' && !this._isPackageType(value)) {
            this.wonPolicyChildren = [];
        }

        if (name === 'effectiveDate' || name === 'expirationDate' || name === 'policyBoundDate') {
            this.validateDateField('wonExpirationDate', this.wonPolicy.expirationDate, this.wonPolicy.effectiveDate, null);
            this.validateDateField('wonPolicyBoundDate', this.wonPolicy.policyBoundDate, this.wonPolicy.effectiveDate, true);
        }
    }

    // ── Child opportunity handlers (New Policy) ──────

    handleAddNewPolicyChild() {
        this.newPolicyChildren = [
            ...this.newPolicyChildren,
            { id: String(++this._childIdCounter), policyCoverageType: '', targetPremium: '' }
        ];
    }

    handleNewPolicyChildChange(event) {
        const childId = event.currentTarget.dataset.childId;
        const name = event.target.name;
        const value = event.target.value || '';
        this.newPolicyChildren = this.newPolicyChildren.map((c) =>
            c.id === childId ? { ...c, [name]: value } : c
        );
    }

    handleRemoveNewPolicyChild(event) {
        const childId = event.currentTarget.dataset.childId;
        this.newPolicyChildren = this.newPolicyChildren.filter((c) => c.id !== childId);
    }

    // ── Child opportunity handlers (Won Policy) ───────

    handleAddWonPolicyChild() {
        this.wonPolicyChildren = [
            ...this.wonPolicyChildren,
            { id: String(++this._childIdCounter), policyCoverageType: '', premiumAmount: '' }
        ];
    }

    handleWonPolicyChildChange(event) {
        const childId = event.currentTarget.dataset.childId;
        const name = event.target.name;
        const value = event.target.value || '';
        this.wonPolicyChildren = this.wonPolicyChildren.map((c) =>
            c.id === childId ? { ...c, [name]: value } : c
        );
    }

    handleRemoveWonPolicyChild(event) {
        const childId = event.currentTarget.dataset.childId;
        this.wonPolicyChildren = this.wonPolicyChildren.filter((c) => c.id !== childId);
    }

    _validateChildren(children, hasAutoChildren) {
        if (children.length === 0 && !hasAutoChildren) {
            return 'At least one child opportunity is required for a package policy.';
        }
        if (children.some((c) => !c.policyCoverageType)) {
            return 'All child opportunities must have a Policy / Coverage Type selected.';
        }
        const types = children.map((c) => c.policyCoverageType);
        if (new Set(types).size !== types.length) {
            return 'Duplicate child opportunity types are not allowed.';
        }
        return null;
    }

    resetForm() {
        this.activeTab = TAB_NEW;
        this.errorMessage = '';
        this.showDuplicatePolicyWarning = false;
        this.duplicatePolicy = null;
        this._skipDuplicatePolicyCheck = false;
        this._pendingSaveTab = null;
        this.newPolicyChildren = [];
        this.wonPolicyChildren = [];
        this.newPolicy = {
            policyCoverageType: '',
            effectiveDate: '',
            expirationDate: '',
            targetPremium: '',
            primaryProducerId: this._defaultProducerId,
            accountManagerId: this._defaultManagerId
        };
        this.wonPolicy = {
            policyCoverageType: '',
            effectiveDate: '',
            expirationDate: '',
            carrierId: '',
            premiumAmount: '',
            policyNumber: '',
            policyBoundDate: '',
            primaryProducerId: this._defaultProducerId,
            accountManagerId: this._defaultManagerId
        };
    }

    normalizeDate(date) {
        const d = new Date(date);
        d.setHours(0, 0, 0, 0);
        return d;
    }

    formatDateForDisplay(date) {
        return date.toLocaleDateString('en-US', {
            month: 'short',
            day: 'numeric',
            year: 'numeric'
        });
    }

    /**
     * Validate a date field and show/clear inline errors.
     * @param {string} dataId - The data-id attribute of the input element
     * @param {string} dateValue - The date value to validate
     * @param {string} effectiveDateValue - The effective date to compare against
     * @param {boolean|null} checkFutureAndBound - If true, validates as a bound date (must be <= effective date and not in future). If null, validates as expiration date (must be > effective date).
     * @returns {boolean} true if valid
     */
    validateDateField(dataId, dateValue, effectiveDateValue, checkFutureAndBound) {
        const inputField = this.template.querySelector(`[data-id="${dataId}"]`);
        if (!inputField || !dateValue) {
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
            return true;
        }

        const fieldDate = this.normalizeDate(dateValue);
        let errorMessage = '';

        if (checkFutureAndBound) {
            // Bound date validation: must not be after effective date
            if (effectiveDateValue) {
                const effective = this.normalizeDate(effectiveDateValue);
                if (fieldDate > effective) {
                    errorMessage = `Value must be ${this.formatDateForDisplay(effective)} or earlier.`;
                }
            }
        } else {
            // Expiration date validation: must be after effective date
            if (effectiveDateValue) {
                const effective = this.normalizeDate(effectiveDateValue);
                if (fieldDate <= effective) {
                    errorMessage = 'Expiration Date must be later than Effective Date';
                }
            }
        }

        inputField.setCustomValidity(errorMessage);
        inputField.reportValidity();
        return !errorMessage;
    }

    handleOverlayClick() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleContainerClick(event) {
        event.stopPropagation();
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleSaveInformation() {
        this.dispatchEvent(new CustomEvent('saving', { bubbles: true, composed: true }));
        if (this.activeTab === TAB_NEW) {
            await this.saveNewPolicy();
        } else {
            await this.saveWonPolicy();
        }
    }

    async saveNewPolicy() {
        this.errorMessage = '';

        if (!this.newPolicy.policyCoverageType) {
            this.errorMessage = 'Policy / Coverage Type is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (!this.newPolicy.effectiveDate) {
            this.errorMessage = 'Effective Date is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (!this.newPolicy.accountManagerId) {
            this.errorMessage = 'Account Manager is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (this.newPolicy.expirationDate && this.newPolicy.effectiveDate) {
            const expirationValid = this.validateDateField('newExpirationDate', this.newPolicy.expirationDate, this.newPolicy.effectiveDate, null);
            if (!expirationValid) {
                this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                return;
            }
        }
        if (!this.newPolicy.targetPremium) {
            this.errorMessage = 'Target Premium is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }

        const targetPremiumNum = parseFloat(this.newPolicy.targetPremium);
        if (isNaN(targetPremiumNum) || targetPremiumNum < 0) {
            this.errorMessage = 'Target Premium must be a valid positive number.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }

        if (this.isNewPolicyPackageType) {
            const childError = this._validateChildren(this.newPolicyChildren, this.hasNewPolicyAutoChildren);
            if (childError) {
                this.errorMessage = childError;
                this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                return;
            }
        }

        if (!this._skipDuplicatePolicyCheck) {
            try {
                const dupResult = await checkDuplicatePolicy({
                    accountId: this.accountId,
                    policyType: this.newPolicy.policyCoverageType
                });
                if (dupResult?.hasDuplicate) {
                    this.duplicatePolicy = dupResult;
                    this.showDuplicatePolicyWarning = true;
                    this._pendingSaveTab = TAB_NEW;
                    this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                    return;
                }
            } catch (error) {
                // Non-blocking: proceed with save if duplicate check fails
                console.error('Duplicate policy check failed:', error);
            }
        }

        this.isLoading = true;
        try {
            const newPolicyId = await createPolicy({
                accountId: this.accountId,
                policyType: this.newPolicy.policyCoverageType,
                effectiveDate: this.newPolicy.effectiveDate || null,
                expirationDate: this.newPolicy.expirationDate || null,
                targetPremium: targetPremiumNum,
                primaryProducerId: this.newPolicy.primaryProducerId || this.primaryProducerId || null,
                accountManagerId: this.newPolicy.accountManagerId || this.accountManagerId || null,
                isCommercial: this.isCommercial,
                riskState: this._accountShippingState || null
            });
            let childPolicyIds = null;
            if (this.isNewPolicyPackageType && this.newPolicyChildren.length > 0) {
                const childrenJson = JSON.stringify(
                    this.newPolicyChildren.map((c) => ({
                        policyCoverageType: c.policyCoverageType,
                        targetPremium: c.targetPremium ? parseFloat(c.targetPremium) : null
                    }))
                );
                childPolicyIds = await createChildPolicies({ parentPolicyId: newPolicyId, childrenJson });
            }
            this.resetForm();
            this.dispatchEvent(new CustomEvent('savenewpolicy', { detail: { newPolicyId, childPolicyIds } }));
        } catch (error) {
            this.errorMessage =
                error?.body?.message || error?.message || 'An error occurred while saving the policy.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
        } finally {
            this.isLoading = false;
        }
    }

    async saveWonPolicy() {
        this.errorMessage = '';

        if (!this.wonPolicy.policyCoverageType) {
            this.errorMessage = 'Policy / Coverage Type is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (!this.wonPolicy.effectiveDate) {
            this.errorMessage = 'Effective Date is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (!this.wonPolicy.accountManagerId) {
            this.errorMessage = 'Account Manager is required.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (this.wonPolicy.expirationDate && this.wonPolicy.effectiveDate) {
            const expirationValid = this.validateDateField('wonExpirationDate', this.wonPolicy.expirationDate, this.wonPolicy.effectiveDate, null);
            if (!expirationValid) {
                this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                return;
            }
        }
        if (this.wonPolicy.policyBoundDate) {
            const boundValid = this.validateDateField('wonPolicyBoundDate', this.wonPolicy.policyBoundDate, this.wonPolicy.effectiveDate, true);
            if (!boundValid) {
                this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                return;
            }
        }

        const premiumNum = this.wonPolicy.premiumAmount
            ? parseFloat(this.wonPolicy.premiumAmount)
            : null;
        if (this.wonPolicy.premiumAmount && (isNaN(premiumNum) || premiumNum < 0)) {
            this.errorMessage = 'Premium Amount must be a valid positive number.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }

        if (this.isWonPolicyPackageType) {
            const childError = this._validateChildren(this.wonPolicyChildren, this.hasWonPolicyAutoChildren);
            if (childError) {
                this.errorMessage = childError;
                this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                return;
            }
        }

        if (!this._skipDuplicatePolicyCheck) {
            try {
                const dupResult = await checkDuplicatePolicy({
                    accountId: this.accountId,
                    policyType: this.wonPolicy.policyCoverageType
                });
                if (dupResult?.hasDuplicate) {
                    this.duplicatePolicy = dupResult;
                    this.showDuplicatePolicyWarning = true;
                    this._pendingSaveTab = TAB_WON;
                    this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
                    return;
                }
            } catch (error) {
                // Non-blocking: proceed with save if duplicate check fails
                console.error('Duplicate policy check failed:', error);
            }
        }

        this.isLoading = true;
        try {
            const wonPolicyId = await createWonPolicy({
                accountId: this.accountId,
                policyType: this.wonPolicy.policyCoverageType,
                effectiveDate: this.wonPolicy.effectiveDate || null,
                expirationDate: this.wonPolicy.expirationDate || null,
                carrierId: this.wonPolicy.carrierId || null,
                premiumAmount: premiumNum ?? null,
                policyNumber: this.wonPolicy.policyNumber || null,
                policyBoundDate: this.wonPolicy.policyBoundDate || null,
                primaryProducerId: this.wonPolicy.primaryProducerId || this.primaryProducerId || null,
                accountManagerId: this.wonPolicy.accountManagerId || this.accountManagerId || null,
                isCommercial: this.isCommercial,
                riskState: this._accountShippingState || null
            });
            let childPolicyIds = null;
            if (this.isWonPolicyPackageType && this.wonPolicyChildren.length > 0) {
                const childrenJson = JSON.stringify(
                    this.wonPolicyChildren.map((c) => ({
                        policyCoverageType: c.policyCoverageType,
                        premiumAmount: c.premiumAmount ? parseFloat(c.premiumAmount) : null
                    }))
                );
                childPolicyIds = await createChildPolicies({ parentPolicyId: wonPolicyId, childrenJson });
            }
            this.resetForm();
            this.dispatchEvent(new CustomEvent('savewonpolicy', { detail: { wonPolicyId, childPolicyIds } }));
        } catch (error) {
            this.errorMessage =
                error?.body?.message || error?.message || 'An error occurred while saving the policy.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
        } finally {
            this.isLoading = false;
        }
    }

    _resetForm() {
        this.activeTab = TAB_NEW;
        this.errorMessage = '';
        this.isLoading = false;

        const defaultProducerId = this.newPolicy.primaryProducerId || '';
        const defaultManagerId = this.newPolicy.accountManagerId || '';

        this.newPolicy = {
            policyCoverageType: '',
            effectiveDate: '',
            expirationDate: '',
            targetPremium: '',
            primaryProducerId: defaultProducerId,
            accountManagerId: defaultManagerId
        };
        this.wonPolicy = {
            policyCoverageType: '',
            effectiveDate: '',
            expirationDate: '',
            carrierId: '',
            premiumAmount: '',
            policyNumber: '',
            policyBoundDate: '',
            primaryProducerId: defaultProducerId,
            accountManagerId: defaultManagerId
        };

    }

    // ── Duplicate Policy Modal Handlers ──────

    handleDuplicatePolicyClose() {
        this.showDuplicatePolicyWarning = false;
        this.duplicatePolicy = null;
        this._skipDuplicatePolicyCheck = false;
        this._pendingSaveTab = null;
    }

    handleDuplicatePolicyCreateNew() {
        this.showDuplicatePolicyWarning = false;
        this.duplicatePolicy = null;
        this._skipDuplicatePolicyCheck = true;
        this.handleSaveInformation();
    }

    async handleDuplicatePolicyUpdateExisting(event) {
        const { policyId } = event.detail;
        const savedTab = this._pendingSaveTab;
        this.showDuplicatePolicyWarning = false;
        this.duplicatePolicy = null;
        this._skipDuplicatePolicyCheck = false;
        this._pendingSaveTab = null;

        this.isLoading = true;
        this.dispatchEvent(new CustomEvent('saving', { bubbles: true, composed: true }));
        try {
            const formValues = savedTab === TAB_WON ? this.wonPolicy : this.newPolicy;
            const premiumNum = formValues.premiumAmount ? parseFloat(formValues.premiumAmount) : null;
            const targetPremiumNum = formValues.targetPremium ? parseFloat(formValues.targetPremium) : null;

            await updateExistingPolicy({
                policyId,
                effectiveDate: formValues.effectiveDate || null,
                expirationDate: formValues.expirationDate || null,
                targetPremium: targetPremiumNum,
                premiumAmount: premiumNum,
                carrierId: formValues.carrierId || null,
                policyNumber: formValues.policyNumber || null,
                policyBoundDate: formValues.policyBoundDate || null,
                primaryProducerId: formValues.primaryProducerId || this.primaryProducerId || null,
                accountManagerId: formValues.accountManagerId || this.accountManagerId || null
            });

            this.resetForm();
            if (savedTab === TAB_WON) {
                this.dispatchEvent(new CustomEvent('savewonpolicy', { detail: { wonPolicyId: policyId, childPolicyIds: null } }));
            } else {
                this.dispatchEvent(new CustomEvent('savenewpolicy', { detail: { newPolicyId: policyId, childPolicyIds: null } }));
            }
        } catch (error) {
            this.errorMessage =
                error?.body?.message || error?.message || 'An error occurred while updating the policy.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
        } finally {
            this.isLoading = false;
        }
    }
}
