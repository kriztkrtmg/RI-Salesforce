import { LightningElement, api, wire, track } from 'lwc';
import getTotalPremiumForCurrentMonth from '@salesforce/apex/RI_GoalSettingHelper.getTotalPremiumForCurrentMonth';

export default class ProducerListItem extends LightningElement {
    @api producer;
    @api name;
    @api year;
    @api month;
    @track totalPremiumSoFar = 0;

    @wire(getTotalPremiumForCurrentMonth, { userId: '$producer' , year: '$year', month: '$month' }) 
    wiredTotalPremiumForCurrentMonth({ error, data = 0 }) {
        console.log(this.year);
        console.log(this.producer);
        if (data != null) {
            console.log(data);
            this.totalPremiumSoFar = Number(data).toLocaleString();
        } else if (error) {
            // Handle error appropriately
            console.error('Error fetching total premium:', error);
        }
    }

    get progressPercentage() {
        // Calculate progress percentage based on producer data
        // You might want to fetch this data or compute it based on other factors
        return ((this.totalPremiumSoFar / 500) * 100).toFixed(2);
    }

    get progressStyle() {
        return `width: ${this.progressPercentage}%`;
    }
}