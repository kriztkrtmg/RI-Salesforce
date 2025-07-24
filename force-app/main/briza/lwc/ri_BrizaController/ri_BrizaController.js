import { LightningElement, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getApplication from "@salesforce/apex/RI_BrizaController.getApplication";
import getBusinessClasses from "@salesforce/apex/RI_BrizaController.getBusinessClasses";
import createProposedCarriers from "@salesforce/apex/RI_BrizaController.createProposedCarriers";
import patchPreApplication from "@salesforce/apex/RI_BrizaController.patchPreApplication";
import patchApplication from "@salesforce/apex/RI_BrizaController.patchApplication";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

/**
 * Constants
 * BRIZA_PAGE_URL: URL of the Briza Questionnaire page
 * WORKERS_COMP_DB_NAME: Name of the IndexedDB for Workers Compensation
 * WORKERS_COMP_DB_VERSION: Version of the IndexedDB for Workers Compensation (Required for IndexedDB)
 * WORKERS_COMP_STORE_NAME: Name of the object store in the IndexedDB for Workers Compensation (Required for IndexedDB)
 * WORKERS_KEY: Key of the object store in the IndexedDB for Workers Compensation (Required for IndexedDB)
 * WORKERS_COMP_S3_URL: URL of the S3 bucket for Workers Compensation
 * BASE_URL: Base URL of the Salesforce instance (Used for navigation)
 * ERROR_TOAST_TIMEOUT: Timeout for the error toast (5 seconds, by default can be overridden) 
 */
const BRIZA_PAGE_URL = '/apex/Briza_Questionnaire';
const WORKERS_COMP_DB_NAME = 'BrizaWorkersCompDB';
const WORKERS_COMP_DB_VERSION = 1;
const WORKERS_COMP_STORE_NAME = 'workersCompensationClasses';
const WORKERS_KEY = 'stateCode';
const WORKERS_COMP_S3_URL = 'https://s3.us-east-1.amazonaws.com/ri.sage-image/briza/wcClassCodes.zip';
const BASE_URL = window.location.origin;
const ERROR_TOAST_TIMEOUT = 5000;


/**
 * ValidationError class for validation errors for client side validation
 * @param {string} message - The error message
 */
class ValidationError extends Error {
  constructor(message) {
    super(message);
    this.name = 'ValidationError';
  }
}

export default class ri_BrizaController extends NavigationMixin(LightningElement) {

  @api policyId;

  // ids for pre-application and application
  @track preApplicationId;
  @track applicationId;

  // necessary fields for iframe for pre-application and application
  @track answers;
  @track questions;
  @track layout;

  @track processType = '';
  @track businessClasses;

  // api data fetching status
  @track hasFetchedData = false;
  // iframe ready status
  @track iframeReady = false;

  // for loading (both iframe and api)
  @track showLoader = true;
  @track error = null;

  // header data for all process types, includes business name, address, and policy type
  @track headerData = {}
 
  // iframe style for loading
  get iframeClass() {
    return this.showLoader ? 'iframe-loading' : '';
  }

  // iframe url for loading
  get pageUrl() {
    return BRIZA_PAGE_URL;
  }

  // check if process type is quote
  get isProcessTypeQuote() {
    return this.processType === 'quote';
  }

  // check if policy type is workers compensation
  get isWorkersCompensation() {
    return (
        this.answers &&
        Array.isArray(this.answers.RequestedTypesOfInsurance) &&
        this.answers.RequestedTypesOfInsurance[0] === 'wc'
    );
 }

  // check if policy type is workers compensation and pre-application 
  get isWorkersCompensationPreApplication() {
    return this.processType === 'pre-application' && this.isWorkersCompensation;
  }

  get showErrorToast() {
    return !!(this.error && this.error.length > 0);
  }

  // Helper to set error and auto-clear after 3 seconds
  setErrorWithTimeout(error, timeout = ERROR_TOAST_TIMEOUT) {
    this.error = error;
    if (this._errorTimeout) {
      clearTimeout(this._errorTimeout);
    }
    this._errorTimeout = setTimeout(() => {
      this.error = null;
      this._errorTimeout = null;
    }, ERROR_TOAST_TIMEOUT);
  }

  // connected callback - initialize the questionnaire and add event listener for iframe messages
  connectedCallback() {
    this.init();
    // Event listener for iframe messages binded to iframeMessageHandler
    window.addEventListener('message', this.iframeMessageHandler.bind(this));
  }

  // disconnected callback - remove event listener for iframe messages
  disconnectedCallback() {
    window.removeEventListener('message', this.iframeMessageHandler.bind(this));
  }

  // initialize the questionnaire and business classes if needed
  async init() {
    try {
          await this.getQuestionnaire();
          if(this.processType === 'pre-application') {
            await Promise.all([
              this.getBusinessClasses(),
            ]);
          }

    this.hasFetchedData = true;
    } catch (error) {
      this.handleError(error);
    }
  }

  // get the questionnaire data from the server
  async getQuestionnaire() {
    try {
      const result = await getApplication({policyId: this.policyId});
      this.processType = result.processType;

      switch(this.processType) {
        case 'pre-application':
          this.handleLoadPreApplication(result);
          break;
        case 'application':
          this.handleLoadApplication(result);
          break;
        case 'quote':
          this.handleLoadQuote(result);
          break;
      }
    } catch (error) {
      throw new Error('Error fetching data: ' + error.message || error.body || error.stackTrace);
    }
  }

  // Load the pre-application data
  handleLoadPreApplication(result) {
    this.preApplicationId = result.application.id;
    this.extractQuestionnaireData(result.application);
    this.extractHeaderData(result.application.answers);
  }

  // Load the application data
  handleLoadApplication(result) {
    this.applicationId = result.application.id;
    this.extractQuestionnaireData(result.application);
    this.extractHeaderData(result.application.answers);
  }

  // Load the quote data
  handleLoadQuote(result) {
    this.headerData = result.policyHeader;
    this.quoteData = result.quotes.data;
    // As there is no iframe for quote, we set the loader to false
    this.showLoader = false;
  }

  //  Helper function to extract the questionnaire data from the pre-application or application
  extractQuestionnaireData(application) {
    this.questions = application.questionnaire.questions;
    this.answers = application.answers;
    this.layout = application.questionnaire.layout;
  }

  // Helper function to extract the header data from the answers
  extractHeaderData(answers) {
    this.headerData.BusinessName = answers.BusinessName;
    this.headerData.Location1Address = answers.Location1Address;
    this.headerData.RequestedTypesOfInsurance = answers.RequestedTypesOfInsurance;
  }

  // Get the business classes from the server for pre-application 
  async getBusinessClasses() {
    try {
      const result = await getBusinessClasses({productTypeSlug: this.answers.RequestedTypesOfInsurance[0]});
      this.businessClasses = result.data;
    } catch (error) {
      throw new Error('Error fetching business classes: ' + error.message);
    }
  }
 
  // Submit the pre-application data to the server
  async submitPreApplication(answers) {
    try {
      this.showLoader = true;
      this.normalizeAllLocationAddresses(answers);
      this.validatePreApplicationFields(answers);
      await patchPreApplication({preApplicationId: this.preApplicationId, requestBody: answers, policyId: this.policyId});
      await this.init();
    } catch (error) {
      this.handlePreApplicationPatchError(error);
    } finally {
      this.showLoader = false;
    }
  }

  // Submit the application data to the server
  async submitApplication(answers) {
    try {
      this.showLoader = true;
      await patchApplication({applicationId: this.applicationId, requestBody: answers, policyId: this.policyId});
      await this.init();
    } catch (error) {
      this.handleError(error);
    } finally{
      this.showLoader = false;
    }
  }

  // Submit the quote data to the server
  async submitQuote(event) {
    try {
      this.showLoader = true;
      const payload = {
        data : [...event.detail.quotes],
        policyId : this.policyId
      }
      const response = await createProposedCarriers({quotes: payload});
      if(response){
        window.open(`${BASE_URL}/lightning/r/VRNA__Policy__c/${this.policyId}/view`, '_self');
      }
    } catch (error) {
      this.handleError(error);
    } finally{
      this.showLoader = false;
    }
  }

  // Handle the error
  handleError(error) {
    const errorMessage = this.formatErrorMessage(error);
    console.error('Error: ', errorMessage);
    this.setErrorWithTimeout(errorMessage);
    this.showToast('Error', errorMessage, 'error');
  }

/**
 * Handle the error for pre-application patch
 * If the error is a ValidationError, handle it as a normal error
 * If the error is not a ValidationError, show a toast message and refresh the application after 3 seconds to create a new Pre-Application in the background
 * @param {*} error - The error object
 */
  handlePreApplicationPatchError(error) {
    if (error instanceof ValidationError) {
      this.handleError(error);
    } else {
      let errorMessage = this.formatErrorMessage(error);
      errorMessage += '\n New form will be created in 3 seconds...';
      this.handleError(errorMessage, 3000);
      setTimeout(() => {
        this.handleRefreshApplication();
      }, 3000);
    }
  }

  formatErrorMessage(error) {
    if (!error) return '';
    // If error is a string, just return it
    if (typeof error === 'string') return error;
  
    // Prefer error.body.message, then error.message
    const rawMessage = error.body?.message || error.message;
  
    // Try to parse JSON error messages
    if (typeof rawMessage === 'string') {
      try {
        const parsed = JSON.parse(rawMessage);
        let msg = '';
        if (parsed.code) {
          msg += `[${parsed.code}] `;
        }
        if (parsed.message) {
          msg += parsed.message;
        }
        if (parsed.meta) {
          msg += '\nDetails: ';
          if (typeof parsed.meta === 'string') {
            msg += parsed.meta;
          } else if (Array.isArray(parsed.meta)) {
            msg += parsed.meta.join(', ');
          } else if (typeof parsed.meta === 'object') {
            // Flatten meta object for display
            msg += Object.entries(parsed.meta)
              .map(([k, v]) => `${k}: ${v}`)
              .join(', ');
          }
        }
        return msg.trim();
      } catch {
        // Not JSON, just return the string
        return rawMessage;
      }
    }
  
    // If error.message is an object with meta
    if (typeof rawMessage === 'object' && rawMessage !== null) {
      let msg = '';
      if (rawMessage.code) {
        msg += `[${rawMessage.code}] `;
      }
      if (rawMessage.message) {
        msg += rawMessage.message;
      }
      if (rawMessage.meta) {
        msg += '\nDetails: ';
        if (typeof rawMessage.meta === 'string') {
          msg += rawMessage.meta;
        } else if (Array.isArray(rawMessage.meta)) {
          msg += rawMessage.meta.join(', ');
        } else if (typeof rawMessage.meta === 'object') {
          msg += Object.entries(rawMessage.meta)
            .map(([k, v]) => `${k}: ${v}`)
            .join(', ');
        }
      }
      return msg.trim();
    }
  
    // Fallback: JSON stringify
    try {
      return JSON.stringify(error);
    } catch {
      return 'An error occurred';
    }
  }

  // Handle messages received from iframe
  iframeMessageHandler(event) {
    if (event.data && event.data.type) {
        switch (event.data.type) {
            case 'briza-iframe-ready':
                this.iframeReady = true;
                this.sendDataToIframe();
                if(!this.isWorkersCompensationPreApplication) {
                  this.showLoader = false;
                }
                break;
            case 'pre-application':
                this.submitPreApplication(event.data.answers);
                break;
            case 'application':
                this.submitApplication(event.data.answers);
                break;
            case 'workers-comp-ready':
                this.showLoader = false;
                break;
            default:
            break;
        }
    }
  }

  // Send message to iframe
  sendDataToIframe() {
    const iframe = this.template.querySelector('iframe');
    if (iframe && this.iframeReady) {
        const dataToSend = {
            answers: this.answers,
            questions: this.questions,
            layout: this.layout,
        };
        
        // Only add businessClasses if it exists
        if(this.processType === 'pre-application') {
          if ( this.businessClasses && this.businessClasses.length > 0) {
              dataToSend.businessClasses = this.businessClasses;
          }
          if (this.isWorkersCompensation) {
            dataToSend.workersCompConfig = {
              dbName: WORKERS_COMP_DB_NAME,
              dbStoreName: WORKERS_COMP_STORE_NAME,
              dbVersion: WORKERS_COMP_DB_VERSION,
              dbKey: WORKERS_KEY,
              s3Url: WORKERS_COMP_S3_URL
            };
          }
        }
        
        iframe.contentWindow.postMessage(
            { type: this.processType, payload: dataToSend },
            '*'
        );
    }
  }

  // Refresh the data for quote
  handleRefreshApplication() {
    this.hasFetchedData = false;
    this.showLoader = true;
    this.init();
  }

  // Helper function for pre-application: Validate required fields for answers
  validatePreApplicationFields(answers) {
    const errors = [];

    // Top-level required fields
    if (!answers.BusinessName || typeof answers.BusinessName !== 'string' || !answers.BusinessName.trim()) {
      errors.push('BusinessName is required.');
    }
    if (!Array.isArray(answers.RequestedTypesOfInsurance) || answers.RequestedTypesOfInsurance.length === 0) {
      errors.push('RequestedTypesOfInsurance is required.');
    }
    if (typeof answers.NumberOfLocations !== 'number' || answers.NumberOfLocations < 1) {
      errors.push('NumberOfLocations is required and must be at least 1.');
    }

    // Validate each location
    for (let i = 1; i <= (answers.NumberOfLocations || 0); i++) {
      const addrKey = `Location${i}Address`;
      const classKey = `Location${i}ClassOfBusiness`;
      const address = answers[addrKey];
      if (!address || typeof address !== 'object') {
        errors.push(`Location ${i}: Address information is required and must be valid.`);
        continue;
      }
      // Use helper for address validation
      errors.push(...this.validateLocationAddress(address, i));
      // class of business required
      if (!answers[classKey] || typeof answers[classKey] !== 'string' || !answers[classKey].trim()) {
        errors.push(`Location ${i}: NAICS Code (Class of Business) is required.`);
      }

      // Workers Comp codes validation
      if (this.isWorkersCompensationPreApplication) {
        errors.push(...this.validateWorkersCompensationCodesForLocation(answers, i));
      }
    }

    if (errors.length > 0) {
      throw new ValidationError('Please correct the following errors before submitting: \n' + errors.join('\n'));
    }
  }

  // Helper: Validate all WC codes for a given location index
  validateWorkersCompensationCodesForLocation(answers, locationIndex) {
    const errors = [];
    // Find all WC code keys for this location
    const wcCodeKeys = Object.keys(answers).filter(
      key => key.startsWith(`Location${locationIndex}Wc`) && key.endsWith('Code')
    );
    if (wcCodeKeys.length === 0) {
      errors.push(`Location ${locationIndex}: At least one Workers Compensation code is required.`);
    } else {
      wcCodeKeys.forEach((wcKey, idx) => {
        const wcCode = answers[wcKey];
        if (!wcCode || typeof wcCode.code !== 'string' || !wcCode.code.trim()) {
          errors.push(`Location ${locationIndex}: Workers Comp code #${idx + 1} is missing or invalid.`);
        }
      });
    }
    return errors;
  }

  // Helper function for pre-application: Validate individual location address fields
  validateLocationAddress(address, locationIndex) {
    const errors = [];
    const prefix = `Location ${locationIndex}`;

    if (!address.street || !address.street.trim()) {
      errors.push(`${prefix}: Street address is required.`);
    }
    if (!address.city || !address.city.trim()) {
      errors.push(`${prefix}: City is required.`);
    }
    if (!address.region || !address.region.trim()) {
      errors.push(`${prefix}: State/Region is required.`);
    }
    if (!address.postalCode || !address.postalCode.trim()) {
      errors.push(`${prefix}: Postal Code is required.`);
    }
    if (!address.country || !address.country.trim()) {
      errors.push(`${prefix}: Country is required.`);
    }
    return errors;
  }
  // Helper function for pre-application: Normalize all Location{i}Address fields in answers (ensures all address fields are present, even if empty)
  normalizeAllLocationAddresses(answers) {
    for (let i = 1; i <= (answers.NumberOfLocations || 0); i++) {
      const addrKey = `Location${i}Address`;
      const address = answers[addrKey] || {};
      answers[addrKey] = {
        street: address.street || "",
        secondary: address.secondary || "",
        city: address.city || "",
        region: address.region || "",
        postalCode: address.postalCode || "",
        country: address.country || "",
        county: address.county || ""
      };
    }
  }

  showToast(label, message, variant) {
    this.dispatchEvent(
        new ShowToastEvent({
            title: label,
            message,
            variant
        })
    );
}
}
