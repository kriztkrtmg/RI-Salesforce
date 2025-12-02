import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import imageUrl from '@salesforce/resourceUrl/Thumbs_Up';
import { updateRecord } from 'lightning/uiRecordApi';
import createTaskFromFiles from '@salesforce/apex/RI_CreateTaskFromFilesController.createTaskFromFiles';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import DATE_BOUND_FIELD from '@salesforce/schema/VRNA__Policy__c.Date_Bound__c';
import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import prepareUploadRequest from '@salesforce/apex/RI_DocumentUploadController.prepareUploadRequest';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';
import getPolicyRecordTypeId from '@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import BILLING_FREQUENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Frequency__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__c';
import AGENT_FEE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Custom_Fee_2__c';
import ISSUING_CARRIER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__c';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import SUB_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Sub_Producer__c';
import POST_BIND_INSPECTION_REQUIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import POLICY_TERM_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Term__c';
import INITIAL_PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_via_Broker__c';
import INITIAL_AMOUNT_COLLECTED_FIELD from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import DETAILED_OPERATIONS_DESCRIPTION_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';
import MORE_DETAIL_FIELD from '@salesforce/schema/VRNA__Policy__c.Please_Provide_more_detail__c';
import OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_300K_Personal_Liability_Limit__c';
import INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD from '@salesforce/schema/VRNA__Policy__c.Insured_Prefer_100K_or_Carrier_Limit__c';
import OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD from '@salesforce/schema/VRNA__Policy__c.Offered_Auto_Pay_Declined_by_Insured__c';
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
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import RISK_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(
    LightningElement
) {
    @api policyId;
    @api effectiveDate;
    @api fullAccountName;
    @api policyType;
    @api department;
    @track riskState;

    isAddQuotes = false;
    isLaunchRater = false;
    @track isPopUpModal = false;
    @track isSaving = false;
    @track quoteId;
    addMore = false;
    imageUrl = imageUrl;
    subject = 'Quote Proposal';
    status = 'Completed';
    activityDate;
    description;
    type = 'Proposal';
    priority = 'Normal';
    isRecurrence = false;
    @track isQuotingModalLoading = false;
    @track isProposalModalLoading = false;
    expirationDate;
    dateBound;
    policyNumber;
    hasValidStatus;
    selectedCarrierAccountId;
    quotePremiumAmount;

    showMarketAccess = true;
    @track isProposalModal = false;
    @track proposedDate = '';
    @track proposalComments = '';
    @track fileName = '';
    @track fileData;
    @track fileExtension;
    @track isFileUploadedDisabled = true;
    @track isWonModal = false;
    @track showComplianceModal = false;

    @track policyRecordTypeId;

    @track complianceModalData = {};

    @track naicsCode = '';
    @track naicsDescription = '';
    @track isNaicsValid = false;

    @wire(getPolicyRecordTypeId, {
        lob: '$policyType',
        selectedAccountId: null,
    })
    wiredPolicyRecordTypeId({ data, error }) {
        if (data) {
            this.policyRecordTypeId = data;
        } else if (error) {
            console.error('Error getting policy record type ID:', error);
            this.showToast(
                'Error',
                'Failed to get policy record type ID',
                'error'
            );
        }
    }

    @wire(getRecord, { recordId: '$policyId', fields: [DEPARTMENT_FIELD, RISK_STATE_FIELD] })
    wiredPolicyRecord({ error, data }) {
        if (data) {
            this.department = data.fields.VRNA__Department__c.value;
            this.riskState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
        } else if (error) {
            console.error('Error getting policy record:', error);
        }
    }

    handleGoToPolicyPage() {
        window.open(`/${this.policyId}`, '_self');
    }

    /**
     * Handles the modal launch logic based on quote statuses
     * Checks for Won status first, then Proposal and Quoting statuses
     */
    handleGoToPopUpModal() {
        try {
            const childCmp = this.template.querySelector(
                'c-ri-_quick-proposal'
            );
            if (!childCmp) {
                this.showToast(
                    'Component Error',
                    'Unable to locate Quick Proposal component.',
                    'error'
                );
                return;
            }

            const quotes = childCmp.getAllQuotes();
            if (!quotes || quotes.length === 0) {
                this.showToast(
                    'Warning',
                    'No quotes available in the table.',
                    'warning'
                );
                return;
            }

            // Check for 'Won' status first
            const hasWonStatus = quotes.some((q) => q.Status__c === 'Won');
            if (hasWonStatus) {
                this.isWonModal = true;
                this.isProposalModal = false;
                this.isPopUpModal = false;
                return;
            }

            const quotingTriggerStatuses = [
                'Received from Carrier',
                'Denied by Carrier',
            ];
            const proposalTriggerStatuses = [
                'Proposed to Insured',
                'Rejected by Insured',
            ];

            // Check if any quote has proposal status
            const hasProposalStatus = quotes.some((q) =>
                proposalTriggerStatuses.includes(q.Status__c)
            );
            // Check if any quote has quoting status
            const hasQuotingStatus = quotes.some((q) =>
                quotingTriggerStatuses.includes(q.Status__c)
            );

            if (hasProposalStatus) {
                this.isProposalModal = true;
                this.isPopUpModal = false;
            } else if (hasQuotingStatus) {
                this.isPopUpModal = true;
                this.isProposalModal = false;
            } else {
                this.showToast(
                    'Warning',
                    'No eligible quote data found for modal launch.',
                    'warning'
                );
            }
        } catch (err) {
            console.error('Modal launch error:', err);
            this.showToast(
                'Error',
                'Something went wrong while launching the modal.',
                'error'
            );
        }
    }
    handleAddQuotes() {
        this.isAddQuotes = true;
        this.isLaunchRater = false;
    }

    closePopUpModal() {
        this.isPopUpModal = false;
    }

    /**
     * Handles changes to the effective date field
     * @param {Event} event - The change event from the input field
     */
    handleEffectiveDateChange(event) {
        this.effectiveDate = event.detail.value;
        const inputField = this.template.querySelector('[data-id="effectiveDate"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        
        // Re-validate dependent fields when effective date changes
        if (this.expirationDate) {
            this.validateDateField('expirationDate');
        }
        if (this.dateBound) {
            this.validateDateField('dateBound');
        }
    }

    /**
     * Handles changes to the expiration date field
     * @param {Event} event - The change event from the input field
     */
    handleExpirationDateChange(event) {
        this.expirationDate = event.detail.value;
        const inputField = this.template.querySelector('[data-id="expirationDate"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        
        // Real-time validation
        this.validateDateField('expirationDate');
    }

    /**
     * Updates the policy status in Salesforce
     * @param {string} newStatus - The new status to set on the policy
     */
    async updatePolicyStatus(newStatus) {
        try {
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: newStatus,
                    Id: this.policyId,
                },
            });
            this.showToast(
                'Success',
                `Policy status updated to ${newStatus}`,
                'success'
            );
        } catch (error) {
            console.error('Error updating policy status:', error);
            this.showToast(
                'Error',
                error.body?.message || 'Failed to update policy status',
                'error'
            );
        }
    }

    /**
     * Validates all required fields in the form
     * @returns {boolean} - Returns true if all validations pass, false otherwise
     */
    validateFields() {
        let isValid = true;
        this.resetFieldErrors();

        // Validate Effective Date
        if (!this.effectiveDate) {
            this.showErrorMessage(
                'effectiveDate',
                'Effective Date is required'
            );
            isValid = false;
        }

        // Validate Expiration Date
        if (!this.expirationDate) {
            this.showErrorMessage(
                'expirationDate',
                'Expiration Date is required'
            );
            isValid = false;
        }

        // Validate date range - Expiration Date must be greater than Effective Date
        if (this.effectiveDate && this.expirationDate) {
            const effectiveDate = new Date(this.effectiveDate);
            effectiveDate.setHours(0, 0, 0, 0);
            const expirationDate = new Date(this.expirationDate);
            expirationDate.setHours(0, 0, 0, 0);

            if (expirationDate <= effectiveDate) {
                this.showErrorMessage(
                    'expirationDate',
                    'Expiration date must be greater than Effective date'
                );
                isValid = false;
            }
        }

        return isValid;
    }

    /**
     * Shows an error message on a specific field
     * @param {string} fieldName - The name of the field to show the error on
     * @param {string} message - The error message to display
     */
    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(
            `[data-id="${fieldName}"]`
        );
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

    /**
     * Resets all field validation errors
     */
    resetFieldErrors() {
        // Reset lightning-input fields
        const fields = this.template.querySelectorAll('lightning-input');
        fields.forEach((field) => {
            field.setCustomValidity('');
            field.reportValidity();
        });

        // Reset lightning-textarea fields
        const textareas = this.template.querySelectorAll('lightning-textarea');
        textareas.forEach((textarea) => {
            textarea.setCustomValidity('');
            textarea.reportValidity();
        });
    }

    /**
     * Handles the save operation for the form
     * Updates policy status and dates
     */
    async handleSave() {
        if (this.isSaving) return;

        await Promise.resolve();

        if (!this.validateFields()) return;

        this.isQuotingModalLoading = true;
        this.isSaving = true;

        try {
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: 'Quoting',
                    [EFFECTIVE_DATE_FIELD.fieldApiName]: this.effectiveDate,
                    [EXPIRATION_DATE_FIELD.fieldApiName]: this.expirationDate,
                    Id: this.policyId,
                },
            });

            this.showToast('Success', 'Policy updated successfully', 'success');
            this.closePopUpModal();
            window.open(`/${this.policyId}`, '_blank');

        } catch (error) {
            console.error('Error saving policy:', error);
            this.showToast(
                'Error',
                error.body?.message || 'Failed to update policy',
                'error'
            );
        } finally {
            this.isSaving = false;
            this.isQuotingModalLoading = false;
        }
    }

    /**
     * Shows a toast notification
     * @param {string} title - The title of the toast
     * @param {string} message - The message to display
     * @param {string} variant - The variant of the toast (success, error, warning)
     * @param {string} mode - The mode of the toast (dismissible, pester, sticky)
     */
    showToast(title, message, variant, mode = 'dismissible') {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: mode,
        });
        this.dispatchEvent(event);
    }

    // to conditionally show Market Access
    get showMarketAccessSection() {
        return this.showMarketAccess && !this.isAddQuotes;
    }

    /**
     * Handles changes to the proposed date field
     * @param {Event} event - The change event from the input field
     */
    handleProposedDateChange(event) {
        this.proposedDate = event.detail.value;
        const inputField = this.template.querySelector('[data-id="proposedDate"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    /**
     * Handles changes to the proposal comments field
     * @param {Event} event - The change event from the input field
     */
    handleProposalCommentsChange(event) {
        this.proposalComments = event.detail.value;
    }

    /**
     * Handles file selection and updates component state
     * @param {Event} event - The change event from the file input
     */
    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.fileName = file.name;
            this.fileData = file;
            this.fileExtension = file.name.split('.').pop();
            this.isFileUploadedDisabled = !this.fileData;
        }
    }

    /**
     * Closes the proposal modal and resets form fields
     */
    closeProposalModal() {
        this.isProposalModal = false;
        this.resetProposalFields();
    }

    /**
     * Resets all proposal-related fields to their initial state
     */
    resetProposalFields() {
        this.proposedDate = '';
        this.proposalComments = '';
        this.fileName = '';
        this.fileData = null;
        this.fileExtension = '';
        this.isFileUploadedDisabled = true;
    }

    /**
     * Handles the save operation for the proposal form
     * Updates policy status and creates task if needed
     */
    async handleProposalSave() {
        let isValid = true;
        this.resetFieldErrors();

        // Validate Effective Date
        if (!this.effectiveDate) {
            this.showErrorMessage(
                'effectiveDate',
                'Effective Date is required'
            );
            isValid = false;
        }

        // Validate Expiration Date
        if (!this.expirationDate) {
            this.showErrorMessage(
                'expirationDate',
                'Expiration Date is required'
            );
            isValid = false;
        }

        // Validate date range - Expiration Date must be greater than Effective Date
        if (this.effectiveDate && this.expirationDate) {
            const effectiveDate = new Date(this.effectiveDate);
            effectiveDate.setHours(0, 0, 0, 0);
            const expirationDate = new Date(this.expirationDate);
            expirationDate.setHours(0, 0, 0, 0);

            if (expirationDate <= effectiveDate) {
                this.showErrorMessage(
                    'expirationDate',
                    'Expiration date must be greater than Effective date'
                );
                isValid = false;
            }
        }

        // Validate Proposed Date if needed
        const shouldCreateTask =
            this.fileData ||
            (this.proposalComments && this.proposalComments.trim() !== '');
        if (shouldCreateTask && !this.proposedDate) {
            this.showErrorMessage('proposedDate', 'Proposed Date is required');
            isValid = false;
        }

        // Validate Proposed Date is not in the past
        if (this.proposedDate) {
            const proposedDate = new Date(this.proposedDate);
            const today = new Date();
            today.setHours(0, 0, 0, 0); // Reset time to start of day for accurate date comparison

            if (proposedDate < today) {
                this.showErrorMessage(
                    'proposedDate',
                    'Proposed Date cannot be in the past'
                );
                isValid = false;
            }
        }

        if (!isValid) {
            return;
        }
        this.isProposalModalLoading = true;

        // Update policy status to 'Proposal' and prefill dates
        try {
            await updateRecord({
                fields: {
                    [STATUS_FIELD.fieldApiName]: 'Proposal',
                    [EFFECTIVE_DATE_FIELD.fieldApiName]: this.effectiveDate,
                    [EXPIRATION_DATE_FIELD.fieldApiName]: this.expirationDate,
                    Id: this.policyId,
                },
            });

            const shouldCreateTask =
                this.fileData ||
                (this.proposalComments && this.proposalComments.trim() !== '');
            if (shouldCreateTask) {
                try {
                    const taskId = await createTaskFromFiles({
                        policyId: this.policyId,
                        activityDate: this.proposedDate,
                        subject: this.subject,
                        status: this.status,
                        type: this.type,
                        priority: this.priority,
                        description: this.proposalComments?.trim() || '',
                    });

                    if (taskId && this.fileData) {
                        await this.handleFileUpload(taskId);
                    }
                } catch (error) {
                    console.error('Error creating task or uploading file:', error);
                    this.showToast(
                        'Error',
                        'Failed to create task or upload file: ' + (error.body?.message || error.message),
                        'error'
                    );
                }
            }

            this.showToast(
                'Success',
                'Policy updated successfully' +
                    (shouldCreateTask ? ' and task created.' : ''),
                'success'
            );
            this.isProposalModal = false;
            this.resetProposalFields();
            this.handleGoToPolicyPage();
        } catch (error) {
            console.error('Error saving policy:', error);
            this.showToast(
                'Error',
                error.body?.message || 'Failed to update policy',
                'error'
            );
        } finally {
            this.isProposalModalLoading = false;
        }
    }

    /**
     * Handles file upload for a task
     * @param {string} taskId - The ID of the task to attach the file to
     */
    async handleFileUpload(taskId) {
        if (!this.fileData || !taskId) {
            console.error('File data or task ID is missing:', { fileData: !!this.fileData, taskId });
            return;
        }

        try {
            const uploadFileRequestMeta = await prepareUploadRequest({
                fileName: this.fileName,
                fileExtension: this.fileExtension,
                recordId: taskId,
                documentType: 'QUOTE',
                comments: this.proposalComments?.trim() || '',
                customDocumentTypeName: 'Custom',
            });

            if (!uploadFileRequestMeta) {
                throw new Error('Failed to prepare upload request');
            }

            await this.fileUpload(this.fileData, uploadFileRequestMeta);
        } catch (error) {
            console.error('Error in handleFileUpload:', error);
            this.showToast('Error', 'Failed to prepare file upload: ' + (error.body?.message || error.message), 'error');
        }
    }

    /**
     * Uploads a file to the server
     * @param {File} file - The file to upload
     * @param {Object} uploadFileRequestMeta - Metadata for the upload request
     */
    async fileUpload(file, uploadFileRequestMeta) {
        if (!file || !uploadFileRequestMeta) {
            console.error('File or meta data is missing:', { 
                hasFile: !!file, 
                hasMeta: !!uploadFileRequestMeta,
                metaData: uploadFileRequestMeta 
            });
            this.showToast('Error', 'File or meta data is missing', 'error');
            return;
        }

        this.isLoading = true;

        try {
            const [token, url] = await Promise.all([
                getSynergyToken(),
                getUploadUrl()
            ]);

            const myHeaders = new Headers();
            myHeaders.append('Authorization', 'Bearer ' + token);
            const formData = new FormData();
            formData.append('file', file);
            formData.append('uploadFileRequestMeta', uploadFileRequestMeta);

            const response = await fetch(url, {
                method: 'POST',
                headers: myHeaders,
                body: formData,
                redirect: 'follow'
            });

            if (!response.ok) {
                throw new Error(`Upload Failed HTTP status: ${response.status}`);
            }

            const result = await response.json();
            
            if (!result || !Object.values(result).includes('Successfully linked file')) {
                throw new Error(`Upload Failed due to error result: ${JSON.stringify(result)}`);
            }

            this.showToast('Success', 'File uploaded successfully', 'success');
        } catch (error) {
            console.error('Error during file upload:', error);
            this.showToast('Error', 'File upload failed: ' + error.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * Closes the won modal
     */
    closeWonModal() {
        this.isWonModal = false;
    }

    /**
     * Handles changes to the date bound field
     * @param {Event} event - The change event from the input field
     */
    handleDateBoundChange(event) {
        this.dateBound = event.detail.value;
        const inputField = this.template.querySelector('[data-id="dateBound"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
        
        // Real-time validation
        this.validateDateField('dateBound');
    }

    /**
     * Normalize a date (remove time component)
     * @param {string|Date} date - The date to normalize
     * @returns {Date} - Normalized date with time set to midnight
     */
    normalizeDate(date) {
        const d = new Date(date);
        d.setHours(0, 0, 0, 0);
        return d;
    }

    /**
     * Format a date for display
     * @param {Date} date - The date to format
     * @returns {string} - Formatted date string
     */
    formatDate(date) {
        return date.toLocaleDateString('en-US', {
            month: 'short',
            day: 'numeric',
            year: 'numeric'
        });
    }

    /**
     * Main date validation method - validates and shows errors in real-time
     * @param {string} fieldName - The name of the date field to validate
     */
    validateDateField(fieldName) {
        const value = fieldName === 'expirationDate' ? this.expirationDate : 
                     fieldName === 'dateBound' ? this.dateBound : null;
        
        if (!value) return true; // Empty handled elsewhere

        const fieldValue = this.normalizeDate(value);
        const today = this.normalizeDate(new Date());
        let errorMessage = '';

        switch (fieldName) {
            case 'expirationDate':
                errorMessage = this.validateExpirationDate(fieldValue);
                break;
            case 'dateBound':
                errorMessage = this.validateDateBound(fieldValue, today);
                break;
            default:
                return true; // No validation rule for other fields
        }

        const isValid = !errorMessage;
        if (isValid) {
            const inputField = this.template.querySelector(`[data-id="${fieldName}"]`);
            if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        } else {
            this.showErrorMessage(fieldName, errorMessage);
        }

        return isValid;
    }

    /**
     * Specific rule: expirationDate must be > effectiveDate
     * @param {Date} expirationDate - The expiration date to validate
     * @returns {string} - Error message if invalid, empty string if valid
     */
    validateExpirationDate(expirationDate) {
        if (!this.effectiveDate) return '';
        const effective = this.normalizeDate(this.effectiveDate);
        if (expirationDate <= effective) {
            return 'Expiration date must be greater than Effective date';
        }
        return '';
    }

    /**
     * Specific rule: dateBound must not be after effectiveDate or in future
     * @param {Date} boundDate - The bound date to validate
     * @param {Date} today - Today's date (normalized)
     * @returns {string} - Error message if invalid, empty string if valid
     */
    validateDateBound(boundDate, today) {
        // Check if after effective date
        if (this.effectiveDate) {
            const effective = this.normalizeDate(this.effectiveDate);
            if (boundDate > effective) {
                return `Value must be ${this.formatDate(effective)} or earlier.`;
            }
        }

        // Check if in the future
        if (boundDate > today) {
            return `Value must be ${this.formatDate(today)} or earlier.`;
        }

        return '';
    }

    /**
     * Handles changes to the policy number field
     * @param {Event} event - The change event from the input field
     */
    handlePolicyNumberChange(event) {
        this.policyNumber = event.detail.value;
        const inputField = this.template.querySelector('[data-id="policyNumber"]');
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    }

    /**
     * Validates all fields in the won modal
     * @returns {boolean} - Returns true if all validations pass, false otherwise
     */
    validateWonModalFields() {
        let isValid = true;
        this.resetFieldErrors();

        // Validate Effective Date
        if (!this.effectiveDate) {
            this.showErrorMessage(
                'effectiveDate',
                'Effective Date is required'
            );
            isValid = false;
        }

        // Validate Expiration Date
        if (!this.expirationDate) {
            this.showErrorMessage(
                'expirationDate',
                'Expiration Date is required'
            );
            isValid = false;
        }

        // Validate Date Bound
        if (!this.dateBound) {
            this.showErrorMessage('dateBound', 'Date Bound is required');
            isValid = false;
        }

        // Validate Policy Number
        if (!this.policyNumber) {
            this.showErrorMessage('policyNumber', 'Policy Number is required');
            isValid = false;
        }

        // Validate date range - Expiration Date must be greater than Effective Date
        if (this.effectiveDate && this.expirationDate) {
            const effectiveDate = new Date(this.effectiveDate);
            effectiveDate.setHours(0, 0, 0, 0);
            const expirationDate = new Date(this.expirationDate);
            expirationDate.setHours(0, 0, 0, 0);

            if (expirationDate <= effectiveDate) {
                this.showErrorMessage(
                    'expirationDate',
                    'Expiration date must be greater than Effective date'
                );
                isValid = false;
            }
        }

        // Validate Date Bound - must not be after Effective Date and not in the future
        if (this.dateBound) {
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            const boundDate = new Date(this.dateBound);
            boundDate.setHours(0, 0, 0, 0);

            // Check if after effective date
            if (this.effectiveDate) {
                const effectiveDate = new Date(this.effectiveDate);
                effectiveDate.setHours(0, 0, 0, 0);
                
                if (boundDate > effectiveDate) {
                    const effectiveDateFormatted = effectiveDate.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
                    this.showErrorMessage('dateBound', `Value must be ${effectiveDateFormatted} or earlier.`);
                    isValid = false;
                }
            }

            // Check if in the future
            if (boundDate > today) {
                const todayFormatted = today.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
                this.showErrorMessage('dateBound', `Value must be ${todayFormatted} or earlier.`);
                isValid = false;
            }
        }

        const shouldCreateTask =
            this.fileData ||
            (this.proposalComments && this.proposalComments.trim() !== '');
        if (shouldCreateTask && !this.proposedDate) {
            this.showErrorMessage('proposedDate', 'Proposed Date is required');
            isValid = false;
        }

        // Validate Proposed Date is not in the past
        if (this.proposedDate) {
            const proposedDate = new Date(this.proposedDate);
            const today = new Date();
            today.setHours(0, 0, 0, 0); // Reset time to start of day for accurate date comparison

            if (proposedDate < today) {
                this.showErrorMessage(
                    'proposedDate',
                    'Proposed Date cannot be in the past'
                );
                isValid = false;
            }
        }

        return isValid;
    }

    /**
     * Handles the save operation for the won modal
     * Prepares data for compliance modal
     */
    handleWonModalSave() {
        if (this.isCommercial && !this.isNaicsValid) {
            this.showToast('Error', 'NAICS code is required for Commercial policies.', 'error');
            return;
        }
        if (!this.validateWonModalFields()) {
            return;
        }

        try {
            // Close the Won Modal first
            this.isWonModal = false;

            // Use requestAnimationFrame to ensure DOM updates are complete
            requestAnimationFrame(() => {
                const quickProposal = this.template.querySelector('c-ri-_quick-proposal');
                const quotes = quickProposal.getAllQuotes();
                const wonQuote = quotes.find(q => q.Status__c === 'Won');
                this.complianceModalData = {
                    effectiveDate: this.effectiveDate,
                    expirationDate: this.expirationDate,
                    dateBound: this.dateBound,
                    policyNumber: this.policyNumber,
                    proposedDate: this.proposedDate,
                    proposalComments: this.proposalComments,
                    fileData: this.fileData,
                    fileName: this.fileName,
                    fileExtension: this.fileExtension,
                    selectedCarrierAccountId: wonQuote.Carrier_Name__c,
                    quotePremiumAmount: wonQuote.Premium__c.replace('$', '')
                };
                this.showComplianceModal = true;
            });
        } catch (error) {
            console.error('Error handling modal transition:', error);
            this.showToast('Error', 'Failed to open compliance modal', 'error');
        }
    }

    /**
     * Handles the save operation from the compliance modal
     * Updates policy with all compliance and billing information
     * @param {Event} event - The event containing compliance data
     */
    async handleComplianceSave(event) {
        try {
            const allData = event.detail;
            
            // Create fields object with standard policy fields
            const fields = {
                [STATUS_FIELD.fieldApiName]: allData.status,
                [EFFECTIVE_DATE_FIELD.fieldApiName]: allData.effectiveDate,
                [EXPIRATION_DATE_FIELD.fieldApiName]: allData.expirationDate,
                [POLICY_NUMBER_FIELD.fieldApiName]: allData.policyNumber,
                [DATE_BOUND_FIELD.fieldApiName]: allData.dateBound,
                [BILLING_TYPE_FIELD.fieldApiName]: allData.billingType,
                [BILLING_FREQUENCY_FIELD.fieldApiName]: allData.billingFrequency,
                [BILLING_COMPANY_FIELD.fieldApiName]: allData.billingCompanyId,
                [AGENT_FEE_FIELD.fieldApiName]: allData.agentFee,
                [INITIAL_AMOUNT_COLLECTED_FIELD.fieldApiName]: allData.initialAmountCollected,
                [DETAILED_OPERATIONS_DESCRIPTION_FIELD.fieldApiName]: allData.detailedOperationsDescription,
                [MORE_DETAIL_FIELD.fieldApiName]: allData.moreDetail,
                [BILLED_VIA_BROKER_FIELD.fieldApiName]: allData.billedViaBroker,
                [OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD.fieldApiName]: allData.offered300KPersonalLiabilityLimit,
                [INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD.fieldApiName]: allData.insuredPrefer100KOrCarrierLimit,
                [OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD.fieldApiName]: allData.offeredAutoPayDeclinedByInsured,
                [ISSUING_CARRIER_FIELD.fieldApiName]: allData.issuingCarrierId,
                [AGENCY_CODE_FIELD.fieldApiName]: allData.agencyCode,
                [SUB_PRODUCER_FIELD.fieldApiName]: allData.subProducerId,
                [POST_BIND_INSPECTION_REQUIRED_FIELD.fieldApiName]: allData.postBindInspectionRequired,
                [PAYMENT_METHOD_FIELD.fieldApiName]: allData.paymentMethod,
                [PAY_MODE_FIELD.fieldApiName]: allData.payMode,
                [POLICY_TERM_FIELD.fieldApiName]: allData.policyTerm,
                [INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName]: allData.initialPremiumAmount,
                Id: this.policyId
            };

            // Add NAICS fields for Commercial policies
            if (this.isCommercial && this.naicsCode) {
                fields['VRNA__NAICS_Code__c'] = this.naicsCode;
            }

            // Map compliance fields from child component to Salesforce fields
            if (allData.compliance) {
                const complianceFieldMap = {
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

                // Map each compliance field to its corresponding Salesforce field
                Object.entries(allData.compliance).forEach(([key, value]) => {
                    if (complianceFieldMap[key] && value !== undefined) {
                        fields[complianceFieldMap[key]] = value;
                    }
                });
            }

            // Update policy
            await updateRecord({ fields }).then(async () => {
                // Create task if needed
                const shouldCreateTask =
                this.fileData ||
                (this.proposalComments && this.proposalComments.trim() !== '');
                if (shouldCreateTask) {
                    try {
                        const taskId = await createTaskFromFiles({
                            policyId: this.policyId,
                            activityDate: this.proposedDate,
                            subject: this.subject,
                            status: this.status,
                            type: this.type,
                            priority: this.priority,
                            description: this.proposalComments?.trim() || '',
                        });

                        if (taskId && this.fileData) {
                            await this.handleWonFileUpload(taskId);
                        }
                    } catch (error) {
                        console.error('Error creating task or uploading file:', error);
                        this.showToast(
                            'Error',
                            'Failed to create task or upload file: ' + (error.body?.message || error.message),
                            'error'
                        );
                    }
                }
                this.template.querySelector('c-ri-_-compliance-checklist-modal')?.closeModal();
                this.isProposalModal = false;
                this.resetProposalFields();
                this.showToast(
                    'Success',
                    'Policy updated successfully' +
                        (shouldCreateTask ? ' and task created.' : ''),
                    'success'
                );
            }).catch((error) => {
                console.error('Error updating policy:', error);

                let message = 'Failed to update policy';

                // Try to extract detailed message
                if (error?.body?.output?.errors) {
                    message = error.body.output.errors.map(e => e.message).join(', ');
                } else if (error?.body?.message) {
                    message = error.body.message;
                }

                this.showToast('Error', message, 'error');
            }).finally(() => {
                this.template.querySelector('c-ri-_-compliance-checklist-modal')?.stopLoading();
            });

        } catch (error) {
            console.error('Error saving policy:', error);
            this.showToast(
                'Error',
                error.body?.message || 'Failed to update policy',
                'error'
            );
        } finally {
            this.template.querySelector('c-ri-_-compliance-checklist-modal')?.stopLoading();
            this.isProposalModalLoading = false;
        }
    }

    /**
     * Handles file upload for won status
     * @param {string} taskId - The ID of the task to attach the file to
     */
    async handleWonFileUpload(taskId) {
        if (!this.fileData || !taskId) {
            console.error('File data or task ID is missing:', { fileData: !!this.fileData, taskId });
            return;
        }

        try {
            const uploadFileRequestMeta = await prepareUploadRequest({
                fileName: this.fileName,
                fileExtension: this.fileExtension,
                recordId: taskId,
                documentType: 'QUOTE',
                comments: this.proposalComments?.trim() || '',
                customDocumentTypeName: 'Custom',
            });

            if (!uploadFileRequestMeta) {
                throw new Error('Failed to prepare upload request');
            }

            await this.fileUpload(this.fileData, uploadFileRequestMeta);
        } catch (error) {
            console.error('Error in handleFileUpload:', error);
            this.showToast('Error', 'Failed to prepare file upload: ' + (error.body?.message || error.message), 'error');
        }
    }

    /**
     * Handles the "Do It Later" action from compliance modal
     * Saves the filled values to policy without changing status
     */
    async handleComplianceDoItLater() {
        try {
            const complianceModal = this.template.querySelector('c-ri-_-compliance-checklist-modal');
            if (!complianceModal) {
                throw new Error('Compliance modal not found');
            }

            // Get all current values from the modal
            const currentValues = await complianceModal.getCurrentValues();
            
            // Create fields object with standard policy fields
            const fields = {
                ...Object.entries(currentValues).reduce((acc, [key, value]) => {
                    const fieldMap = {
                        billingType: BILLING_TYPE_FIELD.fieldApiName,
                        billingFrequency: BILLING_FREQUENCY_FIELD.fieldApiName,
                        billingCompanyId: BILLING_COMPANY_FIELD.fieldApiName,
                        agentFee: AGENT_FEE_FIELD.fieldApiName,
                        initialAmountCollected: INITIAL_AMOUNT_COLLECTED_FIELD.fieldApiName,
                        detailedOperationsDescription: DETAILED_OPERATIONS_DESCRIPTION_FIELD.fieldApiName,
                        moreDetail: MORE_DETAIL_FIELD.fieldApiName,
                        billedViaBroker: BILLED_VIA_BROKER_FIELD.fieldApiName,
                        offered300KPersonalLiabilityLimit: OFFERED_300K_PERSONAL_LIABILITY_LIMIT_FIELD.fieldApiName,
                        insuredPrefer100KOrCarrierLimit: INSURED_PREFER_100K_OR_CARRIER_LIMIT_FIELD.fieldApiName,
                        offeredAutoPayDeclinedByInsured: OFFERED_AUTO_PAY_DECLINED_BY_INSURED_FIELD.fieldApiName,
                        issuingCarrierId: ISSUING_CARRIER_FIELD.fieldApiName,
                        agencyCode: AGENCY_CODE_FIELD.fieldApiName,
                        subProducerId: SUB_PRODUCER_FIELD.fieldApiName,
                        postBindInspectionRequired: POST_BIND_INSPECTION_REQUIRED_FIELD.fieldApiName,
                        paymentMethod: PAYMENT_METHOD_FIELD.fieldApiName,
                        payMode: PAY_MODE_FIELD.fieldApiName,
                        policyTerm: POLICY_TERM_FIELD.fieldApiName,
                        initialPremiumAmount: INITIAL_PREMIUM_AMOUNT_FIELD.fieldApiName
                    };
                    
                    if (fieldMap[key] && value !== undefined) {
                        acc[fieldMap[key]] = value;
                    }
                    return acc;
                }, {}),
                Id: this.policyId
            };

            // Add NAICS fields for Commercial policies
            if (this.isCommercial && this.naicsCode) {
                fields['VRNA__NAICS_Code__c'] = this.naicsCode;
            }

            // Map compliance fields
            if (currentValues.compliance) {
                const complianceFieldMap = {
                    signedApplication: SIGNED_APPLICATION_PROVIDED_FIELD.fieldApiName,
                    proofOfPrior: PROOF_OF_PRIOR_FIELD.fieldApiName,
                    excludedDrivers: ANY_EXCLUDED_DRIVERS_FIELD.fieldApiName,
                    umUimRejection: UM_LIMITS_LESS_THAN_BI_FIELD.fieldApiName,
                    defensiveDriving: DEFENSIVE_DRIVING_DISCOUNT_APPLIED_FIELD.fieldApiName,
                    goodStudent: GOOD_STUDENT_DISCOUNT_APPLIED_FIELD.fieldApiName,
                    homeownershipProof: PROOF_OF_HOMEOWNERSHIP_DISCOUNT_APPLIED_FIELD.fieldApiName,
                    pipRejection: PIP_REJECTED_FIELD.fieldApiName,
                    addressDiscrepancy: ADDRESS_DISCREPANCIES_FIELD.fieldApiName,
                    centralAlarm: CENTRAL_ALARM_DISCOUNT_APPLIED_FIELD.fieldApiName,
                    windMitigation: WIND_MITIGATION_DISCOUNT_APPLIED_FIELD.fieldApiName,
                    fourPointInspection: FOUR_POINT_INSPECTION_FIELD.fieldApiName,
                    floodWaiverForm: FLOOD_POLICY_REJECTION_ACCEPTANCE_FORM_FIELD.fieldApiName,
                    proofOfPriorOrPurchase: PROOF_OF_PRIOR_OR_NEW_PURCHASE_FIELD.fieldApiName,
                    nfipPolicy: NFIP_POLICY_SUBMITTED_FIELD.fieldApiName,
                    carrierPhotos: CARRIER_REQUESTED_PHOTOS_FIELD.fieldApiName,
                    differentCarriers: DIFFERENT_CARRIERS_FOR_UNDERLYING_POLICIES_FIELD.fieldApiName,
                    beneficiaryForms: BENEFICIARY_FORMS_SUBMITTED_FIELD.fieldApiName,
                    beneficiaryAndTaxForms: BENEFICIARY_AND_TAX_FORMS_SUBMITTED_FIELD.fieldApiName,
                    lossRuns: LOSS_RUNS_PROVIDED_WITH_THE_QUOTE_FIELD.fieldApiName,
                    terrorismForm: TERRORISM_FORM_SIGNED_IF_REJECTED_FIELD.fieldApiName,
                    quoteProposal: QUOTE_PROPOSAL_SIGNED_FIELD.fieldApiName,
                    supplementalApplications: SUPPLEMENTAL_APPLICATIONS_SUBMITTED_FIELD.fieldApiName,
                    diligentEffortForms: DILIGENT_EFFORT_FORMS_SUBMITTED_FIELD.fieldApiName,
                    umUimRejected: UM_UIM_IS_REJECTED_FIELD.fieldApiName,
                    terrorismFormSubmitted: TERRORISM_FORM_SUBMITTED_FIELD.fieldApiName,
                    policyBinder: POLICY_BINDER_SUBMITTED_FIELD.fieldApiName,
                    mvrs: MVR_PROVIDED_WITH_QUOTE_FIELD.fieldApiName,
                    iftaReports: IFTA_REPORTS_PROVIDED_WITH_QUOTE_FIELD.fieldApiName,
                    identificationNumbers: FEIN_MC_DOT_NUMBERS_PROVIDED_FIELD.fieldApiName,
                    quoteProposalSubmitted: QUOTE_PROPOSAL_SUBMITTED_FIELD.fieldApiName
                };

                Object.entries(currentValues.compliance).forEach(([key, value]) => {
                    if (complianceFieldMap[key] && value !== undefined) {
                        fields[complianceFieldMap[key]] = value;
                    }
                });
            }

            await updateRecord({ fields });
            this.showToast('Success', 'Policy information saved successfully', 'success');
            this.showComplianceModal = false;
            this.handleGoToPolicyPage();
        } catch (error) {
            console.error('Error saving policy information:', error);
            this.showToast(
                'Error',
                error.body?.message || 'Failed to save policy information',
                'error'
            );
        } finally {
            // Stop loading in both components
            const complianceModal = this.template.querySelector('c-ri-_-compliance-checklist-modal');
            if (complianceModal) {
                complianceModal.stopLoading();
            }
        }
    }

    /**
     * Handles the cancel action from compliance modal
     */
    handleComplianceCancel() {
        try {
            this.showComplianceModal = false;
        } catch (error) {
            console.error('Error handling compliance cancel:', error);
            this.showToast('Error', 'Failed to close modal', 'error');
        }
    }

    get isCommercial() {
        return this.department === 'Commercial' || this.department === 'Trucking';
    }

    /**
     * Handles successful NAICS code selection
     * @param {Event} event - The event containing NAICS code data
     */
    handleNaicsSuccess(event) {
        this.naicsCode = event.detail.code;
        this.naicsDescription = event.detail.description;
        this.isNaicsValid = !!this.naicsCode;
    }

    /**
     * Handles NAICS code selection error
     * @param {Event} event - The event containing error information
     */
    handleNaicsError(event) {
        this.isNaicsValid = false;
        this.showToast('Error', 'Failed to update NAICS code: ' + (event.detail?.message || 'Unknown error'), 'error');
    }
}