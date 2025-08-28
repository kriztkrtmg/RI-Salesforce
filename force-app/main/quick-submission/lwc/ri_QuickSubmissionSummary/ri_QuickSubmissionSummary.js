import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// Account fields - using correct field API names that exist in the org
import ACCOUNT_NAME from '@salesforce/schema/Account.Name';
import ACCOUNT_FIRSTNAME from '@salesforce/schema/Account.VRNA__First_Name__c';
import ACCOUNT_LASTNAME from '@salesforce/schema/Account.VRNA__Last_Name__c';
import ACCOUNT_EMAIL from '@salesforce/schema/Account.VRNA__Email__c';
import ACCOUNT_PHONE from '@salesforce/schema/Account.Phone';
import ACCOUNT_HOME_PHONE from '@salesforce/schema/Account.Home_Phone_Number__c';
import ACCOUNT_SHIP_STREET from '@salesforce/schema/Account.ShippingStreet';
import ACCOUNT_SHIP_CITY from '@salesforce/schema/Account.ShippingCity';
import ACCOUNT_SHIP_STATE from '@salesforce/schema/Account.ShippingState';
import ACCOUNT_SHIP_POSTAL from '@salesforce/schema/Account.ShippingPostalCode';
import ACCOUNT_SHIP_COUNTRY from '@salesforce/schema/Account.ShippingCountry';

// Business fields for commercial accounts - using correct field API names
import ACCOUNT_COMPANY_NAME from '@salesforce/schema/Account.Name';
import ACCOUNT_DBA_NAME from '@salesforce/schema/Account.VRNA__D_B_A__c';
import ACCOUNT_BUSINESS_PHONE from '@salesforce/schema/Account.Phone';
import ACCOUNT_NAICS_CODE from '@salesforce/schema/Account.Business_NAICS_Code__c';

// Policy fields - using correct field API names that exist in the org
import POLICY_NUMBER from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import POLICY_STATUS from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import POLICY_TYPE from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import POLICY_EFFECTIVE from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import POLICY_EXPIRATION from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import POLICY_INITIAL_PREMIUM from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import POLICY_DEPARTMENT from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';

// Additional Policy fields from forms
import POLICY_BOUND_DATE from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import POLICY_TERM from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import POLICY_CARRIER from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';

// Billing fields - using fields that actually exist
import BILLING_FREQUENCY from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import BILLING_COMPANY from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import PAYMENT_TYPE from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';

// Additional Billing fields from forms
import BILLING_TYPE from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import INITIAL_AMOUNT_COLLECTED from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import BILLED_VIA_BROKER from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import AGENCY_CODE from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import PAY_MODE from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';

export default class RiQuickSubmissionSummary extends NavigationMixin(LightningElement) {
    @api accountId;
    @api policyId;

    @wire(getRecord, { recordId: '$accountId', fields: [
        ACCOUNT_NAME,
        ACCOUNT_FIRSTNAME,
        ACCOUNT_LASTNAME,
        ACCOUNT_EMAIL,
        ACCOUNT_PHONE,
        ACCOUNT_HOME_PHONE,
        ACCOUNT_SHIP_STREET,
        ACCOUNT_SHIP_CITY,
        ACCOUNT_SHIP_STATE,
        ACCOUNT_SHIP_POSTAL,
        ACCOUNT_SHIP_COUNTRY,
        ACCOUNT_DBA_NAME,
        ACCOUNT_NAICS_CODE
    ]})
    accountRecord;

    @wire(getRecord, { recordId: '$policyId', fields: [
        POLICY_NUMBER,
        POLICY_STATUS,
        POLICY_TYPE,
        POLICY_EFFECTIVE,
        POLICY_EXPIRATION,
        POLICY_INITIAL_PREMIUM,
        POLICY_DEPARTMENT,
        POLICY_BOUND_DATE,
        POLICY_TERM,
        POLICY_CARRIER,
        BILLING_FREQUENCY,
        BILLING_COMPANY,
        PAYMENT_TYPE,
        BILLING_TYPE,
        INITIAL_AMOUNT_COLLECTED,
        BILLED_VIA_BROKER,
        AGENCY_CODE,
        PAY_MODE
    ]})
    policyRecord;

    get accountUrl() {
        return this.accountId ? `/lightning/r/Account/${this.accountId}/view` : '#';
    }

    get policyUrl() {
        return this.policyId ? `/lightning/r/VRNA__Policy__c/${this.policyId}/view` : '#';
    }

    get isCommercialAccount() {
      return getFieldValue(this.policyRecord.data, POLICY_DEPARTMENT) === 'Commercial';
    }

    get accountName() {
        const first = getFieldValue(this.accountRecord.data, ACCOUNT_FIRSTNAME);
        const last = getFieldValue(this.accountRecord.data, ACCOUNT_LASTNAME);
        const name = getFieldValue(this.accountRecord.data, ACCOUNT_NAME);
        if (first && last) { return `${first} ${last}`; }
        return name || '-';
    }

    get accountEmail() {
        return getFieldValue(this.accountRecord.data, ACCOUNT_EMAIL) || '-';
    }

