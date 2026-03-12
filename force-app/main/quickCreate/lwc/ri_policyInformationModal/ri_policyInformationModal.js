/**
 * Policy Information modal – New Policy / Won Policy tabs per Figma design.
 * Fires savenewpolicy when Save is clicked on New Policy tab, savewonpolicy on Won Policy tab.
 *
 * @module ri_policyInformationModal
 */
import { LightningElement, track } from 'lwc';

const TAB_NEW = 'new';
const TAB_WON = 'won';

export default class Ri_policyInformationModal extends LightningElement {
    @track activeTab = TAB_NEW;
    @track newPolicy = {
        policyCoverageType: '',
        lobParentPolicy: '',
        effectiveDate: '',
        targetPremium: ''
    };
    @track wonPolicy = {
        policyCoverageType: '',
        lobParentPolicy: '',
        effectiveDate: '',
        expirationDate: '',
        carrier: '',
        premiumAmount: '',
        policyNumber: '',
        policyBoundDate: ''
    };

    policyTypeOptions = [
        { label: 'Select...', value: '' },
        { label: 'Personal Auto', value: 'Personal Auto' },
        { label: 'Homeowners', value: 'Homeowners' },
        { label: 'Umbrella', value: 'Umbrella' },
        { label: 'Commercial', value: 'Commercial' }
    ];

    parentPolicyOptions = [
        { label: 'Select...', value: '' }
    ];

    get isNewPolicyTab() {
        return this.activeTab === TAB_NEW;
    }

    get isWonPolicyTab() {
        return this.activeTab === TAB_WON;
    }

    handleTabNewPolicy() {
        this.activeTab = TAB_NEW;
    }

    handleTabWonPolicy() {
        this.activeTab = TAB_WON;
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

    handleSaveInformation() {
        if (this.activeTab === TAB_NEW) {
            this.dispatchEvent(
                new CustomEvent('savenewpolicy', {
                    detail: { ...this.newPolicy }
                })
            );
        } else {
            this.dispatchEvent(
                new CustomEvent('savewonpolicy', {
                    detail: { ...this.wonPolicy }
                })
            );
        }
    }
}
