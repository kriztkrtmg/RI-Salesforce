import { LightningElement, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getApplication from "@salesforce/apex/RI_BrizaController.getApplication";
import getBusinessClasses from "@salesforce/apex/RI_BrizaController.getBusinessClasses";
import getCoverages from "@salesforce/apex/RI_BrizaCoverageService.getCoverages";
import getAcknowledgements from "@salesforce/apex/RI_BrizaCoverageService.getAcknowledgements";
import patchPreApplication from "@salesforce/apex/RI_BrizaController.patchPreApplication";
import patchApplication from "@salesforce/apex/RI_BrizaController.patchApplication";
import createProposedCarriers from "@salesforce/apex/RI_BrizaController.createProposedCarriers";
import patchCoverages from "@salesforce/apex/RI_BrizaCoverageService.patchCoverages";
import requote from "@salesforce/apex/RI_BrizaController.requote";
import restartQuote from "@salesforce/apex/RI_BrizaController.restartQuote";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { formatErrorMessage, normalizeAllLocationAddresses, validatePreApplicationFields, ValidationError, transformCoverageAndAcknowledgementAnswers } from 'c/ri_BrizaUtils';

/**
 * Constants
 * BRIZA_PAGE_URL: URL of the Briza Questionnaire Salesforce Visualforce page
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

export default class ri_BrizaController extends NavigationMixin(LightningElement) {

  @api policyId;
  @api quoteId = null;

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

  @track acknowledgementQuestionIds = [];

  // iframe error
  @track criticalError;
  // reference to the iframe message handler
  @track _iframeMessageHandlerRef;
 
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

  get isProcessTypeNotCoverage() {
    return   this.processType !== 'coverage';
  }
  
  get shouldIframeBeInitialized() {
    if (this.processType === 'quote') {
      return false;
    }
    // For coverage, require quoteId
    if (this.processType === 'coverage') {
        return Boolean(this.quoteId);
    }
    // For application/pre-application, require policyId
    if (this.processType === 'application' || this.processType === 'pre-application') {
        return Boolean(this.policyId);
    }
    // Add other process types as needed
    return false;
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
    }, timeout);
  }

  // connected callback - initialize the questionnaire and add event listener for iframe messages
  connectedCallback() {
    this.init();
    this._iframeMessageHandlerRef = this.iframeMessageHandler.bind(this);
    window.addEventListener('message', this._iframeMessageHandlerRef);
  }
  
  disconnectedCallback() {
    window.removeEventListener('message', this._iframeMessageHandlerRef);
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
      this.handleCriticalError(error);
    }
  }
  // get the questionnaire data from the server
  async getQuestionnaire() {
    try {
      let result;
      if (this.quoteId) 
        {
        const [result1, result2] = await Promise.all([
          getCoverages({ quoteId: this.quoteId }),
          getAcknowledgements({ quoteId: this.quoteId })
        ]);
        result = {
          layout: [...(result1.layout || []), ...(result2.layout || [])],
          questions: [...(result1.questions || []), ...(result2.questions || [])]
        };

        this.processType = 'coverage';
        this.acknowledgementQuestionIds = (result2.questions || []).map(q => q.id);
      }
      else if(this.policyId) {
        result = await getApplication({policyId: this.policyId});
        this.processType = result.processType;
      }
      else {
        throw new Error('No policy or quote ID provided');
      }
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
        case 'coverage':
          if (!this.quoteId) {
            return;
        }
          this.handleLoadCoverage(result);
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

  // Load the coverage data
  handleLoadCoverage(result) {
    this.layout = result.layout;
    this.questions = result.questions;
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
      throw new Error('Error fetching business classes: ' + error.message || error.body || error.stackTrace);
    }
  }
 
  // Submit the pre-application data to the server
  async submitPreApplication(answers) {
    try {
      this.showLoader = true;
      normalizeAllLocationAddresses(answers);
      validatePreApplicationFields(answers);
      await patchPreApplication({preApplicationId: this.preApplicationId, requestBody: answers, policyId: this.policyId});
      this.hasFetchedData = false;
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
      else {
        throw new Error('Error creating proposed carriers', response);
      }
    } catch (error) {
      this.handleError(error);
    } finally{
      this.showLoader = false;
    }
  }

  // Submit the coverage data to the server
  async submitCoverage(answers) {
    try {
      if (!this.quoteId) {
        return
      }
      this.showLoader = true;
    const { transformedCoverageAnswers, transformedAcknowledgementAnswers } = transformCoverageAndAcknowledgementAnswers(
        answers,
        this.acknowledgementQuestionIds,
        this.questions
    );
    const payload = { coverageAnswers: transformedCoverageAnswers, acknowledgementAnswers: transformedAcknowledgementAnswers };
      const response = await patchCoverages({ quoteId: this.quoteId, requestBody: payload });
      if (response) {
        this.dispatchEvent(new CustomEvent('coveragesubmitted'));
      }
      else {
        throw new Error('Error submitting coverage', response);
      }
    } catch (error) {
      this.handleError(error);
    } finally{
      this.showLoader = false;
    }
  }

  async handleRequote() {
    try {
      this.showLoader = true;
      const response = await requote({ policyId: this.policyId });
      if(response){
        this.handleRefreshApplication();
      }
      else {
        throw new Error('Error requoting', response);
      }
    } catch (error) {
      this.handleError(error);
    } finally {
      this.showLoader = false;
    }
  }

  async handleRestartQuote() {
    try {
      this.showLoader = true;
      const response = await restartQuote({ policyId: this.policyId });
      if(response){
        this.handleRefreshApplication();
      }
      else {
        throw new Error('Error restarting quote', response);
      }
    } catch (error) {
      this.handleError(error);
    } finally {
      this.showLoader = false;
    }
  }

  // Handle the error
  handleError(error) {
    const errorMessage = formatErrorMessage(error);
    console.error('Error: ', errorMessage);
    this.setErrorWithTimeout(errorMessage);
    this.showToast('Error', errorMessage, 'error');
  }

  handleCriticalError(error, message='There was an error loading the questionnaire. Please check the policy type and try again later.') {
    this.showLoader = false;
    this.hasFetchedData = false;
    console.error('Critical Error: ', formatErrorMessage(error));
    this.criticalError = message;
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
      let errorMessage = formatErrorMessage(error);
      errorMessage += '\n New form will be created in 3 seconds...';
      this.handleError(errorMessage, 3000);
      setTimeout(() => {
        this.handleRefreshApplication();
      }, 3000);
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
            case 'coverage':
                this.submitCoverage(event.data.answers);
                break;
            case 'error':
                this.handleCriticalError(event.data.message,);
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
            layout: this.layout
        };
        
        // Only add businessClasses if it exists
        if(this.processType === 'pre-application') {
          if (this.businessClasses && this.businessClasses.length > 0) {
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

