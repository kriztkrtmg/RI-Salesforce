import { LightningElement, track, api, wire } from 'lwc';
import getProducerGoals from '@salesforce/apex/RI_GoalSettingHelper.getProducerGoals';
import getNumberOfAccountsByPartners from '@salesforce/apex/RI_GoalSettingHelper.getNumberOfAccountsByPartners';
import getInPersonMeetings from '@salesforce/apex/RI_GoalSettingHelper.getInPersonMeetings';
import getTotalPremiumForCurrentMonth from '@salesforce/apex/RI_GoalSettingHelper.getTotalPremiumForCurrentMonth';
import USER_ID from '@salesforce/user/Id';
import { formatPremium } from 'c/goalUtils';

const POLICY_COUNT = 'POLICY_COUNT';
const TOTAL_PREMIUM = 'TOTAL_PREMIUM';

export default class AgentGoals extends LightningElement {
    @track totalPremiumGoal;
    @track totalPremiumSoFar = 0;
    @track totalQuotesSoFar = 0;
    @track referralPartnersGoal;
    @track totalReferralPartnersAdded = 0;
    @track totalActivePartners = 0;
    @track officeVisitsGoal;
    @track totalOfficeVisitsMade = 0;
    @track totalOfficeVisitsScheduled = 0;
    @track totalQuotesRequired;
    
    @api userId = USER_ID;
    @api _selectedYear = new Date().getFullYear();
    @api _selectedMonth = new Date().getMonth() + 1; // Convert to '01' format
    @api _goalsSet = false;
    @api
    get selectedYear() {
        return this._selectedYear;
    }
    @api
    get goalsSet() {
        return this._goalsSet;
    }
    handleYearChange(event) {
        this._selectedYear =  Number(event.target.value);
    }
    @api
    get selectedMonth() {
        return this._selectedMonth;
    }

    handleMonthChange(event) {
        this._selectedMonth = Number(event.target.value);
    }

    @wire(getProducerGoals, { userId: '$userId', year: '$_selectedYear', month: '$_selectedMonth' }) 
    wiredProducerGoals({ error, data }) {
        if (data) {
            this.template.querySelector("select[data-id=monthSelect]").children.item(Number(this.selectedMonth)-1).setAttribute("selected",true);
            const items = this.template.querySelector("select[data-id=yearSelect]").children;
            for(let i = 0; i<items.length;i++){
                const element = items.item(i);
                if(element.value == this.selectedYear){
                    element.setAttribute("selected",true);
                }
            }
            this._goalsSet = true;
            this.officeVisitsGoal = data.Number_of_Visits__c;
            this.totalPremiumGoal = data.Target_Premium__c;
            this.referralPartnersGoal = data.Total_referral_partners_required__c;
            this.totalQuotesRequired = data.Number_of_Quotes__c;
        } else if (error) {
            this._goalsSet = false;
        }
    }

    @wire(getNumberOfAccountsByPartners, { userId: '$userId', year: '$_selectedYear', month: '$_selectedMonth'  }) 
    wiredNumberOfPartners({ error, data = 0 }) {
        if (data != null) {
            const totalActivePartners = Object.values(data).filter((item)=>item>3).length;
            this.totalReferralPartnersAdded = Object.keys(data).length;
            this.totalActivePartners = totalActivePartners;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching partners:', error);
        }
    }

    @wire(getInPersonMeetings, { userId: '$userId', year: '$_selectedYear', month: '$_selectedMonth'  }) 
    wiredNumberOfInPersonMeetings({ error, data }) {
        if (data) {
            this.totalOfficeVisitsMade = data.filter((visit)=>visit.Status === 'Completed').length;
            this.totalOfficeVisitsScheduled = data.length - this.totalOfficeVisitsMade;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching in person meetings:', error);
        }
    }

    @wire(getTotalPremiumForCurrentMonth, { userId: '$userId' , year: '$_selectedYear', month: '$_selectedMonth' }) 
    wiredTotalPremiumForCurrentMonth({ error, data }) {
        if (error) {
            // Handle error appropriately
            console.error('Error fetching total premium:', error);
        }
        if(data == null) return;
        if (data[TOTAL_PREMIUM] != null) {
            this.totalPremiumSoFar = data[TOTAL_PREMIUM];
        } 
        if (data[POLICY_COUNT] != null) {
            this.totalQuotesSoFar = data[POLICY_COUNT];
        } 
    }

    get formattedTotalPremiumSoFar() {
        return this.formatNumber(Number(this.totalPremiumSoFar));
    }
    
    get formattedTotalPremiumGoal() {
        return this.formatNumber(Number(this.totalPremiumGoal));
    }

    formatNumber(num) {
        return formatPremium(num);
    }

}