    get accountPhone() {
      return getFieldValue(this.accountRecord.data, ACCOUNT_PHONE)
        || getFieldValue(this.accountRecord.data, ACCOUNT_HOME_PHONE)
        || '-';
    }

    get accountAddress() {
      const street = getFieldValue(this.accountRecord.data, ACCOUNT_SHIP_STREET);
      const city = getFieldValue(this.accountRecord.data, ACCOUNT_SHIP_CITY);
      const state = getFieldValue(this.accountRecord.data, ACCOUNT_SHIP_STATE);
      const postal = getFieldValue(this.accountRecord.data, ACCOUNT_SHIP_POSTAL);
      if (street && city) {
          return `${street}, ${city}, ${state || ''} ${postal || ''}`.trim();
      }
      return '-';
    }

    get policyNumber() {
        return getFieldValue(this.policyRecord.data, POLICY_NUMBER) || '-';
    }

    get policyStatus() {
        return getFieldValue(this.policyRecord.data, POLICY_STATUS) || '-';
    }

    get policyType() {
        return getFieldValue(this.policyRecord.data, POLICY_TYPE) || '-';
    }

    get effectiveDate() {
        const d = getFieldValue(this.policyRecord.data, POLICY_EFFECTIVE);
        return d ? new Date(d).toLocaleDateString() : '-';
    }

    get expirationDate() {
        const d = getFieldValue(this.policyRecord.data, POLICY_EXPIRATION);
        return d ? new Date(d).toLocaleDateString() : '-';
    }

    get premiumAmount() {
        const amt = getFieldValue(this.policyRecord.data, POLICY_INITIAL_PREMIUM);
        return typeof amt === 'number' ? `$${amt.toLocaleString()}` : '-';
    }

    get policyInitialPremium() {
        return getFieldValue(this.policyRecord.data, POLICY_INITIAL_PREMIUM);
    }

    get issuingCarrierId() {
        return getFieldValue(this.policyRecord.data, POLICY_CARRIER);
    }

    get department() {
        return getFieldValue(this.policyRecord.data, POLICY_DEPARTMENT) || '-';
    }

    // Additional Policy fields
    get policyBoundDate() {
        const d = getFieldValue(this.policyRecord.data, POLICY_BOUND_DATE);
        return d ? new Date(d).toLocaleDateString() : '-';
    }

    get policyTerm() {
        return getFieldValue(this.policyRecord.data, POLICY_TERM) || '-';
    }

    // Business details for commercial accounts
    get companyName() {
        return getFieldValue(this.accountRecord.data, ACCOUNT_COMPANY_NAME) || '-';
    }

    get dbaName() {
        return getFieldValue(this.accountRecord.data, ACCOUNT_DBA_NAME) || '-';
    }

    get businessStartDate() {
        // Business start date field doesn't exist in the org
        return '-';
    }

    get businessPhone() {
        return getFieldValue(this.accountRecord.data, ACCOUNT_BUSINESS_PHONE) || '-';
    }

    get naicsCode() {
        return getFieldValue(this.accountRecord.data, ACCOUNT_NAICS_CODE) || '-';
    }

    // Billing details
    get billingFrequency() {
        return getFieldValue(this.policyRecord.data, BILLING_FREQUENCY) || '-';
    }

    get billingMethod() {
        return getFieldValue(this.policyRecord.data, BILLING_COMPANY) || '-';
    }

    get billingAccount() {
        // Billing Account field doesn't exist in the org
        return '-';
    }

    get billingContact() {
        // Billing Contact field doesn't exist in the org
        return '-';
    }

    get billingAddress() {
        // Since billing address fields don't exist on Policy, return default
        return '-';
    }

    get billingCountry() {
        // Since billing country field doesn't exist on Policy, return default
        return '-';
    }

    get paymentMethod() {
        return getFieldValue(this.policyRecord.data, PAYMENT_TYPE) || '-';
    }

    get billingCompanyName() {
        return getFieldValue(this.policyRecord.data, BILLING_COMPANY) || '-';
    }

    get billingAccountName() {
        // Billing Account field doesn't exist in the org
        return '-';
    }

    // Additional Billing fields
    get billingType() {
        return getFieldValue(this.policyRecord.data, BILLING_TYPE) || '-';
    }

    get initialAmountCollected() {
        const amt = getFieldValue(this.policyRecord.data, INITIAL_AMOUNT_COLLECTED);
        return typeof amt === 'number' ? `$${amt.toLocaleString()}` : '-';
    }

    get billedViaBroker() {
        return getFieldValue(this.policyRecord.data, BILLED_VIA_BROKER) ? 'Yes' : 'No';
    }

    get agencyCode() {
        return getFieldValue(this.policyRecord.data, AGENCY_CODE) || '-';
    }

    get payMode() {
        return getFieldValue(this.policyRecord.data, PAY_MODE) || '-';
    }

    get hasData() {
        return !!(this.accountId || this.policyId);
    }

    handleAddNew() {
        window.location.reload();
    }
}
