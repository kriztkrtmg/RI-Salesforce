import { LightningElement, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getApplication from "@salesforce/apex/RI_BrizaController.getApplication";
import getBusinessClasses from "@salesforce/apex/RI_BrizaController.getBusinessClasses";
import createProposedCarriers from "@salesforce/apex/RI_BrizaController.createProposedCarriers";
import patchPreApplication from "@salesforce/apex/RI_BrizaController.patchPreApplication";
import patchApplication from "@salesforce/apex/RI_BrizaController.patchApplication";

const BRIZA_PAGE_URL = '/apex/Briza_Questionnaire';
const WORKERS_COMP_DB_NAME = 'BrizaWorkersCompDB';
const WORKERS_COMP_DB_VERSION = 1;
const WORKERS_COMP_STORE_NAME = 'workersCompensationClasses';
const WORKERS_KEY = 'stateCode';
const WORKERS_COMP_S3_URL = 'https://s3.us-east-1.amazonaws.com/ri.sage-image/briza/workersCompensationClasses.json';
const BASE_URL = window.location.origin;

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
 
  get iframeStyle() {
    return this.showLoader ? 'display:none;' : '';
  }

  get pageUrl() {
    return BRIZA_PAGE_URL;
  }

  get isProcessTypeQuote() {
    return this.processType === 'quote';
  }

  get isWorkersCompensation() {
    return (
        this.answers &&
        Array.isArray(this.answers.RequestedTypesOfInsurance) &&
        this.answers.RequestedTypesOfInsurance[0] === 'wc'
    );
 }

  get isWorkersCompensationPreApplication() {
    return this.processType === 'pre-application' && this.isWorkersCompensation;
  }

  connectedCallback() {
    this.init();
    window.addEventListener('message', this.iframeMessageHandler.bind(this));
  }

  disconnectedCallback() {
    window.removeEventListener('message', this.iframeMessageHandler.bind(this));
  }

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
      console.error('Error during initialization: ', error.message );
      this.error = error;
      
    }
  }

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
      throw new Error('Error fetching data: ' + error.message);
    }
  }

  handleLoadPreApplication(result) {
    this.preApplicationId = result.application.id;
    this.extractQuestionnaireData(result.application);
    this.extractHeaderData(result.application.answers);
  }

  handleLoadApplication(result) {
    this.applicationId = result.application.id;
    this.extractQuestionnaireData(result.application);
    this.extractHeaderData(result.application.answers);
  }

  handleLoadQuote(result) {
    this.headerData = result.policyHeader;
    this.quoteData = result.quotes.data;
    // As there is no iframe for quote, we set the loader to false
    this.showLoader = false;
  }

  extractQuestionnaireData(application) {
    this.questions = application.questionnaire.questions;
    this.answers = application.answers;
    this.layout = application.questionnaire.layout;
  }

  extractHeaderData(answers) {
    this.headerData.BusinessName = answers.BusinessName;
    this.headerData.Location1Address = answers.Location1Address;
    this.headerData.RequestedTypesOfInsurance = answers.RequestedTypesOfInsurance;
  }

  async getBusinessClasses() {
    try {
      const result = await getBusinessClasses({productTypeSlug: this.answers.RequestedTypesOfInsurance[0]});
      this.businessClasses = result.data;
    } catch (error) {
      throw new Error('Error fetching business classes: ' + error.message);
    }
  }
  
  async submitPreApplication(answers) {
    try {
      this.iframeReady = false;
      this.hasFetchedData = false;
      this.showLoader = true;
      await patchPreApplication({preApplicationId: this.preApplicationId, requestBody: answers, policyId: this.policyId});
      await this.init();
    } catch (error) {
      console.error('Error submitting pre-application: ', error.message || error.body || error.stack);
      this.error = error;
    }finally{
      this.showLoader = false;
    }
  }

  async submitApplication(answers) {
    try {
      this.iframeReady = false;
      this.hasFetchedData = false;
      this.showLoader = true;
      await patchApplication({applicationId: this.applicationId, requestBody: answers, policyId: this.policyId});
      await this.init();
    } catch (error) {
      console.error('Error submitting application: ', error.message || error.body || error.stack);
      this.error = error;
    }finally{
      this.showLoader = false;
    }
  }

  async handleSaveQuote(event) {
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
      console.error('Error saving quote: ', error.message || error.body || error.stack);
      this.error = error;
    }finally{
      this.showLoader = false;
    }
  }
  handleError() {
    this.error = null;
    this.hasFetchedData = false;
    this.showLoader = true;
    this.init();
  }

  get errorMessage() {
    if (!this.error) return '';
    if (typeof this.error === 'string') return this.error;
    if (this.error.message) {
        if (typeof this.error.message === 'string') return this.error.message;
        if (typeof this.error.message === 'object') {
            if (this.error.message.meta) {
                if (typeof this.error.message.meta === 'string') return this.error.message.meta;
                if (typeof this.error.message.meta === 'object' && this.error.message.meta.reason) return this.error.message.meta.reason;
            }
        }
    }
    try {
        return JSON.stringify(this.error);
    } catch (e) {
        return 'An error occurred while loading the questionnaire';
    }
  }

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

  handleRefreshQuote() {
    this.hasFetchedData = false;
    this.showLoader = true;
    this.init();
  }

}