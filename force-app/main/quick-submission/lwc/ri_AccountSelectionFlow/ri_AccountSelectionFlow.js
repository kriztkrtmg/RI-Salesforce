import { LightningElement, track, wire } from 'lwc';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import getProspectivePolicies from '@salesforce/apex/RI_QuickSubmissionService.getProspectivePolicies';

export default class RiAccountSelectionFlow extends LightningElement {
    @track selectedAccountId = '';
    @track selectedPolicyId = '';

    @track accountPolicies = [];
    @track accountDetails = null;

    @track isLoading = false;

    @track accountFilter = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'like',
                value: '%Business%'
            },
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'like',
                value: '%Individual%'
            }
        ],
        filterLogic: '1 OR 2'
    };


    @wire(getProspectivePolicies, { accountId: "$selectedAccountId" })
    wiredPolicies({ data, error }) {
      if (data) {
        this.accountPolicies = data;
      } else if (error) {
        console.error('Error fetching policies:', error);
      }
    }

    @wire(getRecord, { recordId: "$selectedAccountId", fields: ["Name", "VRNA__Email__c", "Phone", "BillingStreet", "BillingCity", "BillingState", "BillingPostalCode"] })
    wiredAccount({ data, error }) {
      console.log('account details data', data);
      if (data) {
        this.accountDetails = data;
      } else if (error) {
        console.error('Error fetching account:', error);
      }
    }

    handleAccountSelectionChange(event) {
        this.selectedAccountId = event.detail.value;
    }

    handlePolicySelected(event) {
        this.selectedPolicyId = event.detail.value;
    }

    handleSubmit(event) {
        event.preventDefault();
        this.dispatchEvent(new CustomEvent('accountselected', { detail: {
          account: this.selectedAccountId,
          // policy: this.accountPolicies
        } }));
    }
}