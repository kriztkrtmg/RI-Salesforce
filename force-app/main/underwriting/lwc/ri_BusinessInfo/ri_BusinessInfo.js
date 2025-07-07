import { LightningElement, api, wire, track } from 'lwc';
import getPolicyData from '@salesforce/apex/RI_SubmitToUnderwriterController.getPolicyData';
import { getRecord } from 'lightning/uiRecordApi';

const SUBMISSION_FIELDS = ['Underwriting_Submission__c.Policy__c'];
const ACCOUNT_URL_PREFIX = '/lightning/r/Account/';
const POLICY_URL_PREFIX = '/lightning/r/VRNA__Policy__c/';

export default class BusinessInfo extends LightningElement {
    @api recordId;
    @track account = {};
    @track policy = {};
    @track error;
    @track loading = true;

    policyId;
    accountId;
    billingAddress = '';
    shippingAddress = '';

    @wire(getRecord, { recordId: '$recordId', fields: SUBMISSION_FIELDS })
    wiredSubmission({ error, data }) {
        if (data) {
            this.policyId = data.fields.Policy__c.value;
            if (this.policyId) {
                this.fetchPolicyData();
            }
        } else if (error) {
            this.error = error;
            this.loading = false;
        }
    }

    fetchPolicyData() {
        this.loading = true;
        getPolicyData({ policyId: this.policyId })
            .then(result => {
                this.mapPolicyData(result);
                this.error = undefined;
            })
            .catch(error => {
                this.error = error;
                this.account = {};
                this.policy = {};
            })
            .finally(() => {
                this.loading = false;
            });
    }

    mapPolicyData(policy) {
        if (!policy) {
            this.account = {};
            this.policy = {};
            this.accountId = undefined;
            this.billingAddress = '';
            this.shippingAddress = '';
            return;
        }
        const acct = policy.VRNA__Account__r || {};
        const naics = acct.Business_NAICS_Code__r || {};
        this.accountId = acct.Id;
        this.account = {
            name: policy.VRNA__First_Named_Insured__c,
            dba: acct.VRNA__D_B_A__c,
            federalTaxId: acct.VRNA__Federal_TaxID__c,
            dateBusinessStarted: acct.VRNA__Date_Business_Started__c,
            naicsCode: naics.NAICS_Code__c,
            naicsDescription: naics.NAICS_Description__c,
            naicsIndustry: naics.Industry_Title__c,
            numberOfLocations: acct.VRNA__NumberofLocations__c,
            numberOfEmployees: acct.NumberOfEmployees,
            annualRevenue: acct.AnnualRevenue,
            estimatedPayroll: acct.VRNA__Estimated_Payroll__c
        };
        this.policy = {
            policyCoverageType: policy.VRNA__Policy_Type__c,
            id: policy.Id,
            name: policy.Name
        };
        // Format addresses
        this.billingAddress = this.formatAddress(acct.BillingAddress);
        this.shippingAddress = this.formatAddress(acct.ShippingAddress);
    }

    formatAddress(addr) {
        if (!addr) return '';
        let parts = [];
        if (addr.street) parts.push(addr.street);
        if (addr.city) parts.push(addr.city);
        if (addr.state) parts.push(addr.state);
        if (addr.postalCode) parts.push(addr.postalCode);
        if (addr.country) parts.push(addr.country);
        return parts.join(', ');
    }

    get accountLink() {
        return this.accountId ? `${ACCOUNT_URL_PREFIX}${this.accountId}/view` : null;
    }
    get policyLink() {
        return this.policy?.id ? `${POLICY_URL_PREFIX}${this.policy.id}/view` : null;
    }

    get leftFields() {
        return [
            { label: '(First) Named Insured', value: this.account?.name },
            { label: 'Policy / Coverage Type', value: this.policy?.policyCoverageType },
            { label: 'Date Business Started', value: this.account?.dateBusinessStarted },
            { label: 'NAICS Description', value: this.account?.naicsDescription },
            { label: 'Number of Locations', value: this.account?.numberOfLocations },
            { label: 'Annual Revenue', value: this.account?.annualRevenue },
            { label: 'Years of Experience', value: this.yearsOfExperience },
            { label: 'Billing Address', value: this.billingAddress },
        ];
    }

    get rightFields() {
        return [
            { label: 'DBA', value: this.account?.dba },
            { label: 'Federal Tax ID', value: this.account?.federalTaxId },
            { label: 'NAICS Code', value: this.account?.naicsCode },
            { label: 'NAICS Industry', value: this.account?.naicsIndustry },
            { label: '# of Employees', value: this.account?.numberOfEmployees },
            { label: 'Estimated Payroll', value: this.account?.estimatedPayroll },
            { label: 'Shipping Address', value: this.shippingAddress },
        ];
    }

    get yearsOfExperience() {
        const businessStartedDate = this.account?.dateBusinessStarted;
        if (!businessStartedDate) {
          return '';
        }
        
        const startDate = new Date(businessStartedDate);
        const currentDate = new Date();
        const yearsDiff = currentDate.getFullYear() - startDate.getFullYear();
        const monthDiff = currentDate.getMonth() - startDate.getMonth();
        
        // Adjust for months
        let years = yearsDiff;
        if (monthDiff < 0 || (monthDiff === 0 && currentDate.getDate() < startDate.getDate())) {
          years--;
        }
        
        return years >= 0 ? years.toString() : '0';
      }
}
