import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.Name';
import RECORDTYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import CURRENT_ANNUAL_PREMIUM_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Current_Annual_Premium__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import EXPIRY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import RISK_CATEGORY_FIELD from '@salesforce/schema/VRNA__Policy__c.Risk_Category__c';
import ACCOUNT_MANAGER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account_Manager__r.Name';
import ACCOUNT_MANAGER_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account_Manager__c';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__r.Name';
import PRIMARY_PRODUCER_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__c';
import OLD_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.Old_Producer__c';
import CSR_FIELD from '@salesforce/schema/VRNA__Policy__c.Customer_Service_Representative__r.Name';
import CSR_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.Customer_Service_Representative__c';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import AGENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency__c';
import RISK_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import PRIOR_POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__c';
import SUPERSEDED_POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Superseded_By__c';
import PRIOR_POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Name';
import SUPERSEDED_POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Superseded_By__r.Name';
import HOUSE_CHECK_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';
import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__r.Name';
import ISSUING_CARRIER_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__r.Name';
import BILLING_COMPANY_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';

export default class RiPolicyBasicDetails extends LightningElement {
    @api recordId;
    emptyValue = '—';

    name;
    recordType;
    status;
    currentAnnualPremium;
    effectiveDate;
    expiry;
    riskCategory;
    accountManager;
    accountManagerId;
    csr;
    csrId;
    branch;
    department;
    agency;
    primaryProducer;
    primaryProducerId;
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
    issuingCarrier;
    issuingCarrierId;
    billingCompany;
    billingCompanyId;
    
