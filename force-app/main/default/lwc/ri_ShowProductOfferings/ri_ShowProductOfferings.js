import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues, getObjectInfo} from 'lightning/uiObjectInfoApi';
import { refreshApex } from '@salesforce/apex';
import getAccountOfferings from '@salesforce/apex/RI_ProductOfferingsController.getProductOfferings';
import upsertAccountOfferings from '@salesforce/apex/RI_ProductOfferingsController.upsertProductOffering';
import deleteAccountOfferings from '@salesforce/apex/RI_ProductOfferingsController.deleteProductOffering';
import getPoliciesForAccount from '@salesforce/apex/RI_ProductOfferingsController.getPoliciesForAccount';
import POLICY_TYPE_C from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import POLICY_OBJECT from "@salesforce/schema/VRNA__Policy__c";

export default class Ri_ShowProductOfferings extends LightningElement {
    @api recordId;
    @track opportunities = [];
    @track error;
    @track isModalOpen = false;
    @track currentOpportunity = {};
    @track policyOptions = [];
    @track policyTypeOptions = [];
    @track currentPolicyId;
    @track masterAccount;
    wiredOpportunitiesResult;
    @track clPolicyRecord = '';
    @track plPolicyRecord = '';

    // Getting record types for PL Prospective and CL Prospective
    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT }) wireAccountData(objectInfo,error){
        if(objectInfo){            
            let recordTypeInfo = objectInfo?.data?.recordTypeInfos;
            if(recordTypeInfo){
                this.clPolicyRecord = Object.keys(recordTypeInfo).find(rtype=>(recordTypeInfo[rtype].name === 'Prospective CL'));   
                this.plPolicyRecord = Object.keys(recordTypeInfo).find(rtype=>(recordTypeInfo[rtype].name === 'Prospective PL'));  
            }
        } else if (error) {
            this.error = error;
        }
    }

    // Getting PL Policy Types
    @wire(getPicklistValues, { recordTypeId: '$plPolicyRecord', fieldApiName: POLICY_TYPE_C })
    wiredPLPicklistValues({ error, data }) {
        if (data) {
            this.policyTypeOptions = data.values;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policyTypeOptions = '';
        }
    };

    // Getting CL Policy Types
    @wire(getPicklistValues, { recordTypeId: '$clPolicyRecord', fieldApiName: POLICY_TYPE_C })
    wiredCLPicklistValues({ error, data }) {
        if (data) {
            this.policyTypeOptions = this.policyTypeOptions.concat(data.values);
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policyTypeOptions = '';
        }
    };

    @wire(getAccountOfferings, { recordId: '$recordId' })
    wiredOpportunities(result) {
        this.wiredOpportunitiesResult = result;
        if (result.data) {
            this.opportunities = this.prepareData(result.data);
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.opportunities = undefined;
        }
    }

    @wire(getPoliciesForAccount, { recordId: '$recordId' })
    wiredPolicies({ error, data }) {
        if (data) {
            this.policyOptions = data.map(policy => ({
                label: `${policy.Name}`,
                value: policy.Id
            }));
            if (data[0])
                this.masterAccount = data[0].VRNA__Account__c;
        } else if (error) {
            console.error('Error fetching policies:', error);
        }
    }

    get modalTitle() {
        return this.currentOpportunity.Id ? 'Edit Cross-Sell Opportunity' : 'New Cross-Sell Opportunity';
    }

    get interestLevelOptions() {
        return [
            { label: 'Yes', value: 'Yes' },
            { label: 'Maybe', value: 'Maybe' },
            { label: 'No', value: 'No' }
        ];
    }

    get hasOpportunities() {
        return this.opportunities && (this.opportunities? this.opportunities.length > 0: false);
    }

    get isAccountRecord(){
        return this.recordId.startsWith('001');
    }

    handlePolicyChange(event) {
        this.currentOpportunity.Master_Policy__c = event.detail.value;
        this.currentPolicyId = event.detail.value;
    }

    prepareData(data) {
        return data.map(row => {
            return {
                ...row,
                rowStyle: this.getRowStyle(row.Interested__c),
                OriginalPolicyUrl: row.Master_Policy__c!= null? `/lightning/r/Policy__c/${row.Master_Policy__c}/view`: '',
                OriginalPolicyName: row.Master_Policy__c!= null? row.Master_Policy__r.Name:''
            };
        });
    }

    getRowStyle(interestLevel) {
        if (!interestLevel) return '';
        switch (interestLevel.toLowerCase()) {
            case 'yes':
                return 'background-color: #c1f5ce;';
            case 'maybe':
                return 'background-color: #eda668;';
            case 'no':
                return 'background-color: #f58c95;';
            default:
                return '';
        }
    }

    refreshData() {
        this.wiredOpportunities({ recordId: this.recordId });
    }

    handleRefresh() {
        refreshApex(this.wiredOpportunitiesResult);
    }

    handleNew() {        
        this.currentOpportunity = { 
            Master_Account__c: this.recordId.startsWith('001')?   this.recordId : this.masterAccount,
            Master_Policy__c: this.recordId.startsWith('001') ? null: this.recordId
        };
        this.isModalOpen = true;
    }

    handleEdit(event) {
        const opportunityId = event.target.dataset.id;
        this.currentOpportunity = { ...this.opportunities.find(opp => opp.Id === opportunityId) };
        this.currentPolicyId = this.currentOpportunity.Master_Policy__c;
        this.isModalOpen = true;
    }

    handleDelete(event) {
        const opportunityId = event.target.dataset.id;
        deleteAccountOfferings({ offeringId: opportunityId })
            .then(() => {
                this.showToast('Success', 'Cross-Sell Opportunity deleted', 'success');
                this.handleRefresh();
            })
            .catch(error => {
                this.showToast('Error', 'Error deleting Cross-Sell Opportunity', 'error');
                console.error('Error deleting opportunity:', error);
            });
    }

    handleModalClose() {
        this.isModalOpen = false;
    }

    handleSave() {
        upsertAccountOfferings({ offering: this.currentOpportunity })
            .then(() => {
                this.showToast('Success', 'Cross-Sell Opportunity saved', 'success');
                this.isModalOpen = false;
                this.handleRefresh();
            })
            .catch(error => {
                this.showToast('Error', 'Error saving Cross-Sell Opportunity', 'error');
                console.error('Error saving opportunity:', error);
            });
    }

    handleInputChange(event) {
        const field = event.target.dataset.field;
        this.currentOpportunity[field] = event.target.value;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            }),
        );
    }
}