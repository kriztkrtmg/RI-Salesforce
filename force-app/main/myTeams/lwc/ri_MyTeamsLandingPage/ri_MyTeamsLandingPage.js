import { LightningElement, track } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getTeamMembersForUser from '@salesforce/apex/RI_MyTeamsController.getTeamMembersForUser';

const columns = [
    { label: 'Agency', fieldName: 'agencyName', sortable: true },
    { label: 'Member Name', fieldName: 'userName', sortable: true },
    { label: 'Member Role', fieldName: 'memberRole', sortable: true },
    { label: 'Email', fieldName: 'producerEmail', sortable: true },
    { label: 'Target Premium', fieldName: 'targetPremium', sortable: true },
    { label: 'Goal Month', fieldName: 'goalMonthLabel', sortable: true },
    { label: 'Goal Year', fieldName: 'goalYear', sortable: true },
];

const MONTH_LABELS = {
    '1': 'January',
    '2': 'February',
    '3': 'March',
    '4': 'April',
    '5': 'May',
    '6': 'June',
    '7': 'July',
    '8': 'August',
    '9': 'September',
    '10': 'October',
    '11': 'November',
    '12': 'December'
};

export default class Ri_MyTeamsLandingPage extends LightningElement {

    @track isManager = false;
    @track filteredData = [];
    @track totalMembers = 0;
    isLoading = true;
    errorInfo;
    
    userId = USER_ID;
    headerDescription = '';
    userViewTitle = '';
    userViewDescription = '';

    columns = columns;

    connectedCallback() {
        this.init();
    }

    async init() {
        await this.executeWithLoading(async () => {
			await Promise.all([this.loadData()]);
		});
    }

    async loadData() {
        try {
            const data = await getTeamMembersForUser({userId: this.userId});
            this.isManager = data.isManager;
            this.setUserViewTitleAndDescription();
            this.filteredData = this.transformData(data.members, data.memberGoalsMap);
            this.totalMembers = this.filteredData.length;
            console.log('filteredData', this.filteredData);
        } catch (error) {
            console.error("Error loading data:", error);
            throw error;
        }        
    }

    setUserViewTitleAndDescription() {
        if (this.isManager) {
            this.userViewTitle = 'Agency Owner View:';
            this.userViewDescription = 'You can set and edit goals for all team members. Producers can only view goals.';
            this.headerDescription = 'Manage team members and set new business goals.';
        } else {
            this.userViewTitle = 'Agency Member View:';
            this.userViewDescription = 'You can view goals for your team members.';
            this.headerDescription = 'View team members and their new business goals.';
        }
    }

    transformData(members, goalsMap = {}) {
        return members.map(record => {
            const goal = goalsMap[record.Id];
            return {
                // Member info
                id: record.Id,
                userName: record.User__r ? record.User__r.Name : 'No User',
                agencyName: record.Agency__r ? record.Agency__r.Name : '',
                producerEmail: record.User__r ? record.User__r.Email : '',
                memberRole: record.Agency_Member_Role__c,
                // Goal info
                hasGoal: !!goal,
                goalId: goal ? goal.Id : null,
                targetPremium: goal ? goal.Target_Premium__c : null,
                goalMonthValue: goal ? goal.Goal_Month__c : null,
                goalMonthLabel: goal ? MONTH_LABELS[goal.Goal_Month__c] : null,
                goalYear: goal ? goal.Goal_Year__c : null
            };
        });
    }

    async executeWithLoading(asyncFunction) {
        this.isLoading = true;
        this.errorInfo = null;
        try {
            await asyncFunction();
        } catch (error) {
            this.errorInfo = this.extractErrorMessage(error);
            this.filteredData = [];
        } finally {
            this.isLoading = false;
        }
    }

    extractErrorMessage(err) {
		return (err && err.body && err.body.message) ||
			(err && err.message) ||
			"An error occurred while loading data";
	}

}