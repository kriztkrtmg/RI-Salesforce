/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 10-16-2025
 * @last modified by  : Sankalpa KC
**/
import { LightningElement, api, track, wire } from 'lwc';
import getPolicyData       from '@salesforce/apex/RI_SubmitToUnderwriterController.getPolicyData';
import saveUnderwriterInfo from '@salesforce/apex/RI_SubmitToUnderwriterController.saveUnderwriterInfo';
import getRiskLocationsByPolicy from '@salesforce/apex/RI_SubmitToUnderwriterController.getRiskLocationsByPolicy';
import checkSubmissionStatus from '@salesforce/apex/RI_SubmitToUnderwriterController.checkSubmissionStatus';
import getRequiredInformation from '@salesforce/apex/RI_SubmitToUnderwriterController.getRequiredInformation';
import updateRequiredInformationResponse from '@salesforce/apex/RI_SubmitToUnderwriterController.updateRequiredInformationResponse';
import { ShowToastEvent }  from 'lightning/platformShowToastEvent';
import { CurrentPageReference }      from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import { getPicklistValues, getObjectInfo } from 'lightning/uiObjectInfoApi';
import UNDERWRITING_SUBMISSION_OBJECT from '@salesforce/schema/Underwriting_Submission__c';
import SUBMISSION_REASON_FIELD from '@salesforce/schema/Underwriting_Submission__c.Submission_Reason__c';
import ACCOUNT_OBJECT from '@salesforce/schema/Account';
import EXPERIENCE_FIELD from '@salesforce/schema/Account.Experience__c';

export default class RI_SubmitToUnderwritersModal extends LightningElement {
  @api recordId;
  @track policy;
  @track error;
  @track errors = [];
  @track fieldErrors = {
    submissionReason: '',
    coverageLimits: '',
    targetPremium: '',
    numberOfEmployees: '',
    annualRevenue: '',
    estimatedPayroll: '',
    yearsOfExperience: '',
    numberOfLocations: '',
    dba: '',
    federalTaxID: '',
    dateBusinessStarted: '',
    naicsCode: '',
    naicsDescription: '',
    industry: ''
  };
  isLoading = false;

  @track isModalOpen = true;
  @track currentStep = 'basic'; // 'basic' or 'schedules'
  activeSections = ['business','naics','address','priorCarrier','additional','documents'];
  
  // NAICS LWC properties
  @track selectedNaicsCode = '';
  @track selectedNaicsDescription = '';
  @track selectedNaicsIndustry = '';
  @track isNaicsValid = false;

  submissionReason = '';
  coverageLimits   = '';
  targetPremium    = '';
  numberOfEmployees = '';
  annualRevenue = '';
  estimatedPayroll = '';
  yearsOfExperience = '';
  numberOfLocations = '';
  dba = '';
  federalTaxID = '';
  dateBusinessStarted = '';
  submissionId = null;
  @wire(CurrentPageReference) pageRef; // what's in the URL/state


  // Risk locations management
  @track riskLocations = [];
  @track existingRiskLocations = [];
  riskLocationCounter = 0;

  // Dynamic picklist options for submission reason
  @track submissionReasonOptions = [];
  defaultRecordTypeId;
  
  // Dynamic picklist options for years of experience
  @track yearsOfExperienceOptions = [];
  accountDefaultRecordTypeId;
  
  // Properties for dynamic modal behavior
  @track isResubmitMode = false;
  @track hasExistingSubmission = false;
  @track submissionStatus = '';
  @track existingSubmissionId = '';
  @track requiredInformation = '';
  @track agentResponse = '';
  @track isStatusChecked = false; // Flag to prevent modal rendering until status is checked
  @track shouldShowModal = false; // Start as false - only set to true after status check confirms it should show
  @track showWarningMessage = false; // Flag to show warning message in modal instead of closing immediately
  @track priorAgencyCarrierId = null;
  @track expiringPremium = '';
  @track hasPriorExpiredPolicy = false;

  carrierFilter = {
    criteria: [
      {
        fieldPath: 'RecordType.DeveloperName',
        operator: 'eq',
        value: 'Carrier_Broker_Billing_Company'
      },
      {
        fieldPath: 'VRNA__Issuing_Carrier__c',
        operator: 'eq',
        value: true
      },
      {
        fieldPath: 'Is_test_Carrier__c',
        operator: 'eq',
        value: false
      }
    ],
    filterLogic: '1 AND 2 AND 3'
  };

