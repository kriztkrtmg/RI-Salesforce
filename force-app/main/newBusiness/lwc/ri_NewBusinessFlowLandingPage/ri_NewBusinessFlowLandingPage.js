import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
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

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(
    LightningElement
) {
    @api policyId;
    @api effectiveDate;
    @api fullAccountName;
    @api policyType;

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

    handleGoToPolicyPage() {
        window.open(`/${this.policyId}`, '_blank');
    }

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

    handleEffectiveDateChange(event) {
        this.effectiveDate = event.detail.value;
    }

    handleExpirationDateChange(event) {
        this.expirationDate = event.detail.value;
    }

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

        // Validate date range
        if (this.effectiveDate && this.expirationDate) {
            const effectiveDate = new Date(this.effectiveDate);
            const expirationDate = new Date(this.expirationDate);

            if (expirationDate < effectiveDate) {
                this.showErrorMessage(
                    'expirationDate',
                    'Expiration date must be greater than Effective date'
                );
                isValid = false;
            }
        }

        return isValid;
    }

    showErrorMessage(fieldName, message) {
        const inputField = this.template.querySelector(
            `[data-id="${fieldName}"]`
        );
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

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
            this.handleGoToPolicyPage();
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

    handleProposedDateChange(event) {
        this.proposedDate = event.detail.value;
    }

    handleProposalCommentsChange(event) {
        this.proposalComments = event.detail.value;
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.fileName = file.name;
            this.fileData = file;
            this.fileExtension = file.name.split('.').pop();
            this.isFileUploadedDisabled = !this.fileData;
        }
    }

    closeProposalModal() {
        this.isProposalModal = false;
    }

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

        // Validate date range
        if (this.effectiveDate && this.expirationDate) {
            const effectiveDate = new Date(this.effectiveDate);
            const expirationDate = new Date(this.expirationDate);

            if (expirationDate < effectiveDate) {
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
                await createTaskFromFiles({
                    policyId: this.policyId,
                    activityDate: this.proposedDate,
                    subject: this.subject,
                    status: this.status,
                    type: this.type,
                    priority: this.priority,
                    description: this.proposalComments?.trim() || '',
                })
                    .then((result) => {
                        if (result) {
                            this.handleFileUpload(result);
                        } else {
                            this.showToast(
                                'Error',
                                'Failed to create task',
                                'error'
                            );
                        }
                    })
                    .catch((error) => {
                        console.error('Error creating task:', error);
                    });
            }

            this.showToast(
                'Success',
                'Policy updated successfully' +
                    (shouldCreateTask ? ' and task created.' : ''),
                'success'
            );
            this.isProposalModal = false;
            this.handleGoToPolicyPage();
        } catch (error) {
            console.error('Error saving policy or creating task:', error);
            this.showToast(
                'Error',
                error.body?.message || 'Failed to update policy or create task',
                'error'
            );
        } finally {
            this.isProposalModalLoading = false;
        }
    }

    handleFileUpload(id) {
        if (this.fileData) {
            const file = this.fileData;
            this.isLoading = true;
            prepareUploadRequest({
                fileName: this.fileName,
                fileExtension: this.fileExtension,
                recordId: id,
                documentType: 'QUOTE',
                comments: this.proposalComments?.trim() || '',
                customDocumentTypeName: 'Custom',
            })
                .then((uploadFileRequestMeta) => {
                    this.fileUpload(this.fileData, uploadFileRequestMeta);
                })
                .catch((error) => {
                    this.showToast('Error', error.body.message, 'error');
                })
                .finally(() => {
                    this.isLoading = false;
                });
        }
    }

    fileUpload(file, uploadFileRequestMeta) {
        if (!file || !uploadFileRequestMeta) {
            console.error('File or meta data is missing');
            this.showToast('Error', 'File or meta data is missing', 'error');
            this.isError = true;
            return;
        }

        // Start the file upload process
        this.isLoading = true;

        const tokenPromise = getSynergyToken();
        const urlPromise = getUploadUrl();

        // Chain the promises using then, catch, and finally
        Promise.all([tokenPromise, urlPromise])
            .then(([token, url]) => {
                const myHeaders = new Headers();
                myHeaders.append('Authorization', 'Bearer ' + token);
                const formData = new FormData();
                formData.append('file', file);
                formData.append('uploadFileRequestMeta', uploadFileRequestMeta);

                const requestOptions = {
                    method: 'POST',
                    headers: myHeaders,
                    body: formData,
                    redirect: 'follow',
                };

                return fetch(url, requestOptions); // Return fetch promise
            })
            .then((response) => {
                // Response status and success status checking
                if (!response.ok) {
                    this.isError = true;
                    throw new Error(
                        `Upload Failed HTTP status : ${response.status}`
                    );
                } else {
                    return response.json(); // Return the result JSON to chain the next `.then`
                }
            })
            .then((result) => {
                if (
                    result &&
                    !Object.values(result).includes('Successfully linked file')
                ) {
                    this.isError = true;
                    throw new Error(
                        `Upload Failed due to error result: ${result}`
                    );
                }
            })
            .catch((error) => {
                console.error('Error during file upload:', error);
                this.isError = true;
                this.showToast(
                    'Error',
                    'File upload failed: ' + error.message,
                    'error'
                );
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    closeWonModal() {
        this.isWonModal = false;
    }

    handleDateBoundChange(event) {
        this.dateBound = event.detail.value;
    }

    handlePolicyNumberChange(event) {
        this.policyNumber = event.detail.value;
    }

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

        // Validate date range
        if (this.effectiveDate && this.expirationDate) {
            const effectiveDate = new Date(this.effectiveDate);
            const expirationDate = new Date(this.expirationDate);

            if (expirationDate < effectiveDate) {
                this.showErrorMessage(
                    'expirationDate',
                    'Expiration date must be greater than Effective date'
                );
                isValid = false;
            }
        }

        // Validate Date Bound is not in the past
        if (this.dateBound) {
            const dateBound = new Date(this.dateBound);
            const today = new Date();
            today.setHours(0, 0, 0, 0);

            if (dateBound < today) {
                this.showErrorMessage(
                    'dateBound',
                    'Date Bound cannot be in the past'
                );
                isValid = false;
            }
        }

        return isValid;
    }

    handleWonModalSave() {
        if (!this.validateWonModalFields()) {
            return;
        }

        try {
            // Close the Won Modal first
            this.isWonModal = false;

            // Use requestAnimationFrame to ensure DOM updates are complete
            requestAnimationFrame(() => {
                this.showComplianceModal = true;
            });
        } catch (error) {
            console.error('Error handling modal transition:', error);
            this.showToast('Error', 'Failed to open compliance modal', 'error');
        }
    }

    handleComplianceSave(event) {
        try {
            const { billing, compliance } = event.detail;
            console.log('Compliance Save:', { billing, compliance });
            // Handle the save event from compliance modal
            this.showComplianceModal = false;
            // Add your save logic here
        } catch (error) {
            console.error('Error handling compliance save:', error);
            this.showToast('Error', 'Failed to save compliance data', 'error');
        }
    }

    handleComplianceDoItLater() {
        try {
            this.showComplianceModal = false;
            // Add your "do it later" logic here
        } catch (error) {
            console.error('Error handling do it later:', error);
            this.showToast('Error', 'Failed to process request', 'error');
        }
    }

    handleComplianceCancel() {
        try {
            this.showComplianceModal = false;
        } catch (error) {
            console.error('Error handling compliance cancel:', error);
            this.showToast('Error', 'Failed to close modal', 'error');
        }
    }
}
