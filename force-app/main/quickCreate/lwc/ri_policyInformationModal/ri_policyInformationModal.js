/**
 * Policy Information modal – New Policy / Won Policy tabs per Figma design.
 * Fires savenewpolicy (with newPolicyId) when Save is clicked on New Policy tab,
 * savewonpolicy on Won Policy tab.
 *
 * @module ri_policyInformationModal
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import POLICY_OBJECT from '@salesforce/schema/VRNA__Policy__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import createPolicy from '@salesforce/apex/RI_QuickCreateController.createPolicy';

const TAB_NEW = 'new';
const TAB_WON = 'won';

export default class Ri_policyInformationModal extends LightningElement {
    @api accountId;

    @track activeTab = TAB_NEW;
    @track isLoading = false;
    @track errorMessage = '';
    @track policyTypeOptions = [{ label: 'Select...', value: '' }];

    @track newPolicy = {
        policyCoverageType: '',
        effectiveDate: '',
        targetPremium: ''
    };
    @track wonPolicy = {
        policyCoverageType: '',
        effectiveDate: '',
        expirationDate: '',
        carrier: '',
        premiumAmount: '',
        policyNumber: '',
        policyBoundDate: ''
    };

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    policyObjectInfo;

    @wire(getPicklistValues, {
        recordTypeId: '$policyObjectInfo.data.defaultRecordTypeId',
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

    get isNewPolicyTab() {
        return this.activeTab === TAB_NEW;
    }

    get isWonPolicyTab() {
        return this.activeTab === TAB_WON;
    }

    get isSaveDisabled() {
        return this.isLoading;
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
        const value = event.target.value || '';
        this.newPolicy = { ...this.newPolicy, [name]: value };
    }

    handleWonPolicyFieldChange(event) {
        const name = event.target.name;
        const value = event.target.value || '';
        this.wonPolicy = { ...this.wonPolicy, [name]: value };
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleSaveInformation() {
        if (this.activeTab === TAB_NEW) {
            await this.saveNewPolicy();
        } else {
            this.dispatchEvent(new CustomEvent('savewonpolicy', { detail: { ...this.wonPolicy } }));
        }
    }

    async saveNewPolicy() {
        this.errorMessage = '';

        if (!this.newPolicy.policyCoverageType) {
            this.errorMessage = 'Policy / Coverage Type is required.';
            return;
        }
        if (!this.newPolicy.targetPremium) {
            this.errorMessage = 'Target Premium is required.';
            return;
        }

        const targetPremiumNum = parseFloat(this.newPolicy.targetPremium);
        if (isNaN(targetPremiumNum) || targetPremiumNum < 0) {
            this.errorMessage = 'Target Premium must be a valid positive number.';
            return;
        }

        this.isLoading = true;
        try {
            const newPolicyId = await createPolicy({
                accountId: this.accountId,
                policyType: this.newPolicy.policyCoverageType,
                effectiveDate: this.newPolicy.effectiveDate || null,
                targetPremium: targetPremiumNum
            });
            this.dispatchEvent(new CustomEvent('savenewpolicy', { detail: { newPolicyId } }));
        } catch (error) {
            this.errorMessage =
                error?.body?.message || error?.message || 'An error occurred while saving the policy.';
        } finally {
            this.isLoading = false;
        }
    }
}