  get computedRecordId() {
    // The Quick Action injection, or fallback to URL param
    const recordId = (
      this.recordId ||
      this.pageRef?.state?.recordId   ||
      this.pageRef?.state?.c__recordId
    );
    return recordId;
  }

  get documentUploaderRecordId() {
    // Use submission ID if available, otherwise use policy ID
    return this.submissionId || this.computedRecordId;
  }

  get hasRiskLocations() {
    return this.riskLocations && this.riskLocations.length > 0;
  }

  get hasExistingRiskLocations() {
    return this.existingRiskLocations && this.existingRiskLocations.length > 0;
  }

  get nextLocationNumber() {
    if (!this.existingRiskLocations || this.existingRiskLocations.length === 0) {
      return 1;
    }
    
    // Find the highest location number from existing locations
    let maxNumber = 0;
    this.existingRiskLocations.forEach(location => {
      const locationNum = parseInt(location.locationNumber) || 0;
      if (locationNum > maxNumber) {
        maxNumber = locationNum;
      }
    });
    
    return maxNumber + 1;
  }


  // Document uploader configuration
  showUploadButton = false;
  showDocumentType = true;
  isMultiple = true;
  isUploadRequired = false;
  showErrorAndOmissionToggle = false;


  connectedCallback() {
    // Check status immediately - don't await, process synchronously
    // Close modal immediately if status is wrong to prevent flickering
    this.checkSubmissionStatusImmediate();
  }

  async checkSubmissionStatusImmediate() {
    const recordId = this.computedRecordId;
    
    if (!recordId) {
      this.isStatusChecked = true;
      this.shouldShowModal = true;
      this.loadPolicy(this.computedRecordId);
      this.loadExistingRiskLocations();
      return;
    }

    try {
      // Check status immediately
      const result = await checkSubmissionStatus({ policyId: recordId });
      
      this.hasExistingSubmission = result.hasSubmission;
      this.submissionStatus = result.submissionStatus;
      this.existingSubmissionId = result.submissionId;
      
      if (this.hasExistingSubmission && this.submissionStatus === 'Needs Info') {
        // Status is "Needs Info" - show resubmit modal
        this.isResubmitMode = true;
        this.shouldShowModal = true;
        this.isStatusChecked = true;
        await this.loadRequiredInformation();
        this.loadPolicy(this.computedRecordId);
        this.loadExistingRiskLocations();
      } else if (this.hasExistingSubmission) {
        // Submission exists but status is NOT "Needs Info" - show warning message, then close
        this.shouldShowModal = false;
        this.showWarningMessage = true;
        this.isStatusChecked = true;
        // Show warning toast as well
        this.showToast('Warning', 'This policy is already submitted to underwriters. You can only resubmit when the underwriter requests additional information.', 'warning');
        // Close modal after 5 seconds to give user time to read the message
        setTimeout(() => {
          this.closeModal();
        }, 5000);
        return;
      } else {
        // No submission exists - show initial submission modal
        this.isResubmitMode = false;
        this.shouldShowModal = true;
        this.isStatusChecked = true;
        this.loadPolicy(this.computedRecordId);
        this.loadExistingRiskLocations();
      }
    } catch (error) {
      console.error('Error checking submission status:', error);
      this.isResubmitMode = false;
      this.shouldShowModal = true;
      this.isStatusChecked = true;
      this.loadPolicy(this.computedRecordId);
      this.loadExistingRiskLocations();
    }
  }

  async loadRequiredInformation() {
    if (!this.existingSubmissionId) {
      return;
    }
    
    try {
      this.requiredInformation = await getRequiredInformation({ recordId: this.existingSubmissionId });
    } catch (error) {
      console.error('Error loading required information:', error);
      this.requiredInformation = '';
    }
  }

  // Wire service to get object info for default record type
  @wire(getObjectInfo, { objectApiName: UNDERWRITING_SUBMISSION_OBJECT })
  objectInfo({ data, error }) {
    if (data) {
      this.defaultRecordTypeId = data.defaultRecordTypeId;
    } else if (error) {
      console.error('Error fetching object info:', error);
    }
  }

