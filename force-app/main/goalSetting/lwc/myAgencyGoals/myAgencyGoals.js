import { LightningElement, api, wire } from 'lwc';
import getAllAgencyMembersForUser from '@salesforce/apex/RI_GoalSettingHelper.getAllAgencyMembersForUser';
import USER_ID from '@salesforce/user/Id';

export default class MyAgencyGoals extends LightningElement {
    @api accumulatedPremium = 30000;
    @api totalPremium = 100000;
    @api userId = USER_ID;
    showProgress = true;
    producers = [];

    @wire(getAllAgencyMembersForUser, { userId: '$userId' }) allProducers({ data, error }) {
        if (data) {
            // Transform the data to include a new property with the extracted User Name
            this.producers = data.map(record => {
                return {
                    ...record,
                    userName : record.User__r ? record.User__r.Name : null,
                    agencyName: record.Agency__r.Name,
                    producerEmail: record.User__r ? record.User__r.Email : null,
                };
            });
        } else if (error) {
            this.showToast('error', 'error', error.body.message, 'dismissible');
        }
    }

    get progressPercentage() {
        return ((this.accumulatedPremium / this.totalPremium) * 100).toFixed(2);
    }

    get progressStyle() {
        return `width: ${this.progressPercentage}%`;
    }
}
