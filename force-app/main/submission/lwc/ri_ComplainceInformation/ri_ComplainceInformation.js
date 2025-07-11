import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord } from 'lightning/uiRecordApi';

import SIGNED_APPLICATION_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.Signed_Application_provided__c';
import PROOF_OF_PRIOR_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Prior__c';
import ANY_EXCLUDED_DRIVERS_FIELD from '@salesforce/schema/VRNA__Policy__c.Any_excluded_drivers__c';
import UM_LIMITS_LESS_THAN_BI_FIELD from '@salesforce/schema/VRNA__Policy__c.UM_UIM_is_rejected_lower_limit_than_BI__c';
import PIP_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.PIP_Rejected__c';
import DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Defensive_Driving_Discount_Applied__c';
import GOOD_STUDENT_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Good_Student_Discount_Applied__c';
import PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Homeownership_Discount_Applied__c';
import ADDRESS_DISCREPANCIES_FIELD from '@salesforce/schema/VRNA__Policy__c.Address_Discrepancies__c';
import CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Central_Alarm_Discount_Applied__c';
import WIND_MITIGATION_DISCOUNT_APPLIED_FIELD from '@salesforce/schema/VRNA__Policy__c.Wind_Mitigation_discount__c';
import FOUR_POINT_INSPECTION_FIELD from '@salesforce/schema/VRNA__Policy__c.Have_4_point_inspections_done__c';
import FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD from '@salesforce/schema/VRNA__Policy__c.Flood_Policy_Rejection_Acceptance_Form__c';
import PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD from '@salesforce/schema/VRNA__Policy__c.Proof_of_Prior_New_Purchase_Provided__c';
import NFIP_POLICY_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.NFIP_Policy_Submitted__c';
import CARRIER_REQUESTED_PHOTOS_FIELD from '@salesforce/schema/VRNA__Policy__c.Carrier_Requested_Photos__c';
import DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD from '@salesforce/schema/VRNA__Policy__c.Different_carriers_for_base_policies__c';
import BENEFICIARY_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Beneficiary_Forms_Submitted__c';
import BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Beneficiary_and_Tax_Forms_Submitted__c';
import LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.Loss_Runs_Provided_with_the_Quote__c';
import TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Terrorism_Form_Signed_if_Rejected__c';
import QUOTE_PROPOSAL_SIGNED_FIELD from '@salesforce/schema/VRNA__Policy__c.Quote_Proposal_Signed__c';
import SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Supplemental_Applications_Submitted__c';
import DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Diligent_Effort_Forms_Submitted__c';
import UM_UIM_IS_REJECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.UM_UIM_is_Rejected__c';
import TERRORISM_FORM_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Terrorism_Form_Submitted__c';
import POLICY_BINDER_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Binder_Submitted__c';
import MVR_PROVIDED_WITH_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.MVRs_Provided_with_Quote_if_Applicable__c';
import IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD from '@salesforce/schema/VRNA__Policy__c.IFTA_reports_provided_with_the_quote__c';
import FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD from '@salesforce/schema/VRNA__Policy__c.FEIN_MC_DOT_numbers_provided__c';
import QUOTE_PROPOSAL_SUBMITTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Quote_Proposal_Submitted__c';

