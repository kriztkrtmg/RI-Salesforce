import { LightningElement, api, track, wire } from 'lwc';
import getPolicyData       from '@salesforce/apex/RI_SubmitToUnderwriterController.getPolicyData';
import saveUnderwriterInfo from '@salesforce/apex/RI_SubmitToUnderwriterController.saveUnderwriterInfo';
import { ShowToastEvent }  from 'lightning/platformShowToastEvent';
import { CurrentPageReference }      from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class RI_SubmitToUnderwritersModal extends LightningElement {
  @api recordId;
  @track policy;
  @track error;
  @track errors = [];
  @track fieldErrors = {
    submissionReason: '',
    coverageLimits: '',
    targetPremium: ''
  };
  isLoading = false;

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
    this.isLoading = true;
    getPolicyData({ policyId: pid })
      .then(data => {
        this.policy = data;
        this.targetPremium = data.VRNA__Target_Premium__c;
      })
      .catch(err => {
        this.error = err;
        this.showToast('Error loading policy', err.body?.message ?? err.message, 'error');
      }).finally(() => {
        this.isLoading = false;
      });
  }

  closeModal() {
    this.dispatchEvent(new CloseActionScreenEvent());
  }

  handleFieldChange(event) {
    const { name, value } = event.target;
    if (name === 'submissionReason') {
      this.submissionReason = value;
      this.fieldErrors.submissionReason = '';
    } else if (name === 'coverageLimits') {
      this.coverageLimits = value;
      this.fieldErrors.coverageLimits = '';
    } else if (name === 'targetPremium') {
      this.targetPremium = value;
      this.fieldErrors.targetPremium = '';
    }
  }

  submitForm() {
    if (!this.validateForm()) {
      return;
    }
    this.isLoading = true;
    saveUnderwriterInfo({
      policyId         : this.computedRecordId,
      submissionReason : this.submissionReason,
      coverageLimits   : this.coverageLimits,
      targetPremium    : parseFloat(this.targetPremium)
    })
      .then(() => {
        this.showToast('Success', 'Underwriting info submitted', 'success');
        this.closeModal();
        this.refreshPolicyDetail();
      })
      .catch(err => {
        this.error = err;
        console.error('Save error:', err);
        const errorMessage = err.body?.message || err.message || err.body?.detail || 'Unknown error occurred';
        this.showToast('Error saving', errorMessage, 'error');
      }).finally(() => {
        this.isLoading = false;
      });
  }

  validateForm() {
    this.errors = [];
    this.fieldErrors = {
      submissionReason: '',
      coverageLimits: '',
      targetPremium: ''
    };
    
    let hasErrors = false;
    
    if (!this.submissionReason) {
      this.fieldErrors.submissionReason = 'Submission Reason is required';
      this.errors.push('Submission Reason is required');
      hasErrors = true;
    }
    if (!this.coverageLimits) {
      this.fieldErrors.coverageLimits = 'Coverage Limits is required';
      this.errors.push('Coverage Limits is required');
      hasErrors = true;
    }
    if (!this.targetPremium) {
      this.fieldErrors.targetPremium = 'Target Premium is required';
      this.errors.push('Target Premium is required');
      hasErrors = true;
    }
    
    if (hasErrors) {
      return false;
    }
    return true;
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
  
  // Field error getters
  get submissionReasonError() {
    return this.fieldErrors.submissionReason;
  }
  get coverageLimitsError() {
    return this.fieldErrors.coverageLimits;
  }
  get targetPremiumError() {
    return this.fieldErrors.targetPremium;
  }
  
  // Field error state getters
  get submissionReasonHasError() {
    return !!this.fieldErrors.submissionReason;
  }
  get coverageLimitsHasError() {
    return !!this.fieldErrors.coverageLimits;
  }
  get targetPremiumHasError() {
    return !!this.fieldErrors.targetPremium;
  }
  get yearsOfExperience() {
    const businessStartedDate = this.policy?.VRNA__Account__r?.VRNA__Date_Business_Started__c;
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

  refreshPolicyDetail() {
    window.location.reload();
  }

}
