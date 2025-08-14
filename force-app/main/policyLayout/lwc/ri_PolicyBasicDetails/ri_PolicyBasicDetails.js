import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.Name';
import RECORDTYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import CURRENT_ANNUAL_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Current_Annual_Premium__c';
import EXPIRY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import RISK_CATEGORY_FIELD from '@salesforce/schema/VRNA__Policy__c.Risk_Category__c';
import ACCOUNT_MANAGER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account_Manager__r.Name';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__r.Name';
import OLD_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.Old_Producer__c';
import CSR_FIELD from '@salesforce/schema/VRNA__Policy__c.Customer_Service_Representative__r.Name';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import RISK_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import PRIOR_POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__c';
import SUPERSEDED_POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Superseded_By__c';
import PRIOR_POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Name';
import SUPERSEDED_POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Superseded_By__r.Name';
import HOUSE_CHECK_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';

export default class RiPolicyBasicDetails extends LightningElement {
    @api recordId;

    name;
    recordType;
    status;
    currentAnnualPremium;
    expiry;
    riskCategory;
    accountManager;
    csr;
    branch;
    department;
    primaryProducer;
    oldProducer;
    policyNumber;
    riskState;
    priorPolicyId;
    priorPolicyName;
    supersededPolicyId;
    supersededPolicyName;
    riskAddressStreet;
    riskAddressCity;
    riskAddressState;
    riskAddressPostalCode;
    riskAddressCountry;
    isHousePolicy;

