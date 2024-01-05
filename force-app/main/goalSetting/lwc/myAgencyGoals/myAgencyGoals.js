import { LightningElement, api, wire,  } from 'lwc';
import getAllAgencyMembersForUser from '@salesforce/apex/RI_GoalSettingHelper.getAllAgencyMembersForUser';
import getProducerGoals from '@salesforce/apex/RI_GoalSettingHelper.getProducerGoals';
import USER_ID from '@salesforce/user/Id';

export default class MyAgencyGoals extends LightningElement {
    @api accumulatedPremium = 30000;
    @api totalPremium = 100000;
    @api userId = USER_ID;
    showProgress = true;
    @api producers = [];
    @api _selectedYear = new Date().getFullYear();
    @api _selectedMonth = new Date().getMonth() + 1; // Convert to '01' format

    handleYearChange(event) {
        this._selectedYear =  Number(event.target.value);
    }
    @api
    get selectedMonth() {
        return this._selectedMonth;
    }

    @api
    get getProducers() {
        if(this.producers==null)return [];
        return this.producers?.map((producer)=>producer.User__c);
    }

    @api
    get selectedYear() {
        return this._selectedYear;
    }

    handleMonthChange(event) {
        this._selectedMonth = Number(event.target.value);
    }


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
            }) ?? [];
        } else if (error) {
            this.showToast('error', 'error', error.body.message, 'dismissible');
        }
    }

}
