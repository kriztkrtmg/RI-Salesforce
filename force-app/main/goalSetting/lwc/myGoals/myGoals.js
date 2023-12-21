import { LightningElement, track, api, wire } from 'lwc';
import getProducerGoals from '@salesforce/apex/RI_GoalSettingHelper.getProducerGoals';
import getNumberOfPartnersCreated from '@salesforce/apex/RI_GoalSettingHelper.getNumberOfPartnersCreated';
import getInPersonMeetings from '@salesforce/apex/RI_GoalSettingHelper.getInPersonMeetings';
import getTotalPremiumForCurrentMonth from '@salesforce/apex/RI_GoalSettingHelper.getTotalPremiumForCurrentMonth';
import USER_ID from '@salesforce/user/Id';

export default class AgentGoals extends LightningElement {
    @track totalPremiumGoal;
    @track totalPremiumSoFar = 0;
    @track referralPartnersGoal;
    @track totalReferralPartnersAdded = 0;
    @track officeVisitsGoal;
    @track totalOfficeVisitsMade = 0;
    @track totalOfficeVisitsScheduled = 0;

    @api userId = USER_ID;

    @wire(getProducerGoals, { userId: '$userId'  }) 
    wiredProducerGoals({ error, data }) {
        if (data) {
            this.officeVisitsGoal = data.Number_of_Visits__c;
            this.totalPremiumGoal = data.Target_Premium__c;
            this.referralPartnersGoal = data.Total_referral_partners_required__c;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching goals:', error);
        }
    }

    @wire(getNumberOfPartnersCreated, { userId: '$userId'  }) 
    wiredNumberOfPartners({ error, data }) {
        if (data) {
            this.totalReferralPartnersAdded = data;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching goals:', error);
        }
    }

    @wire(getInPersonMeetings, { userId: '$userId'  }) 
    wiredNumberOfInPersonMeetings({ error, data }) {
        if (data) {
            this.totalOfficeVisitsMade = data.filter((visit)=>visit.Status === 'Completed').length;
            this.totalOfficeVisitsScheduled = data.length - this.totalOfficeVisitsMade;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching goals:', error);
        }
    }

    @wire(getTotalPremiumForCurrentMonth, { userId: '$userId'  }) 
    wiredTotalPremiumForCurrentMonth({ error, data }) {
        if (data) {
            this.totalPremiumSoFar = data;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching goals:', error);
        }
    }


}