const COMPLIANCE_FIELD_MAP = {
    'signedApplication': SIGNED_APPLICATION_PROVIDED_FIELD.fieldApiName,
    'proofOfPrior': PROOF_OF_PRIOR_FIELD.fieldApiName,
    'excludedDrivers': ANY_EXCLUDED_DRIVERS_FIELD.fieldApiName,
    'umUimRejection': UM_LIMITS_LESS_THAN_BI_FIELD.fieldApiName,
    'defensiveDriving': DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD.fieldApiName,
    'goodStudent': GOOD_STUDENT_DISCOUNT_APPLIED_FIELD.fieldApiName,
    'homeownershipProof': PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD.fieldApiName,
    'pipRejection': PIP_REJECTED_FIELD.fieldApiName,
    'addressDiscrepancy': ADDRESS_DISCREPANCIES_FIELD.fieldApiName,
    'centralAlarm': CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD.fieldApiName,
    'windMitigation': WIND_MITIGATION_DISCOUNT_APPLIED_FIELD.fieldApiName,
    'fourPointInspection': FOUR_POINT_INSPECTION_FIELD.fieldApiName,
    'floodWaiverForm': FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD.fieldApiName,
    'proofOfPriorOrPurchase': PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD.fieldApiName,
    'nfipPolicy': NFIP_POLICY_SUBMITTED_FIELD.fieldApiName,
    'carrierPhotos': CARRIER_REQUESTED_PHOTOS_FIELD.fieldApiName,
    'differentCarriers': DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD.fieldApiName,
    'beneficiaryForms': BENEFICIARY_FORMS_SUBMITTED_FIELD.fieldApiName,
    'beneficiaryAndTaxForms': BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD.fieldApiName,
    'lossRuns': LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD.fieldApiName,
    'terrorismForm': TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD.fieldApiName,
    'quoteProposal': QUOTE_PROPOSAL_SIGNED_FIELD.fieldApiName,
    'supplementalApplications': SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD.fieldApiName,
    'diligentEffortForms': DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD.fieldApiName,
    'umUimRejected': UM_UIM_IS_REJECTED_FIELD.fieldApiName,
    'terrorismFormSubmitted': TERRORISM_FORM_SUBMITTED_FIELD.fieldApiName,
    'policyBinder': POLICY_BINDER_SUBMITTED_FIELD.fieldApiName,
    'mvrs': MVR_PROVIDED_WITH_QUOTE_FIELD.fieldApiName,
    'iftaReports': IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD.fieldApiName,
    'identificationNumbers': FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD.fieldApiName,
    'quoteProposalSubmitted': QUOTE_PROPOSAL_SUBMITTED_FIELD.fieldApiName
};
export default class Ri_ComplainceInformation extends LightningElement {
    @api recordId;
    @api questions = [];
    @api questionSets = [];
    @api yesNoOptions;
    
    @track showUploadSection = {};
    @track fileName = {};
    // @track showComplianceQuestions = false;
    @track showUploadButton = true;
    @track showDocumentType = false;
    @track isMultiple = false;
    @track comments = '';
    @track documentType = '';
    @track hasUploadedDocuments = {};
    @track localQuestionAnswers = {};
    @track isLoading = false;

    //This is to prevent the parent from resetting the questionAnswers property when file upload is successful
    @track _isInitialized = false;

    @api
    set questionAnswers(val) {
        this._questionAnswers = val;
        
        // Only initialize once, never reset
        if (!this._isInitialized) {
            this.localQuestionAnswers = { ...val };
            this._isInitialized = true;
        } 
    }
    get questionAnswers() {
        return this._questionAnswers;
    }
    get questionAnswersList() {        
        // Check if any question has "No" selected and needs upload
        const hasAnyUploadPending = this.questions.some(q => {
            const questionSet = this.questionSets.find(qs => qs.question === q);
            const fieldName = questionSet ? questionSet.field : q;
            const answer = this.localQuestionAnswers[fieldName];
            return answer === 'No' && !this.hasUploadedDocuments[q];
        });

        return this.questions.map((q) => {
            // Find the corresponding field name from questionSets
            const questionSet = this.questionSets.find(qs => qs.question === q);
            const fieldName = questionSet ? questionSet.field : q;
            
            const answer = this.localQuestionAnswers[fieldName];
            const needsUpload = answer === 'No' && !this.hasUploadedDocuments[q];
            
            // Disable this question if:
            // 1. There's any upload pending AND
            // 2. This specific question is NOT the one that needs upload
            const disabled = hasAnyUploadPending && !needsUpload;
            
            const result = {
                question: q,
                value: this.localQuestionAnswers[fieldName] || '',
                showUpload: this.showUploadSection[q] || false,
                fileName: this.fileName[q] || '',
                disabled: disabled
            };
            
            return result;
        });
    }