    @wire(getRecord, { recordId: '$recordId', fields: [
        NAME_FIELD,
        RECORDTYPE_FIELD,
        STATUS_FIELD,
        CURRENT_ANNUAL_PREMIUM_FIELD,
        EFFECTIVE_DATE_FIELD,
        EXPIRY_FIELD,
        RISK_CATEGORY_FIELD,
        ACCOUNT_MANAGER_FIELD,
        ACCOUNT_MANAGER_ID_FIELD,
        PRIMARY_PRODUCER_FIELD,
        PRIMARY_PRODUCER_ID_FIELD,
        OLD_PRODUCER_FIELD,
        CSR_FIELD,
        CSR_ID_FIELD,
        BRANCH_FIELD,
        DEPARTMENT_FIELD,
        AGENCY_FIELD,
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
        HOUSE_CHECK_FIELD,
        ISSUING_CARRIER_FIELD,
        ISSUING_CARRIER_ID_FIELD,
        BILLING_COMPANY_FIELD,
        BILLING_COMPANY_ID_FIELD
    ] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.name = getFieldValue(data, NAME_FIELD);
            this.recordType = getFieldValue(data, RECORDTYPE_FIELD);
            this.status = getFieldValue(data, STATUS_FIELD);
            this.currentAnnualPremium = getFieldValue(data, CURRENT_ANNUAL_PREMIUM_FIELD);
            this.effectiveDate = getFieldValue(data, EFFECTIVE_DATE_FIELD);
            this.expiry = getFieldValue(data, EXPIRY_FIELD);
            this.riskCategory = getFieldValue(data, RISK_CATEGORY_FIELD);
            this.accountManager = getFieldValue(data, ACCOUNT_MANAGER_FIELD);
            this.accountManagerId = getFieldValue(data, ACCOUNT_MANAGER_ID_FIELD);
            this.primaryProducer = getFieldValue(data, PRIMARY_PRODUCER_FIELD);
            this.primaryProducerId = getFieldValue(data, PRIMARY_PRODUCER_ID_FIELD);
            this.oldProducer = getFieldValue(data, OLD_PRODUCER_FIELD);
            this.csr = getFieldValue(data, CSR_FIELD);
            this.csrId = getFieldValue(data, CSR_ID_FIELD);
            this.branch = getFieldValue(data, BRANCH_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
            this.agency = getFieldValue(data, AGENCY_FIELD);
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
            this.issuingCarrier = getFieldValue(data, ISSUING_CARRIER_FIELD);
            this.issuingCarrierId = getFieldValue(data, ISSUING_CARRIER_ID_FIELD);
            this.billingCompany = getFieldValue(data, BILLING_COMPANY_FIELD);
            this.billingCompanyId = getFieldValue(data, BILLING_COMPANY_ID_FIELD);
        } else if (error) {
            this.name = 'Error';
            this.recordType = '';
            this.status = '';
            this.currentAnnualPremium = '';
            this.effectiveDate = '';
            this.expiry = '';
            this.riskCategory = '';
            this.accountManager = '';
            this.accountManagerId = '';
            this.primaryProducer = '';
            this.primaryProducerId = '';
            this.csr = '';
            this.csrId = '';
            this.branch = '';
            this.department = '';
            this.agency = '';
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
            this.issuingCarrier = '';
            this.issuingCarrierId = '';
            this.billingCompany = '';
            this.billingCompanyId = '';
        }
    }

    get priorPolicyUrl() {
        return this.priorPolicyId ? `/lightning/r/VRNA__Policy__c/${this.priorPolicyId}/view` : null;
    }
    get supersededPolicyUrl() {
        return this.supersededPolicyId ? `/lightning/r/VRNA__Policy__c/${this.supersededPolicyId}/view` : null;
    }

    get primaryProducerUrl() {
        return this.primaryProducerId ? `/lightning/r/User/${this.primaryProducerId}/view` : null;
    }

    get accountManagerUrl() {
        return this.accountManagerId ? `/lightning/r/User/${this.accountManagerId}/view` : null;
    }

    get csrUrl() {
        return this.csrId ? `/lightning/r/User/${this.csrId}/view` : null;
    }

    get issuingCarrierUrl() {
        return this.issuingCarrierId ? `/lightning/r/Account/${this.issuingCarrierId}/view` : null;
    }

    get billingCompanyUrl() {
        return this.billingCompanyId ? `/lightning/r/Account/${this.billingCompanyId}/view` : null;
    }
    get showOldProducer(){
        return this.recordType
            && this.recordType.startsWith('Renewal')
            && this.oldProducer !== null
            && this.oldProducer !== '';
        }

    get getDisplayPrimaryProducer() {
        return this.primaryProducer || this.emptyValue;
    }

    get getDisplayAccountManager() {
        return this.accountManager || this.emptyValue;
    }

    get getDisplayCsr() {
        return this.csr || this.emptyValue;
    }

    get getDisplayDepartment() {
        return this.department || this.emptyValue;
    }

    get getDisplayAgency() {
        return this.agency || this.emptyValue;
    }

    get getDisplayBranch() {
        return this.branch || this.emptyValue;
    }

    get getDisplayOldProducer() {
        return this.oldProducer || this.emptyValue;
    }

    get getDisplayPolicyNumberTruncated() {
        if (!this.policyNumber || this.policyNumber === this.emptyValue) {
            return this.emptyValue;
        }
        const policyNumberStr = String(this.policyNumber);
        if (policyNumberStr.length > 10) {
            return policyNumberStr.substring(0, 10) + '...';
        }
        return policyNumberStr;
    }

    get getDisplayRecordType() {
        return this.recordType || this.emptyValue;
    }

    get hasCurrentAnnualPremium() {
        return this.currentAnnualPremium !== null && this.currentAnnualPremium !== '';
    }

    get getDisplayEffectiveDate() {
        if (!this.effectiveDate) return this.emptyValue;
        const date = new Date(this.effectiveDate);
        const month = date.toLocaleString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
    }

    get getDisplayExpiry() {
        if (!this.expiry) return this.emptyValue;
        const date = new Date(this.expiry);
        const month = date.toLocaleString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
    }

    get getDisplayStatus() {
        return this.status || this.emptyValue;
    }

    get getDisplayPriorPolicyName() {
        return this.priorPolicyName || this.emptyValue;
    }

    get getDisplaySupersededPolicyName() {
        return this.supersededPolicyName || this.emptyValue;
    }

    get getDisplayRiskState() {
        return this.riskState || this.emptyValue;
    }

    get getDisplayIssuingCarrier() {
        return this.issuingCarrier || this.emptyValue;
    }

    get getDisplayBillingCompany() {
        return this.billingCompany || this.emptyValue;
    }

    get getRiskAddress() {
        const street = this.riskAddressStreet || '';
        const city = this.riskAddressCity || '';

        const state = this.riskAddressState || '';
        const zip = this.riskAddressPostalCode || '';
        const stateZip = state && zip ? `${state} ${zip}` : state;

        const countryCode = this.riskAddressCountry || '';
        const countryName = countryCode && countryCode === 'US' ? 'United States' : countryCode;

        const combined = [street, city, stateZip, countryName].filter(part => part).join(', ');
        return combined || this.emptyValue;
    }

    get hasPolicyNumber() {
        return this.policyNumber !== null && this.policyNumber !== undefined && this.policyNumber !== '';
    }

    copyPolicyNumber() {
        if (this.policyNumber) {
            navigator.clipboard.writeText(this.policyNumber).then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Policy number copied to clipboard',
                        variant: 'success',
                        mode: 'dismissable'
                    })
                );
            }).catch(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Failed to copy policy number',
                        variant: 'error',
                        mode: 'dismissable'
                    })
                );
            });
        }
    }
}