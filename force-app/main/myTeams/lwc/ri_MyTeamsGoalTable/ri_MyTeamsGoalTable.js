import { LightningElement, api, track } from 'lwc';

const BASE_COLUMNS = [
    { label: 'Agency', fieldName: 'agencyName', sortable: true },
    {
        label: 'Team Member',
        fieldName: 'memberInfo',
        type: 'teamMember',
        typeAttributes: {
            userName: { fieldName: 'userName' },
            producerEmail: { fieldName: 'producerEmail' }
        }
    },
    { label: 'Member Role', fieldName: 'memberRole', sortable: true },
    { label: 'Status', fieldName: 'status', sortable: true },
    { 
        label: 'Monthly Goal',
        fieldName: 'monthlyGoal',
        type: 'premiumScale',
        fixedWidth: 200,
        typeAttributes: {
            acquiredPremium: { fieldName: 'acquiredPremium' },
            targetPremium: { fieldName: 'targetPremium' },
            hasGoal: { fieldName: 'hasGoal' }
        },
        sortable: true
    }
];

const ACTION_COLUMN = {
    label: "Actions",
    fieldName: "setGoalAction",
    type: "goalAction",
    fixedWidth: 130,
    typeAttributes: {
        agencyMemberId: { fieldName: 'id' },
        hasGoal: { fieldName: 'hasGoal' }

    }
};

export default class Ri_MyTeamsGoalTable extends LightningElement {
    @api tableData;
    @api isLoading;
    @api isManager;

    @track selectedMembers;
    @track modals = {
        setGoalsModal: false
    }

    get hideCheckbox() {
        return !this.isManager;
    }

    get columns() {
        if (this.isManager) {
            return [...BASE_COLUMNS, ACTION_COLUMN];
        }
        return BASE_COLUMNS;
    }

    handleSetGoals(event) {
        const { agencyMemberId } = event.detail;
        const memberData = this.tableData.find(record => record.id === agencyMemberId);
        this.selectedMembers = [memberData];
        this.modals.setGoalsModal = true;
    }

    handleCloseSetGoalsModal() {
        this.modals.setGoalsModal = false;
        this.selectedMembers = [];
    }

    // get processedData() {
    //     if (!this.tableData) return [];
    //     return this.tableData.map(data => ({
    //         ...data
    //     }));
    // }
}