  // Wire service to get picklist values for submission reason
  @wire(getPicklistValues, { 
    recordTypeId: '$defaultRecordTypeId', 
    fieldApiName: SUBMISSION_REASON_FIELD 
  })
  picklistValues({ data, error }) {
    if (data) {
      this.submissionReasonOptions = data.values.map(item => ({
        label: item.label,
        value: item.value
      }));
    } else if (error) {
      console.error('Error fetching picklist values:', error);
    }
  }

  // Wire service to get Account object info for default record type
  @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
  accountObjectInfo({ data, error }) {
    if (data) {
      this.accountDefaultRecordTypeId = data.defaultRecordTypeId;
    } else if (error) {
      console.error('Error fetching Account object info:', error);
    }
  }

  // Wire service to get picklist values for years of experience
  @wire(getPicklistValues, { 
    recordTypeId: '$accountDefaultRecordTypeId', 
    fieldApiName: EXPERIENCE_FIELD 
  })
  experiencePicklistValues({ data, error }) {
    if (data) {
      this.yearsOfExperienceOptions = data.values.map(item => ({
        label: item.label,
        value: item.value
      }));
    } else if (error) {
      console.error('Error fetching experience picklist values:', error);
    }
  }

  // Helper method to format date for HTML date input
  formatDateForInput(dateValue) {
    if (!dateValue) return '';
    const date = new Date(dateValue);
    return date.toISOString().split('T')[0];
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
        this.numberOfEmployees = data.VRNA__Account__r?.VRNA__Number_of_Employees__c;
        this.annualRevenue = data.VRNA__Account__r?.AnnualRevenue;
        this.estimatedPayroll = data.VRNA__Account__r?.VRNA__Estimated_Payroll__c;
        this.yearsOfExperience = data.VRNA__Account__r?.Experience__c;
        this.numberOfLocations = data.VRNA__Account__r?.VRNA__NumberofLocations__c;
        this.dba = data.VRNA__Account__r?.VRNA__D_B_A__c;
        this.federalTaxID = data.VRNA__Account__r?.VRNA__Federal_TaxID__c;
        this.dateBusinessStarted = this.formatDateForInput(data.VRNA__Account__r?.VRNA__Date_Business_Started__c);
        
        // Initialize NAICS data from policy
        this.selectedNaicsCode = data.VRNA__Account__r?.Business_NAICS_Code__r?.NAICS_Code__c ?? '';
        this.selectedNaicsDescription = data.VRNA__Account__r?.Business_NAICS_Code__r?.NAICS_Description__c ?? '';
        this.isNaicsValid = !!this.selectedNaicsCode;
        this.selectedNaicsIndustry = data.VRNA__Account__r?.Business_NAICS_Code__r?.Industry_Title__c ?? '';
        this.hasPriorExpiredPolicy = !!data.VRNA__Prior_Expired_Policy__c;

        if (this.hasPriorExpiredPolicy) {
          // Prefer values from prior expired policy when it exists
          this.priorAgencyCarrierId =
            data.VRNA__Prior_Expired_Policy__r?.VRNA__Issuing_Carrier__c || null;
          this.expiringPremium =
            data.VRNA__Prior_Expired_Policy__r?.VRNA__Initial_Premium_Amount__c ?? '';
        } else {
          // Fall back to fields on the current policy when no prior policy exists
          this.priorAgencyCarrierId =
            data.Prior_Issuing_Carrier__c || null;
          this.expiringPremium =
            data.Prior_Policy_Initial_Premium_Amount__c ?? '';
        }
      })
      .catch(err => {
        this.error = err;
        this.showToast('Error loading policy', err.body?.message ?? err.message, 'error');
      }).finally(() => {
        this.isLoading = false;
      });
  }

  async loadExistingRiskLocations() {
    if (!this.computedRecordId) {
      return;
    }
    
    try {
      // Load risk locations directly from the policy
      const riskLocations = await getRiskLocationsByPolicy({ policyId: this.computedRecordId });
      this.existingRiskLocations = riskLocations || [];
    } catch (error) {
      this.existingRiskLocations = [];
    }
  }

  closeModal() {
    this.dispatchEvent(new CustomEvent('closemodal', {bubbles: true}));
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
    } else if (name === 'numberOfEmployees') {
      this.numberOfEmployees = value;
      this.fieldErrors.numberOfEmployees = '';
    } else if (name === 'annualRevenue') {
      this.annualRevenue = value;
      this.fieldErrors.annualRevenue = '';
    } else if (name === 'estimatedPayroll') {
      this.estimatedPayroll = value;
      this.fieldErrors.estimatedPayroll = '';
    } else if (name === 'yearsOfExperience') {
      this.yearsOfExperience = value;
      this.fieldErrors.yearsOfExperience = '';
    } else if (name === 'numberOfLocations') {
      this.numberOfLocations = value;
      this.fieldErrors.numberOfLocations = '';
    } else if (name === 'dba') {
      this.dba = value;
      this.fieldErrors.dba = '';
    } else if (name === 'federalTaxID') {
      this.federalTaxID = value;
      this.fieldErrors.federalTaxID = '';
    } else if (name === 'dateBusinessStarted') {
      this.dateBusinessStarted = value;
      this.fieldErrors.dateBusinessStarted = '';
    } else if (name === 'expiringPremium') {
      this.expiringPremium = value;
    }
  }

  handlePriorAgencyCarrierChange(event) {
    // lightning-record-picker returns recordId in event.detail.recordId
    this.priorAgencyCarrierId = event.detail.recordId || null;
  }

  // Risk Location Management Methods
  addRiskLocation() {
    this.riskLocationCounter++;
    const newLocation = {
      id: `risk-location-${this.riskLocationCounter}`,
      locationNumber: this.nextLocationNumber + this.riskLocations.length,
      street: '',
      city: '',
      state: '',
      country: 'United States',
      postalCode: ''
    };
    this.riskLocations = [...this.riskLocations, newLocation];
  }

  removeRiskLocation(event) {
    const index = parseInt(event.target.dataset.index);
    this.riskLocations = this.riskLocations.filter((_, i) => i !== index);
    // Update location numbers with smart numbering
    this.riskLocations = this.riskLocations.map((location, i) => ({
      ...location,
      locationNumber: this.nextLocationNumber + i
    }));
  }

  handleRiskLocationChange(event) {
    const index = parseInt(event.target.dataset.index);
    
    // For lightning-input-address, we need to get all the address fields
    const addressData = event.detail;
    
    this.riskLocations = this.riskLocations.map((location, i) => {
      if (i === index) {
        const updatedLocation = {
          ...location,
          street: addressData.street || '',
          city: addressData.city || '',
          state: addressData.province || addressData.state || '',
          country: addressData.country === 'US' ? 'United States' : (addressData.country || 'United States'),
          postalCode: addressData.postalCode || ''
        };
        return updatedLocation;
      }
      return location;
    });
  }

  async submitForm() {
    // Handle resubmit mode first
    if (this.isResubmitMode) {
      await this.submitResubmitForm();
      return;
    }
    
    // Handle initial submission mode
    if (this.currentStep === 'basic') {
      if (!this.validateForm()) {
        return;
      }
      // Move to schedules step
      this.currentStep = 'schedules';
    } else {
      // Final submission
      if (!this.validateSchedulesForm()) {
        return;
      }
      await this.performFinalSubmission();
    }
  }

  async submitResubmitForm() {
    if (!this.agentResponse || this.agentResponse.trim() === '') {
      this.showToast('Validation Error', 'Please provide a response before submitting.', 'warning');
      return;
    }

    this.isLoading = true;

    try {
      await updateRequiredInformationResponse({
        submissionId: this.existingSubmissionId,
        response: this.agentResponse.trim()
      });
      
      this.showToast('Success', 'Response submitted successfully. Submission status updated to "Reviewing".', 'success');
      
      this.dispatchEvent(new CustomEvent('underwritersubmissionsuccess'));
      this.closeModal();
      this.refreshPolicyDetail();
    } catch (error) {
      console.error('Error submitting response:', error);
      this.showToast('Error', 'Failed to submit response: ' + (error.body?.message || error.message), 'error');
    } finally {
      this.isLoading = false;
    }
  }

  handleAgentResponseChange(event) {
    this.agentResponse = event.detail.value;
  }

  validateSchedulesForm() {
    const schedulesComponent = this.template.querySelector('c-ri_-schedules-accordion');
    if (schedulesComponent) {
      return schedulesComponent.validateAllData();
    }
    return true;
  }

  goBack() {
    this.currentStep = 'basic';
  }

  async performFinalSubmission() {
    this.isLoading = true;
    
    // Get schedules data
    const schedulesComponent = this.template.querySelector('c-ri_-schedules-accordion');
    const schedulesData = schedulesComponent ? schedulesComponent.getAllSchedulesData() : null;
    
    const data = {
      policyId         : this.computedRecordId,
      submissionReason : this.submissionReason,
      coverageLimits   : this.coverageLimits,
      targetPremium    : this.targetPremium ? parseFloat(this.targetPremium) : null,
      numberOfEmployees: this.numberOfEmployees ? parseInt(this.numberOfEmployees) : null,
      annualRevenue    : this.annualRevenue ? parseFloat(this.annualRevenue) : null,
      estimatedPayroll : this.estimatedPayroll ? parseFloat(this.estimatedPayroll) : null,
      yearsOfExperience: this.yearsOfExperience,
      numberOfLocations: this.numberOfLocations ? parseInt(this.numberOfLocations) : null,
      dba              : this.dba,
      federalTaxID     : this.federalTaxID,
      dateBusinessStarted: this.dateBusinessStarted || null,
      priorAgencyCarrierId : this.priorAgencyCarrierId,
      expiringPremium    : this.expiringPremium ? parseFloat(this.expiringPremium) : null,
      riskLocations    : schedulesData?.premises || this.riskLocations,
      vehicles         : schedulesData?.vehicles || [],
      drivers          : schedulesData?.drivers || []
    };

    try {
      // Save the submission and get the submission ID
      const submissionId = await saveUnderwriterInfo({ data: data });
      
      // Store the submission ID for the document uploader
      this.submissionId = submissionId;
      
      // Upload documents if any are selected
      const documentUploader = this.template.querySelector('c-ri_document-uploader');
      
      // Update the document uploader's recordId to use the submission ID
      if (documentUploader) {
        documentUploader.recordId = this.submissionId;
      }
      
      if (documentUploader) {
        try {
          // Upload the documents (recordId will be automatically updated via the getter)
          await documentUploader.uploadAllFiles();
           // Success message for submission with documents uploaded successfully
        this.showToast('Success', 'Underwriting submission created successfully', 'success');
         
        } catch (uploadError) {
          console.error('Document upload error:', uploadError);
          // Success message for submission but document upload failed
          this.showToast('Success', 'Underwriting submission created successfully', 'success');
        }
      } else {
         // Success message for submission with no documents to upload
         this.showToast('Success', 'Underwriting submission created successfully', 'success');
      }
      
      this.dispatchEvent(new CustomEvent('underwritersubmissionsuccess'));
      this.closeModal();
      this.refreshPolicyDetail();
    } catch (err) {
      this.error = err;
      this.showToast('Error saving', err.body?.message ?? err.message, 'error');
    } finally {
      this.isLoading = false;
    }
  }

  scrollToField(fieldName) {
    if (!fieldName) {
      return;
    }
    const el = this.template.querySelector(`[data-id="${fieldName}"]`);
    if (el && el.scrollIntoView) {
      el.scrollIntoView({ behavior: 'smooth', block: 'center' });
      if (typeof el.focus === 'function') {
        el.focus();
      }
    }
  }

  validateForm() {
    this.errors = [];
    this.resetFieldErrors();
    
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
    if (!this.numberOfEmployees) {
      this.fieldErrors.numberOfEmployees = 'Number of Employees is required';
      this.errors.push('Number of Employees is required');
      hasErrors = true;
    }
    if (!this.annualRevenue) {
      this.fieldErrors.annualRevenue = 'Annual Revenue is required';
      this.errors.push('Annual Revenue is required');
      hasErrors = true;
    }
    if (!this.estimatedPayroll) {
      this.fieldErrors.estimatedPayroll = 'Estimated Payroll is required';
      this.errors.push('Estimated Payroll is required');
      hasErrors = true;
    }
    if (!this.yearsOfExperience) {
      this.fieldErrors.yearsOfExperience = 'Years of Experience is required';
      this.errors.push('Years of Experience is required');
      hasErrors = true;
    }
    if (!this.numberOfLocations) {
      this.fieldErrors.numberOfLocations = 'Number of Locations is required';
      this.errors.push('Number of Locations is required');
      hasErrors = true;
    }
    if (!this.dba) {
      this.fieldErrors.dba = 'DBA is required';
      this.errors.push('DBA is required');
      hasErrors = true;
    }
    if (!this.federalTaxID) {
      this.fieldErrors.federalTaxID = 'Federal Tax ID is required';
      this.errors.push('Federal Tax ID is required');
      hasErrors = true;
    }
    if (!this.dateBusinessStarted) {
      this.fieldErrors.dateBusinessStarted = 'Date Business Started is required';
      this.errors.push('Date Business Started is required');
      hasErrors = true;
    }
    if (!this.selectedNaicsCode) {
      this.fieldErrors.naicsCode = 'NAICS Code is required';
      this.errors.push('NAICS Code is required');
      hasErrors = true;
    }
    if (!this.selectedNaicsDescription) { 
      this.fieldErrors.naicsDescription = 'NAICS Description is required';
      this.errors.push('NAICS Description is required');
      hasErrors = true;
    }
    if (!this.selectedNaicsIndustry) {
      this.fieldErrors.industry = 'Industry is required';
      this.errors.push('Industry is required');
      hasErrors = true;
    }
    if (hasErrors) {
      const errorOrder = [
        'submissionReason',
        'coverageLimits',
        'targetPremium',
        'numberOfEmployees',
        'annualRevenue',
        'estimatedPayroll',
        'yearsOfExperience',
        'numberOfLocations',
        'dba',
        'federalTaxID',
        'dateBusinessStarted',
        'naicsCode',
        'naicsDescription',
        'industry'
      ];
      const firstErrorField = errorOrder.find((field) => this.fieldErrors[field]);
      this.scrollToField(firstErrorField);
      return false;
    }
    return true;
  }

  showToast(label, message, variant) {
    const toastEvent = new ShowToastEvent({
        title: label,
        message,
        variant
    });
    toastEvent.stopPropagation();
    this.dispatchEvent(toastEvent);
  }

  resetFieldErrors() {
    this.fieldErrors = {
      submissionReason: '',
      coverageLimits: '',
      targetPremium: '',
      numberOfEmployees: '',
      annualRevenue: '',
      estimatedPayroll: '',
      yearsOfExperience: '',
      numberOfLocations: '',
      dba: '',
      federalTaxID: '',
      dateBusinessStarted: '',
      naicsCode: '',
      naicsDescription: '',
      industry: ''
    };
  }

  /**
   * Handles successful NAICS code selection
   * @param {Event} event - The event containing NAICS code data
   */
  handleNaicsSuccess(event) {
    this.selectedNaicsCode = event.detail.code;
    this.selectedNaicsDescription = event.detail.description;
    this.selectedNaicsIndustry = event.detail.industry;
    this.isNaicsValid = true;
    this.validateForm();
  }

  /**
   * Handles NAICS code selection error
   * @param {Event} event - The event containing error information
   */
  handleNaicsError(event) {
    this.isNaicsValid = false;
    this.showToast('Error', 'Failed to update NAICS code: ' + (event.detail?.message || 'Unknown error'), 'error');
  }

  get firstNamedInsured() {
    return this.policy?.VRNA__First_Named_Insured__c ?? '';
  }
  get coverageType() {
    return this.policy?.VRNA__Policy_Type__c ?? '';
  }
  get dateBusinessStartedDisplay() {
    return this.dateBusinessStarted || '';
  }
  get naicsCode() {
    return this.selectedNaicsCode || (this.policy?.VRNA__Account__r?.Business_NAICS_Code__r?.NAICS_Code__c ?? '');
  }
  get naicsDescription() {
    return this.selectedNaicsDescription || (this.policy?.VRNA__Account__r?.Business_NAICS_Code__r?.NAICS_Description__c ?? '');
  }
  get industry() {
    return this.selectedNaicsIndustry || (this.policy?.VRNA__Account__r?.Business_NAICS_Code__r?.Industry_Title__c ?? '');
  }

  get isBasicStep() {
    return this.currentStep === 'basic';
  }

  get isSchedulesStep() {
    return this.currentStep === 'schedules';
  }

  // Keep both steps mounted; toggle visibility via classes to preserve child state
  get basicSectionClasses() {
    return this.currentStep === 'basic' ? '' : 'slds-hide';
  }

  get schedulesSectionClasses() {
    return this.currentStep === 'schedules' ? '' : 'slds-hide';
  }

  get submitButtonLabel() {
    if (this.isResubmitMode) {
      return 'Submit Response';
    }
    return this.currentStep === 'basic' ? 'Next' : 'Save';
  }

  get modalTitle() {
    if (this.isResubmitMode) {
      return 'Resubmit to Underwriters';
    }
    return this.currentStep === 'basic' ? 'Please provide additional information' : 'Schedule Information';
  }

  get showBackButton() {
    return this.currentStep === 'schedules' && !this.isResubmitMode;
  }

  get showInitialForm() {
    return !this.isResubmitMode;
  }

  get showResubmitForm() {
    return this.isResubmitMode;
  }

  get billingAddress() {
    const addr = this.policy?.VRNA__Account__r?.BillingAddress;
    return addr
      ? `${addr.street}, ${addr.city}, ${addr.state}, ${addr.postalCode}`
      : '';
  }
  get riskAddress() {
    return this.policy?.Risk_Address__Street__s
      ? `${this.policy?.Risk_Address__Street__s}, ${this.policy?.Risk_Address__City__s}, ${this.policy?.Risk_Address__StateCode__s}, ${this.policy?.Risk_Address__PostalCode__s}`
      : '';
  }
  get expiringPremiumDisplay() {
    return this.expiringPremium ?? '';
  }

  get accountId() {
    return this.policy?.VRNA__Account__c ?? '';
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
  get numberOfEmployeesError() {
    return this.fieldErrors.numberOfEmployees;
  }
  get annualRevenueError() {
    return this.fieldErrors.annualRevenue;
  }
  get estimatedPayrollError() {
    return this.fieldErrors.estimatedPayroll;
  }
  get dbaError() {
    return this.fieldErrors.dba;
  }
  get federalTaxIDError() {
    return this.fieldErrors.federalTaxID;
  }
  get dateBusinessStartedError() {
    return this.fieldErrors.dateBusinessStarted;
  }
  get yearsOfExperienceError() {
    return this.fieldErrors.yearsOfExperience;
  }
  get numberOfLocationsError() {
    return this.fieldErrors.numberOfLocations;
  }
  get naicsCodeError() {
    return this.fieldErrors.naicsCode;
  }
  get naicsDescriptionError() {
    return this.fieldErrors.naicsDescription;
  }
  get industryError() {
    return this.fieldErrors.industry;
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
  get numberOfEmployeesHasError() {
    return !!this.fieldErrors.numberOfEmployees;
  }
  get annualRevenueHasError() {
    return !!this.fieldErrors.annualRevenue;
  }
  get estimatedPayrollHasError() {
    return !!this.fieldErrors.estimatedPayroll;
  }
  get yearsOfExperienceHasError() {
    return !!this.fieldErrors.yearsOfExperience;
  }
  get numberOfLocationsHasError() {
    return !!this.fieldErrors.numberOfLocations;
  }
  get dbaHasError() {
    return !!this.fieldErrors.dba;
  }
  get federalTaxIDHasError() {
    return !!this.fieldErrors.federalTaxID;
  }
  get dateBusinessStartedHasError() {
    return !!this.fieldErrors.dateBusinessStarted;
  }
  get naicsCodeHasError() {
    return !!this.fieldErrors.naicsCode;
  }
  get naicsDescriptionHasError() {
    return !!this.fieldErrors.naicsDescription;
  }
  get industryHasError() {
    return !!this.fieldErrors.industry;
  }

  refreshPolicyDetail() {
    getRecordNotifyChange([{ recordId: this.computedRecordId }]);
  }

}