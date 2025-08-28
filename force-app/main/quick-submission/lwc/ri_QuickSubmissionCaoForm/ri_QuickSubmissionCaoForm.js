import { LightningElement, api, track } from 'lwc';
import submitCAODetails from '@salesforce/apex/RI_QuickSubmissionService.submitCAODetails';

export default class RiQuickSubmissionCAOForm extends LightningElement {
    @track selectedLOB = 'Personal';
    @track isLoading = false;
    @track jsonPayload = null;

    get lobOptions() {
        return [
            { label: 'Personal', value: 'Personal' },
            { label: 'Commercial', value: 'Commercial' }
        ];
    }

    get isPersonal() {
        return this.selectedLOB === 'Personal';
    }

    get isCommercial() {
        return this.selectedLOB === 'Commercial';
    }

    get hasLOBSelection() {
        return this.selectedLOB;
    }

    handleLOBSelected(event) {
        this.selectedLOB = event.detail;
    }

    async handleSubmit(event) {
        event.preventDefault();

        if (this.validateForm()) {
            this.isLoading = true;
            try {
                let formData = null;

                if (this.isPersonal) {
                    const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
                    if (personalForm) {
                        formData = personalForm.getFormData();
                    }
                } else if (this.isCommercial) {
                    const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
                    if (commercialForm) {
                        formData = commercialForm.getFormData();
                    }
                }

                if (formData == null) {
                    return;
                }

                const payload = {
                    accountDetails: {
                        ...formData.accountDetails,
                        accountId: formData.accountDetails.accountId || null,
                        companyName: formData.accountDetails.companyName || null,
                        dateBusinessStarted: formData.accountDetails.dateBusinessStarted || null,
                        businessPhone: formData.accountDetails.businessPhone || null,
                        naics: formData.accountDetails.naics || null
                    },
                    policyDetails: {
                        policyId: formData.policyDetails.policyId || null,
                        policyCoverageType: formData.policyDetails.policyCoverageType,
                        carrier: formData.policyDetails.carrier,
                        effectiveDate: formData.policyDetails.effectiveDate,
                        expirationDate: formData.policyDetails.expirationDate,
                        premium: formData.policyDetails.premium,
                        policyTerm: formData.policyDetails.policyTerm,
                        policyNumber: formData.policyDetails.policyNumber
                    },
                    lob: this.selectedLOB,
                    department: this.selectedLOB
                };

                const result = await submitCAODetails({ payload: payload });
                this.dispatchEvent(new CustomEvent('caoformcomplete', {
                    detail: {
                        account: result.account,
                        policy: result.policy
                    }
                }));

            } catch (error) {
                console.error('Error submitting CAO details:', error);
                this.showToast('Error', 'Failed to submit CAO details: ' + error.body?.message || error.message, 'error');
            } finally {
                this.isLoading = false;
            }
        }
    }

    validateForm() {
        if (!this.hasLOBSelection) {
            this.showToast('Error', 'Please select a Line of Business', 'error');
            return false;
        }

        if (this.isPersonal) {
            const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
            if (personalForm) {
                var a = personalForm.validate()
                if (!a) {
                    return false;
                }
            } else {
                this.showToast('Error', 'Personal form component not found', 'error');
                return false;
            }
        } else if (this.isCommercial) {
            const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
            if (commercialForm) {
                if (!commercialForm.validate()) {
                    return false;
                }
            } else {
                this.showToast('Error', 'Commercial form component not found', 'error');
                return false;
            }
        }
        return true;
    }

    showToast(title, message, variant) {
        const event = new CustomEvent('showtoast', {
            detail: {
                title: title,
                message: message,
                variant: variant
            }
        });
        this.dispatchEvent(event);
    }

    /**
     * Handle prefill event from ri_PolicyUploadAndPreview component
     */
    handlePrefill(event) {
        const { payload } = event.detail;
        console.log('Prefill event received - JSON Payload:', JSON.stringify(payload, null, 2));
        
        this.jsonPayload = payload;
        
        // Auto-select LOB based on policy_type
        this.autoSelectLOB(payload);
    }

    /**
     * Auto-select LOB tab based on policy_type in the payload
     */
    autoSelectLOB(payload) {
        if (!payload || !payload.policy_type) {
            console.log('No policy_type found in payload');
            return;
        }

        const policyType = payload.policy_type.toLowerCase();
        console.log('Policy type found:', policyType);

        if (policyType.includes('personal')) {
            console.log('Setting LOB to Personal');
            this.selectedLOB = 'Personal';
        } else if (policyType.includes('commercial')) {
            console.log('Setting LOB to Commercial');
            this.selectedLOB = 'Commercial';
        } else {
            console.log('No matching LOB found for policy_type:', policyType);
        }

        // Pass jsonPayload to the appropriate form component
        this.passPayloadToForm(payload);
    }

    /**
     * Pass jsonPayload to the appropriate form component based on selected LOB
     */
    passPayloadToForm(payload) {
        // Wait for the next tick to ensure the form components are rendered
        setTimeout(() => {
            if (this.isPersonal) {
                const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
                if (personalForm) {
                    console.log('Passing jsonPayload to Personal Form');
                    personalForm.receiveJsonPayload(payload);
                } else {
                    console.log('Personal form component not found');
                }
            } else if (this.isCommercial) {
                const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
                if (commercialForm) {
                    console.log('Passing jsonPayload to Commercial Form');
                    commercialForm.receiveJsonPayload(payload);
                } else {
                    console.log('Commercial form component not found');
                }
            }
        }, 100);
    }



    @api
    getFormData() {
        return {
            selectedLOB: this.selectedLOB
        };
    }
} 