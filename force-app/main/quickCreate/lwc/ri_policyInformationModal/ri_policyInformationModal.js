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
import getLoggedInUserEmployeeInfo from '@salesforce/apex/RI_QuickCreateController.getLoggedInUserEmployeeInfo';

const TAB_NEW = 'new';
const TAB_WON = 'won';
const PL_RT_LABEL = 'Prospective PL';
const CL_RT_LABEL = 'Prospective CL';

export default class Ri_policyInformationModal extends LightningElement {
    @api isOpen = false;
    @api accountId;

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
        accountManagerId: '',
        house: false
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
        accountManagerId: '',
        house: false
    };

    _accountType;
    _policyObjectInfoData;
    _policyRecordTypeId;
    _accountPrimaryProducerId;
    _accountManagerId;
    _accountShippingState;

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
            const producerId = data.primaryProducerId || '';
            const managerId = data.accountManagerId || '';
            this.newPolicy = { ...this.newPolicy, primaryProducerId: producerId, accountManagerId: managerId };
            this.wonPolicy = { ...this.wonPolicy, primaryProducerId: producerId, accountManagerId: managerId };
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
            ? 'policy-modal-form policy-modal-form--two-col'
            : 'policy-modal-form policy-modal-form--two-col policy-modal-form--hidden';
    }

    get wonPolicyFormClass() {
        return this.activeTab === TAB_WON
            ? 'policy-modal-form policy-modal-form--two-col'
            : 'policy-modal-form policy-modal-form--two-col policy-modal-form--hidden';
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

    handleWonPolicyToggleChange(event) {
        this.wonPolicy = { ...this.wonPolicy, house: event.target.checked };
    }

    handleWonPolicyFieldChange(event) {
        const name = event.target.name;
        const value = event.target.value || '';
        this.wonPolicy = { ...this.wonPolicy, [name]: value };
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
        if (this.newPolicy.expirationDate && this.newPolicy.effectiveDate &&
            new Date(this.newPolicy.expirationDate) < new Date(this.newPolicy.effectiveDate)) {
            this.errorMessage = 'Expiration Date must be on or after Effective Date.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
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
                house: this.newPolicy.house === true,
                isCommercial: this.isCommercial,
                riskState: this._accountShippingState || null
            });
            this.dispatchEvent(new CustomEvent('savenewpolicy', { detail: { newPolicyId } }));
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
        if (this.wonPolicy.expirationDate && this.wonPolicy.effectiveDate &&
            new Date(this.wonPolicy.expirationDate) < new Date(this.wonPolicy.effectiveDate)) {
            this.errorMessage = 'Expiration Date must be on or after Effective Date.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }
        if (this.wonPolicy.policyBoundDate && this.wonPolicy.effectiveDate &&
            new Date(this.wonPolicy.policyBoundDate) > new Date(this.wonPolicy.effectiveDate)) {
            this.errorMessage = 'Policy Bound Date must be on or before Effective Date.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
        }

        const premiumNum = this.wonPolicy.premiumAmount
            ? parseFloat(this.wonPolicy.premiumAmount)
            : null;
        if (this.wonPolicy.premiumAmount && (isNaN(premiumNum) || premiumNum < 0)) {
            this.errorMessage = 'Premium Amount must be a valid positive number.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
            return;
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
                house: this.wonPolicy.house === true,
                isCommercial: this.isCommercial,
                riskState: this._accountShippingState || null
            });
            this.dispatchEvent(new CustomEvent('savewonpolicy', { detail: { wonPolicyId } }));
        } catch (error) {
            this.errorMessage =
                error?.body?.message || error?.message || 'An error occurred while saving the policy.';
            this.dispatchEvent(new CustomEvent('saveerror', { bubbles: true, composed: true }));
        } finally {
            this.isLoading = false;
        }
    }
}
