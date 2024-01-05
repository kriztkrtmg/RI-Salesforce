import { LightningElement, api, wire, track } from 'lwc';
import getTotalPremiumForCurrentMonth from '@salesforce/apex/RI_GoalSettingHelper.getTotalPremiumForCurrentMonth';
import getProducerGoals from '@salesforce/apex/RI_GoalSettingHelper.getProducerGoals';

export default class ProducerListItem extends LightningElement {
    @api producer;
    @api producers = [producer];
    @api name;
    @api year;
    @api month;
    @track totalPremiumSoFar = 0;
    @track premiumGoal = 0;

    @wire(getTotalPremiumForCurrentMonth, { userId: '$producer' , year: '$year', month: '$month' }) 
    wiredTotalPremiumForCurrentMonth({ error, data = 0 }) {
        if (data != null) {
            this.totalPremiumSoFar = Number(data).toLocaleString() ?? 0;
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching total premium:', error);
        }
    }

    @wire(getProducerGoals, { userIds: '$producers', year: '$year', month: '$month'}) producersGoals({ data, error }) {
        if (data != null && data[this.producer]) {
            // Transform the data to include a new property with the extracted User Name
           this.premiumGoal = data[this.producer] ?? 0;
        } else if (error) {
            this.showToast('error', 'error', error.body.message, 'dismissible');
        }
    }

    get progressPercentage() {
        // Calculate progress percentage based on producer data
        // You might want to fetch this data or compute it based on other factors
        if(this.premiumGoal == 0) return 0;
        return ((this.totalPremiumSoFar / this.premiumGoal) * 100).toFixed(2);
    }

    get progressStyle() {
        return `width: ${this.progressPercentage}%`;
    }
}