import { LightningElement, track } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getTeamMembersForUser from '@salesforce/apex/RI_MyTeamsController.getTeamMembersForUser';

const DT = new Date();
const CURRENT_MONTH_LABEL = DT.toLocaleString('en-US', { month: 'long' });
const CURRENT_YEAR = DT.getFullYear();

export default class Ri_MyTeamsLandingPage extends LightningElement {

    @track isManager = false;
    @track filteredData = [];
    @track totalMembers = 0;
    isLoading = true;
    errorInfo;
    currentMonthLabel = CURRENT_MONTH_LABEL;
    currentYear = CURRENT_YEAR;
    userId = USER_ID;

    headerDescription = '';
    userViewTitle = '';
    userViewDescription = '';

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

    handleRefreshData() {
        this.init();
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
                userName: record.User__r ? record.User__r.Name : '',
                agencyName: record.Agency__r ? record.Agency__r.Name : '',
                producerEmail: record.User__r ? record.User__r.Email : '',
                memberRole: record.Agency_Member_Role__c,
                status: record.Active_Status__c,
                // Goal info
                hasGoal: !!goal,
                goalId: goal ? goal.Id : null,
                goalMonth: goal ? goal.Goal_Month__c : null,
                goalYear: goal ? goal.Goal_Year__c : null,
                targetPremium: (goal && goal.Target_Premium__c) || 0,
                acquiredPremium: (goal && goal.Accumulated_Sum_Of_Premium__c) || 0,
                acquiredPartners: (goal && goal.Acquired_Number_Of_Partners__c) || 0,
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