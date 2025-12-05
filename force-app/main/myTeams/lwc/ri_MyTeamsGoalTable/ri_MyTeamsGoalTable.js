import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import goalAction from '@salesforce/apex/RI_MyTeamsController.goalAction';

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
    type: "goalAction",
    wrapText: true,
    hideDefaultActions: true,
    fixedWidth: 160,
    typeAttributes: {
        agencyMemberId: { fieldName: 'id' },
        hasGoal: { fieldName: 'hasGoal' },
        actionButtons: { fieldName: 'setGoalAction' }

    }
};

export default class Ri_MyTeamsGoalTable extends LightningElement {
    @api tableData;
    @api isLoading;
    @api isManager;

    @track selectedMembers;
    @track isGoalsModalOpen = false;
    @track currentMethodMode;

    get hideCheckbox() {
        return !this.isManager;
    }

    get columns() {
        if (this.isManager) {
            return [...BASE_COLUMNS, ACTION_COLUMN];
        }
        return BASE_COLUMNS;
    }

    handleActionEvent(event) {
        event.stopPropagation();
        const { agencyMemberId, eventName } = event.detail;
        const memberData = this.tableData.find(record => record.id === agencyMemberId);
        this.selectedMembers = [memberData];
        this.openGoalsModal(eventName);
    }

    openGoalsModal(eventName) {
        this.currentMethodMode = eventName;
        this.isGoalsModalOpen = true;
    }

    handleCloseGoalsModal() {
        this.isGoalsModalOpen = false;
        this.currentMethodMode = null;
    }

    async handleConfirmAction(event) {
        const { goalRequests, methodMode } = event.detail;
        try {
            await goalAction({ goalRequests: goalRequests, methodMode: methodMode });
            this.dispatchEvent(new ShowToastEvent({
                title: 'Success',
                message: `Goals ${methodMode === 'setgoal' ? 'set' : methodMode === 'editgoal' ? 'updated' : 'deleted'} successfully!`,
                variant: 'success'
            }));
            this.handleCloseGoalsModal();
            this.dispatchEvent(new CustomEvent('refreshdata'));
        } catch (error) {
            console.error(`Error ${methodMode === 'setgoal' ? 'saving' : methodMode === 'editgoal' ? 'updating' : 'deleting'} goals:`, error);
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || 'Failed to save goals',
                variant: 'error'
            }));
        }
    }

    get processedData() {
        return this.tableData.map(data => ({
            ...data,
            setGoalAction: this.getNextBestActions(data),
        }));
    }

    getNextBestActions(data) {
        if(data.hasGoal) {
            return [
                { label: 'Update Goal', eventName: 'editgoal' },
                { label: 'Delete Goal', eventName: 'deletegoal' }
            ];
        }
        return [
            { label: 'Set Goal', eventName: 'setgoal' }
        ];
    }
}