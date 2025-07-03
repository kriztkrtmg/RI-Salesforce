import { LightningElement, api, track, wire } from 'lwc';
import getPolicyData       from '@salesforce/apex/RI_SubmitToUnderwriterController.getPolicyData';
//import saveUnderwriterInfo from '@salesforce/apex/SubmitToUnderwriterController.saveUnderwriterInfo';
import { ShowToastEvent }  from 'lightning/platformShowToastEvent';
import { CurrentPageReference }      from 'lightning/navigation';

export default class SubmitToUnderwriterModal extends LightningElement {
  @api recordId;
  @track policy;
  @track error;
  

  @track isModalOpen = true;
  activeSections = ['business','address','priorCarrier','additional'];

  submissionReason = '';
  coverageLimits   = '';
  targetPremium    = '';

  @wire(CurrentPageReference) pageRef; // what’s in the URL/state

  get computedRecordId() {
    // The Quick Action injection, or fallback to URL param
    return (
      this.recordId ||
      this.pageRef?.state?.recordId   ||
      this.pageRef?.state?.c__recordId
    );
  }

  connectedCallback() {
    console.log('🐞 @api recordId:', this.recordId);
    console.log('🐞 pageRef.state:', JSON.stringify(this.pageRef?.state));
    console.log('🐞 computedRecordId:', this.computedRecordId);
    // now use computedRecordId everywhere instead of this.recordId
    this.loadPolicy(this.computedRecordId);
  }

  loadPolicy(pid) {
    if (!pid) {
        console.error('No Policy Id to load!');
        return;
    }
    getPolicyData({ policyId: pid })
      .then(data => {
        this.policy = data;

        // Log raw policy object
        
        console.log('👍 Policy data retrieved from server:', JSON.parse(JSON.stringify(data)));

        // Log each field via direct access
        console.log('First Named Insured:', data.VRNA__First_Named_Insured__c);
        console.log('DBA:', data.VRNA__Account__r?.VRNA__D_B_A__c);
        console.log('Coverage Type:', data.VRNA__Coverage_Type__c);
        console.log('Federal Tax ID:', data.VRNA__Account__r?.VRNA__Federal_TaxID__c);
        console.log('Date Business Started:', data.VRNA__Account__r?.VRNA__Date_Business_Started__c);
        console.log('NAICS Code:', data.VRNA__Account__r?.VRNA__NAICS_Code__c);
        console.log('NAICS Description:', data.VRNA__Account__r?.VRNA__NAICS_Code_Description__c);
        console.log('Industry:', data.VRNA__Account__r?.Industry);
        console.log('Number of Locations:', data.VRNA__Account__r?.VRNA__NumberofLocations__c);
        console.log('Number of Employees:', data.VRNA__Account__r?.NumberOfEmployees);
        console.log('Annual Revenue:', data.VRNA__Account__r?.AnnualRevenue);
        console.log('Estimated Payroll:', data.VRNA__Account__r?.VRNA__Estimated_Payroll__c);
        console.log('Billing Address:', this.billingAddress);
        console.log('Shipping Address:', this.shippingAddress);
        console.log('Prior Agency/Carrier:', data.VRNA__Prior_Agency_Carrier__c);
        console.log('Expiring Premium:', data.VRNA__Initial_Premium_Amount__c);

      })
      .catch(err => {
        this.error = err;
        this.showToast('Error loading policy', err.body?.message ?? err.message, 'error');
      });
  }

  closeModal() {
    this.isModalOpen = false;
  }

  handleFieldChange(event) {
    const { name, value } = event.target;
    if (name === 'submissionReason') {
      this.submissionReason = value;
    } else if (name === 'coverageLimits') {
      this.coverageLimits = value;
    } else if (name === 'targetPremium') {
      this.targetPremium = value;
    }
  }

//   submitForm() {
//     saveUnderwriterInfo({
//       policyId         : this.computedRecordId,
//       submissionReason : this.submissionReason,
//       coverageLimits   : this.coverageLimits,
//       targetPremium    : parseFloat(this.targetPremium)
//     })
//       .then(() => {
//         this.showToast('Success', 'Underwriter info saved', 'success');
//         this.closeModal();
//       })
//       .catch(err => {
//         this.error = err;
//         this.showToast('Error saving', err.body?.message ?? err.message, 'error');
//       });
//   }

  showToast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
  }

  // getters for read-only values
  get firstNamedInsured() {
    return this.policy?.VRNA__First_Named_Insured__c ?? '';
  }
  get dba() {
    return this.policy?.VRNA__Account__r?.VRNA__D_B_A__c ?? '';
  }
  get coverageType() {
    return this.policy?.VRNA__Coverage_Type__c ?? '';
  }
  get federalTaxID() {
    return this.policy?.VRNA__Account__r?.VRNA__Federal_TaxID__c ?? '';
  }
  get dateBusinessStarted() {
    return this.policy?.VRNA__Account__r?.VRNA__Date_Business_Started__c ?? '';
  }
  get naicsCode() {
    return this.policy?.VRNA__Account__r?.VRNA__NAICS_Code__c ?? '';
  }
  get naicsDescription() {
    return this.policy?.VRNA__Account__r?.VRNA__NAICS_Code_Description__c ?? '';
  }
  get industry() {
    return this.policy?.VRNA__Account__r?.Industry ?? '';
  }
  get numberOfLocations() {
    return this.policy?.VRNA__Account__r?.VRNA__NumberofLocations__c ?? '';
  }
  get numberOfEmployees() {
    return this.policy?.VRNA__Account__r?.NumberOfEmployees ?? '';
  }
  get annualRevenue() {
    return this.policy?.VRNA__Account__r?.AnnualRevenue ?? '';
  }
  get estimatedPayroll() {
    return this.policy?.VRNA__Account__r?.VRNA__Estimated_Payroll__c ?? '';
  }
  get billingAddress() {
    const addr = this.policy?.VRNA__Account__r?.BillingAddress;
    return addr
      ? `${addr.street}, ${addr.city}, ${addr.state}, ${addr.postalCode}`
      : '';
  }
  get shippingAddress() {
    const addr = this.policy?.VRNA__Account__r?.ShippingAddress;
    return addr
      ? `${addr.street}, ${addr.city}, ${addr.state}, ${addr.postalCode}`
      : '';
  }
  get priorAgencyCarrier() {
    return this.policy?.VRNA__Prior_Agency_Carrier__c ?? '';
  }
  get expiringPremium() {
    return this.policy?.VRNA__Initial_Premium_Amount__c ?? '';
  }
}
