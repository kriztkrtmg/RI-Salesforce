import { LightningElement, api, wire, track } from 'lwc';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import GOAL_OBJECT from '@salesforce/schema/Goal__c';
import TARGET_PREMIUM_FIELD from '@salesforce/schema/Goal__c.Target_Premium__c';

const DT = new Date();
const MONTH_NAMES = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
];
const CURRENT_MONTH = MONTH_NAMES[DT.getMonth()];
const CURRENT_YEAR = DT.getFullYear();

export default class Ri_MyTeamsGoalModal extends LightningElement {
    @api selectedMembers;
    @api methodMode;
    currentMonthValue = CURRENT_MONTH;
    currentMonth = CURRENT_MONTH;
    currentYear = CURRENT_YEAR;
    targetPremiumOptions = [];
    @track targetPremium;
    @track deleteConfirmed = false;

    get isDeleteGoal() {
        return this.methodMode === 'deletegoal';
    }

    get showCombobox() {
        return this.methodMode === 'setgoal' || this.methodMode === 'editgoal';
    }

    get comboboxLabel() {
        return this.methodMode === 'setgoal' ? 'Set Monthly New Business Goal ($)' : 'Update Monthly New Business Goal ($)';
    }

    @wire(getObjectInfo, { objectApiName: GOAL_OBJECT })
    goalObjectInfo;

    @wire(getPicklistValues, {
        recordTypeId: '$goalObjectInfo.data.defaultRecordTypeId',
        fieldApiName: TARGET_PREMIUM_FIELD
    })
    wiredPicklistValues({ error, data }) {
        if (data) {
            // Transform to combobox options format
            this.targetPremiumOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }

    get modalTitle() {
        const baseTitle = this.getBaseTitle();

        if (!this.selectedMembers || this.selectedMembers.length === 0) {
            return baseTitle;
        }

        if (this.selectedMembers.length === 1) {
            const member = this.selectedMembers[0];
            return `${baseTitle} for ${member.userName} (${member.memberRole})`;
        }

        return `${baseTitle} for ${this.selectedMembers.length} Members`;
    }

    get isButtonDisabled() {
        // For set/edit, require targetPremium selection
        if (this.showCombobox) {
            return !this.targetPremium;
        }
        // For delete, require checkbox confirmation
        if (this.isDeleteGoal) {
            return !this.deleteConfirmed;
        }
        return false;
    }

    getBaseTitle() {
        switch(this.methodMode) {
            case 'setgoal':
                return 'Set Goals';
            case 'editgoal':
                return 'Update Goals';
            case 'deletegoal':
                return 'Delete Goals';
            default:
                return 'Set Goals';
        }
    }

    get modalButtonText() {
        return this.getBaseTitle()
    }

    handleTargetPremiumChange(event) {
        this.targetPremium = event.target.value;
    }

    handleDeleteConfirmChange(event) {
        this.deleteConfirmed = event.target.checked;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    async handleConfirm() {
        if (!this.selectedMembers || this.selectedMembers.length === 0) {
            return;
        }
        // Build request payload for each selected member
        const goalRequests = this.selectedMembers.map(member => ({
            agencyMemberId: member.id,
            goalId: member.goalId,
            targetPremium: this.targetPremium,
            hasGoal: member.hasGoal
        }));

        this.dispatchEvent(new CustomEvent('confirmaction', {
            detail: {
                goalRequests: goalRequests,
                methodMode: this.methodMode
            }
        }));
    }
}