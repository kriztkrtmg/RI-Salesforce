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
    currentMonthValue = CURRENT_MONTH;
    currentMonth = CURRENT_MONTH;
    currentYear = CURRENT_YEAR;

    targetPremiumOptions = [];
    @track targetPremium;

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
            if (this.targetPremiumOptions.length > 0) {
                this.targetPremium = this.targetPremiumOptions[0].value;
            }
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }

    get modalTitle() {
        if (!this.selectedMembers || this.selectedMembers.length === 0) {
            return 'Set Goals';
        }

        if (this.selectedMembers.length === 1) {
            const member = this.selectedMembers[0];
            return `Set Goals for ${member.userName} (${member.memberRole})`;
        }

        return `Set Goals for ${this.selectedMembers.length} Members`;
    }

    handleTargetPremiumChange(event) {
        this.targetPremium = event.target.value;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    async handleSave() {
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

        this.dispatchEvent(new CustomEvent('savegoals', {
            detail: { goalRequests }
        }));
    }
}