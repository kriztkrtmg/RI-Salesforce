import { LightningElement, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';


import Id from '@salesforce/user/Id';
import userProducerField from '@salesforce/schema/User.VRNA__Producer__c';
import userCSRField from '@salesforce/schema/User.CSR__c';
import userAccountManagerField from '@salesforce/schema/User.VRNA__Account_Manager__c';
import userNameField from '@salesforce/schema/User.Name';

export default class RiConsolidatedPolicyPipeline extends LightningElement {
    @track selectedTabId = 'new-business';
    @track userRoleInfo;
    @track isLoading = true;
    @track error;

    @wire(getRecord, {
        recordId: Id,
        fields: [userProducerField, userCSRField, userAccountManagerField, userNameField]
    })
    currentUserInfo({error, data}) {
        this.isLoading = false;
        if (data) {
            this.userRoleInfo = {
                userName: data.fields.Name.value,
                isProducer: data.fields.VRNA__Producer__c.value === true,
                isCSR: data.fields.CSR__c.value === true,
                isAccountManager: data.fields.VRNA__Account_Manager__c.value === true,
                isRenegadeAdmin: data.fields.Name.value === 'Renegade System'
            };
            this.determineDefaultTab();
        } else if (error) {
            this.error = error;
            this.selectedTabId = 'new-business'; //Default to new-business tab if there's an error
        }
    }

    determineDefaultTab() {
        if (!this.userRoleInfo) {
            this.selectedTabId = 'new-business';
            return;
        }

        // If user is Producer, default to New Business
        if (this.userRoleInfo.isProducer) {
            this.selectedTabId = 'new-business';
            return;
        }

        // If user is AM or CSR, default to Renewals
        if (this.userRoleInfo.isAccountManager || this.userRoleInfo.isCSR) {
            this.selectedTabId = 'renewals';
            return;
        }

        // Default fallback
        this.selectedTabId = 'new-business';
    }

    handleTabSelect(event) {
        this.selectedTabId = event.detail.tabId;
    }

    // Computed properties to control tab visibility
    get showNewBusinessTab() {
        return true;
    }

    get showRenewalsTab() {
        return true;
    }

    get showCancellationsTab() {
        return this.userRoleInfo?.isRenegadeAdmin;
    }
}