    @wire(getRecord, { recordId: '$recordId', fields: [
        NAME_FIELD,
        RECORDTYPE_FIELD,
        STATUS_FIELD,
        CURRENT_ANNUAL_PREMIUM_FIELD,
        EXPIRY_FIELD,
        RISK_CATEGORY_FIELD,
        ACCOUNT_MANAGER_FIELD,
        PRIMARY_PRODUCER_FIELD,
        OLD_PRODUCER_FIELD,
        CSR_FIELD,
        BRANCH_FIELD,
        DEPARTMENT_FIELD,
        RISK_STATE_FIELD,
        POLICY_NUMBER_FIELD,
        PRIOR_POLICY_NUMBER_FIELD,
        PRIOR_POLICY_NAME_FIELD,
        SUPERSEDED_POLICY_NUMBER_FIELD,
        SUPERSEDED_POLICY_NAME_FIELD,
        'VRNA__Policy__c.Risk_Address__Street__s',
        'VRNA__Policy__c.Risk_Address__City__s',
        'VRNA__Policy__c.Risk_Address__StateCode__s',
        'VRNA__Policy__c.Risk_Address__PostalCode__s',
        'VRNA__Policy__c.Risk_Address__CountryCode__s',
        HOUSE_CHECK_FIELD
    ] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.name = getFieldValue(data, NAME_FIELD);
            this.recordType = getFieldValue(data, RECORDTYPE_FIELD);
            this.status = getFieldValue(data, STATUS_FIELD);
            this.currentAnnualPremium = getFieldValue(data, CURRENT_ANNUAL_PREMIUM_FIELD);
            this.expiry = getFieldValue(data, EXPIRY_FIELD);
            this.riskCategory = getFieldValue(data, RISK_CATEGORY_FIELD);
            this.accountManager = getFieldValue(data, ACCOUNT_MANAGER_FIELD);
            this.primaryProducer = getFieldValue(data, PRIMARY_PRODUCER_FIELD);
            this.oldProducer = getFieldValue(data, OLD_PRODUCER_FIELD);
            this.csr = getFieldValue(data, CSR_FIELD);
            this.branch = getFieldValue(data, BRANCH_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
            this.riskState = getFieldValue(data, RISK_STATE_FIELD);
            this.policyNumber = getFieldValue(data, POLICY_NUMBER_FIELD);
            this.priorPolicyId = getFieldValue(data, PRIOR_POLICY_NUMBER_FIELD);
            this.priorPolicyName = getFieldValue(data, PRIOR_POLICY_NAME_FIELD);
            this.supersededPolicyId = getFieldValue(data, SUPERSEDED_POLICY_NUMBER_FIELD);
            this.supersededPolicyName = getFieldValue(data, SUPERSEDED_POLICY_NAME_FIELD);
            this.riskAddressStreet = getFieldValue(data, 'VRNA__Policy__c.Risk_Address__Street__s');
            this.riskAddressCity = getFieldValue(data, 'VRNA__Policy__c.Risk_Address__City__s');
            this.riskAddressState = getFieldValue(data, 'VRNA__Policy__c.Risk_Address__StateCode__s');
            this.riskAddressPostalCode = getFieldValue(data, 'VRNA__Policy__c.Risk_Address__PostalCode__s');
            this.riskAddressCountry = getFieldValue(data, 'VRNA__Policy__c.Risk_Address__CountryCode__s');
            this.isHousePolicy = getFieldValue(data, HOUSE_CHECK_FIELD);
        } else if (error) {
            this.name = 'Error';
            this.recordType = '';
            this.status = '';
            this.currentAnnualPremium = '';
            this.expiry = '';
            this.riskCategory = '';
            this.accountManager = '';
            this.primaryProducer = '';
            this.csr = '';
            this.branch = '';
            this.department = '';
            this.riskState = '';
            this.policyNumber = '';
            this.priorPolicyId = '';
            this.priorPolicyName = '';
            this.supersededPolicyId = '';
            this.supersededPolicyName = '';
            this.riskAddressStreet = '';
            this.riskAddressCity = '';
            this.riskAddressState = '';
            this.riskAddressPostalCode = '';
            this.riskAddressCountry = '';
            this.isHousePolicy = false;
        }
    }

    get priorPolicyUrl() {
        return this.priorPolicyId ? `/lightning/r/VRNA__Policy__c/${this.priorPolicyId}/view` : null;
    }
    get supersededPolicyUrl() {
        return this.supersededPolicyId ? `/lightning/r/VRNA__Policy__c/${this.supersededPolicyId}/view` : null;
    }
    get showOldProducer(){
        return this.recordType
            && this.recordType.startsWith('Renewal')
            && this.oldProducer !== null
            && this.oldProducer !== '';
        }

    get getDisplayPrimaryProducer() {
        return this.primaryProducer || '--';
    }

    get getDisplayAccountManager() {
        return this.accountManager || '--';
    }

    get getDisplayCsr() {
        return this.csr || '--';
    }

    get getDisplayDepartment() {
        return this.department || '--';
    }

    get getDisplayBranch() {
        return this.branch || '--';
    }

    get getDisplayOldProducer() {
        return this.oldProducer || '--';
    }

    get getDisplayPolicyNumber() {
        return this.policyNumber || '--';
    }

    get getDisplayRecordType() {
        return this.recordType || '--';
    }

    get hasCurrentAnnualPremium() {
        return this.currentAnnualPremium !== null && this.currentAnnualPremium !== '';
    }

    get getDisplayExpiry() {
        return this.expiry || '--';
    }

    get getDisplayStatus() {
        return this.status || '--';
    }

    get getDisplayPriorPolicyName() {
        return this.priorPolicyName || '--';
    }

    get getDisplaySupersededPolicyName() {
        return this.supersededPolicyName || '--';
    }

    get getRiskStreetAndCity(){
        const street = this.riskAddressStreet || '';
        const city = this.riskAddressCity || '';
        const combined = [street, city].filter(part => part).join(', ');
        return combined || '--';
    }

    get getRiskStateAndZip() {
        const state = this.riskAddressState || '';
        const zip = this.riskAddressPostalCode || '';
        const combined = [state, zip].filter(part => part).join(' - ');
        return combined || '--';
    }

    get getRiskAddressCountry() {
        return this.riskAddressCountry || '--';
    }

    get getDisplayRiskState() {
        return this.riskState || '--';
    }
}