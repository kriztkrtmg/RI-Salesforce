import { LightningElement, api, track, wire } from 'lwc';
import getPolicyData       from '@salesforce/apex/RI_SubmitToUnderwriterController.getPolicyData';
import saveUnderwriterInfo from '@salesforce/apex/RI_SubmitToUnderwriterController.saveUnderwriterInfo';
import { ShowToastEvent }  from 'lightning/platformShowToastEvent';
import { CurrentPageReference }      from 'lightning/navigation';

export default class RI_SubmitToUnderwritersModal extends LightningElement {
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
   this.loadPolicy(this.computedRecordId);
  }

  loadPolicy(pid) {
    if (!pid) {
        return;
    }
    getPolicyData({ policyId: pid })
      .then(data => {
        this.policy = data;
        this.targetPremium = data.VRNA__Target_Premium__c;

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

  submitForm() {
    saveUnderwriterInfo({
      policyId         : this.computedRecordId,
      submissionReason : this.submissionReason,
      coverageLimits   : this.coverageLimits,
      targetPremium    : parseFloat(this.targetPremium)
    })
      .then(() => {
        this.showToast('Success', 'Underwriting info saved', 'success');
        this.closeModal();
      })
      .catch(err => {
        this.error = err;
        this.showToast('Error saving', err.body?.message ?? err.message, 'error');
      });
  }

  showToast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
  }

  get firstNamedInsured() {
    return this.policy?.VRNA__First_Named_Insured__c ?? '';
  }
  get dba() {
    return this.policy?.VRNA__Account__r?.VRNA__D_B_A__c ?? '';
  }
  get coverageType() {
    return this.policy?.VRNA__Policy_Type__c ?? '';
  }
  get federalTaxID() {
    return this.policy?.VRNA__Account__r?.VRNA__Federal_TaxID__c ?? '';
  }
  get dateBusinessStarted() {
    return this.policy?.VRNA__Account__r?.VRNA__Date_Business_Started__c ?? '';
  }
  get naicsCode() {
    return this.policy?.VRNA__Account__r?.Business_NAICS_Code__r?.NAICS_Code__c ?? '';
  }
  get naicsDescription() {
    return this.policy?.VRNA__Account__r?.Business_NAICS_Code__r?.NAICS_Description__c ?? '';
  }
  get industry() {
    return this.policy?.VRNA__Account__r?.Business_NAICS_Code__r?.Industry_Title__c ?? '';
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
    return this.policy?.VRNA__Issuing_Carrier__r?.Name ?? '';
  }
  get expiringPremium() {
    return this.policy?.VRNA__Initial_Premium_Amount__c ?? '';
  }
}
