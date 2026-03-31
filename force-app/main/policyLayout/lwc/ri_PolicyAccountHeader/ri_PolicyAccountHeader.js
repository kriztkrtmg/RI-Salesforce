import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// Policy field to get Account ID
import POLICY_ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

// Account fields
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNT_ID_FIELD from '@salesforce/schema/Account.Id';
import ACCOUNT_OWNER_NAME_FIELD from '@salesforce/schema/Account.Owner.Name';
import ACCOUNT_OWNER_ID_FIELD from '@salesforce/schema/Account.OwnerId';
import ACCOUNT_TIER_FIELD from '@salesforce/schema/Account.Customer_Tier__c';
import ACCOUNT_TYPE_FIELD from '@salesforce/schema/Account.Type';
import ACCOUNT_CUSTOMER_SINCE_FIELD from '@salesforce/schema/Account.CreatedDate';
import ACCOUNT_ANNUALIZED_PREMIUM_FIELD from '@salesforce/schema/Account.Customer_Segmentation_Annual_Premium__c';
import ACCOUNT_PL_POLICIES_FIELD from '@salesforce/schema/Account.VRNA__Total_In_Force_PL_Policies__c';
import ACCOUNT_CL_POLICIES_FIELD from '@salesforce/schema/Account.VRNA__Total_In_Force_CL_Policies__c';

export default class RiPolicyAccountHeader extends LightningElement {
    @api recordId; // This is the Policy record ID
    emptyValue = '—';

    // Account data
    accountId;
    accountName;
    accountOwnerId;
    accountOwnerName;
    tier;
    type;
    customerSince;
    annualizedPremium;
    plPolicies;
    clPolicies;

    // First wire: Get Account ID from Policy
    @wire(getRecord, {
        recordId: '$recordId',
        fields: [POLICY_ACCOUNT_FIELD]
    })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, POLICY_ACCOUNT_FIELD);
        } else if (error) {
            this.accountId = null;
        }
    }

    // Second wire: Get Account details using Account ID from Policy
    @wire(getRecord, {
        recordId: '$accountId',
        fields: [
            ACCOUNT_NAME_FIELD,
            ACCOUNT_ID_FIELD,
            ACCOUNT_OWNER_NAME_FIELD,
            ACCOUNT_OWNER_ID_FIELD,
            ACCOUNT_TIER_FIELD,
            ACCOUNT_TYPE_FIELD,
            ACCOUNT_CUSTOMER_SINCE_FIELD,
            ACCOUNT_ANNUALIZED_PREMIUM_FIELD,
            ACCOUNT_PL_POLICIES_FIELD,
            ACCOUNT_CL_POLICIES_FIELD
        ]
    })
    wiredAccount({ error, data }) {
        if (data) {
            this.accountName = getFieldValue(data, ACCOUNT_NAME_FIELD);
            this.accountOwnerName = getFieldValue(data, ACCOUNT_OWNER_NAME_FIELD);
            this.accountOwnerId = getFieldValue(data, ACCOUNT_OWNER_ID_FIELD);
            this.tier = getFieldValue(data, ACCOUNT_TIER_FIELD);
            this.type = getFieldValue(data, ACCOUNT_TYPE_FIELD);
            this.customerSince = getFieldValue(data, ACCOUNT_CUSTOMER_SINCE_FIELD);
            this.annualizedPremium = getFieldValue(data, ACCOUNT_ANNUALIZED_PREMIUM_FIELD);
            this.plPolicies = getFieldValue(data, ACCOUNT_PL_POLICIES_FIELD);
            this.clPolicies = getFieldValue(data, ACCOUNT_CL_POLICIES_FIELD);
        } else if (error) {
            this.accountName = '';
            this.accountOwnerName = '';
            this.accountOwnerId = '';
            this.tier = '';
            this.type = '';
            this.customerSince = '';
            this.annualizedPremium = '';
            this.plPolicies = null;
            this.clPolicies = null;
        }
    }

    // Computed Properties
    get accountUrl() {
        return this.accountId ? `/lightning/r/Account/${this.accountId}/view` : null;
    }

    get getDisplayAccountName() {
        return this.accountName || this.emptyValue;
    }

    get getDisplayAccountOwnerName() {
        return this.accountOwnerName || this.emptyValue;
    }

    get getDisplayTier() {
        return this.tier || this.emptyValue;
    }

    get getDisplayType() {
        return this.type || this.emptyValue;
    }

    get getDisplayCustomerSince() {
        if (this.customerSince) {
            const date = new Date(this.customerSince);
            const options = { day: 'numeric', month: 'short', year: 'numeric' };
            return date.toLocaleDateString('en-US', options);
        }
        return this.emptyValue;
    }

    get hasAnnualizedPremium() {
        return this.annualizedPremium !== null && this.annualizedPremium !== undefined && this.annualizedPremium !== '';
    }

    get getPoliciesOpportunities() {
        const pl = this.plPolicies || 0;
        const cl = this.clPolicies || 0;
        return `${pl} | ${cl}`;
    }
}