    get showComplianceQuestions() {
        return this.questions && this.questions.length > 0;
    }

    handleAnswerChange(event) {
        try {
            const { name, value } = event.target;
            
            const questionSet = this.questionSets.find(qs => qs.question === name);
            const fieldName = questionSet ? questionSet.field : name;
            
            // Create a new object to ensure reactivity
            const updatedAnswers = { ...this.localQuestionAnswers };
            updatedAnswers[fieldName] = value;
            this.localQuestionAnswers = updatedAnswers;
            

            // Show upload section if answer is "No"
            if (value === 'No') {
                this.showUploadSection = {
                    ...this.showUploadSection,
                    [name]: true,
                };
                // Set document type from questionSets
                const questionSet = this.questionSets.find(qs => qs.question === name);
                this.documentType = questionSet ? questionSet.documentType : 'OTH';
            } else {
                this.showUploadSection = {
                    ...this.showUploadSection,
                    [name]: false,
                };
            }
        } catch (error) {
            console.error('Error in handleAnswerChange:', error);
        }
    }


    async handleUploadSuccess(event) {
        const { documentType, fileName } = event.detail;
        
        // Find the question that matches this document type from questionSets
        const questionSet = this.questionSets.find(qs => qs.documentType === documentType);
        const question = questionSet ? questionSet.question : null;
        const fieldName = questionSet ? questionSet.field : null;
        
        
        if (question && fieldName) {
            // Create a new object to ensure reactivity
            const updatedAnswers = { ...this.localQuestionAnswers };
            updatedAnswers[fieldName] = 'Yes';
            this.localQuestionAnswers = updatedAnswers;
            
            // Hide the upload section
            this.showUploadSection = {
                ...this.showUploadSection,
                [question]: false
            };
            // Update fileName for display
            this.fileName = {
                ...this.fileName,
                [question]: fileName
            };
            // Mark as uploaded
            this.hasUploadedDocuments = {
                ...this.hasUploadedDocuments,
                [question]: true
            };
            // Immediately update the Salesforce record
            const salesforceField = COMPLIANCE_FIELD_MAP[fieldName];
            if (salesforceField && this.recordId) {
                const fields = { Id: this.recordId };
                fields[salesforceField] = 'Yes';
                try {
                    await updateRecord({ fields });
                } catch (error) {
                    this.showToast('Error', 'Failed to update record: ' + (error.body?.message || error.message), 'error');
                }
            }
        }
    }


    async handleSaveAndContinue() {
        try {
            this.isLoading = true;
            const fields = { Id: this.recordId };

            for (const [fieldKey, value] of Object.entries(this.localQuestionAnswers)) {
                if (value && value !== '') {
                    const salesforceField = COMPLIANCE_FIELD_MAP[fieldKey];
                    if (salesforceField) {
                        fields[salesforceField] = value;
                    }
                }
            }
            if (Object.keys(fields).length > 1) {
                await updateRecord({ fields });
            }

            // Show success message
            this.showToast('Success', 'Compliance information completed successfully', 'success');

            // Dispatch success event with complete flag
            this.dispatchEvent(new CustomEvent('compliancecomplete', {
                detail: {
                    complete: true,
                    questionAnswers: this.localQuestionAnswers,
                    success: true,
                    refreshData: true
                }
            }));
            
        
            this.dispatchEvent(new CustomEvent('formupdate', {
                detail: {
                    modalKey: 'complianceInformation',
                    formData: this.localQuestionAnswers,
                    success: true,
                    refreshData: true,
                    continueToNext: false // No next modal for compliance
                }
            }));
        } catch (error) {
            this.showToast('Error', 'An error occurred while saving: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }



} 