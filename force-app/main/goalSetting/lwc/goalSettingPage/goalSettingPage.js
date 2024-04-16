import { LightningElement, wire, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getAllAgencyMembersForUser from '@salesforce/apex/RI_GoalSettingHelper.getAllAgencyMembersForUser';
import USER_ID from '@salesforce/user/Id';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const columns = [
    { label: 'Agency', fieldName: 'agencyName', sortable: true },
    { label:'Member Name',type: 'button', 
    typeAttributes: { label: { fieldName: 'userName' } ,name: 'viewDetails', variant: 'base' }},
    { label: 'Member Role', fieldName: 'memberRole', sortable: true },
    { label: 'Email', fieldName: 'producerEmail', sortable: true },
];

export default class GoalSettingPage extends NavigationMixin(LightningElement) {
    columns = columns;
    filteredData = [];
    @api userId = USER_ID;

    @wire(getAllAgencyMembersForUser, { userId: '$userId' }) allProducers({ data, error }) {
        if (data) {
            // Transform the data to include a new property with the extracted User Name
            this.filteredData = data.map(record => {
                return {
                    ...record,
                    userName : record.User__r ? record.User__r.Name : null,
                    agencyName: record.Agency__r.Name,
                    producerEmail: record.User__r ? record.User__r.Email : null,
                    memberRole: record.Agency_Member_Role__c
                };
            });
        } else if (error) {
            this.showToast('error', error.body.message, 'error');
        }
    }

    handleRowAction(event) {
        const action = event.detail.action;
        const row = event.detail.row;

        if (action.name === 'viewDetails') {
            // Navigate to the record page
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: row.Id,
                    objectApiName: 'Agency_Member__c', // Replace with the actual API name of your object
                    actionName: 'view',
                },
            });
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }
}
