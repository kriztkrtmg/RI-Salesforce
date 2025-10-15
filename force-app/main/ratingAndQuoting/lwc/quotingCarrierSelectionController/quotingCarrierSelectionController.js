import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCarrierAppointmentRequests from '@salesforce/apex/RI_RNQ_Controller.getCarrierAppointmentRequests';
import getCarriersForQuoting from '@salesforce/apex/RI_QuotingCredsController.getCarriersForQuoting';
import USER_ID from '@salesforce/user/Id';

const COLUMNS = [
    {
        label: 'Carrier',
        fieldName: 'carrierInfo',
        type: 'carrierInfoType',
        typeAttributes: {
            imageurlvalue: { fieldName: 'carrierLogo' },
            carriernamevalue: { fieldName: 'carrierName' },
        },
        cellAttributes: {
            style: 'background-color: #FFFFFF',
        },
        hideDefaultActions: true,
    },
    {
        label: 'Credentials',
        fieldName: 'credentialActions',
        type: 'credentialActionButton',
        typeAttributes: {
            action: { fieldName: 'setlogin' },
            recordid: { fieldName: 'id' },
            recordname: { fieldName: 'carrierName' },
            recordlabel: { fieldName: 'subCodeLabel' },
        },
        cellAttributes: {
            style: 'background-color: #FFFFFF',
        },
        hideDefaultActions: true,
    },
    {
        label: 'Commission',
        fieldName: 'commissionInfo',
        type: 'commissionInfoType',
        typeAttributes: {
            richTextContent: { fieldName: 'commissionStatement' },
            textContent: { fieldName: 'commissionBasePercent' }
        },
        cellAttributes: {
            style: 'background-color: #FFFFFF',
        },
        hideDefaultActions: true,
    },
    {
        label: 'Policy Share',
        fieldName: 'marketShareName',
        cellAttributes: {
            style: 'background-color: #FFFFFF',
        },
        hideDefaultActions: true,
    },
    {
        label: 'Accepting NB Appetite ?',
        fieldName: 'newBusiness',
        cellAttributes: {
            style: 'background-color: #FFFFFF',
        },
        hideDefaultActions: true,
    },
    {
        label: 'Promotions',
        fieldName: 'promotionContent',
        type: 'promotionInfoType',
        typeAttributes: {
            promotionContent: { fieldName: 'promotions' },
        },
        cellAttributes: {
            style: 'background-color: #FFFFFF',
        },
    }
];

const APPOINTMENT_COLUMN = {
    label: 'Appointment',
    fieldName: 'appointmentAction',
    type: 'appointmentActionButton',
    typeAttributes: {
        action: { fieldName: 'setRequest' },
        accountId: { fieldName: 'carrierAccountId' },
        recordStatus: { fieldName: 'appointmentStatus' },
    },
    cellAttributes: {
        style: 'background-color: #FFFFFF',
    },
    hideDefaultActions: true,
};

export default class QuotingCarrierSelectionController extends LightningElement {
    loginDataSet = false;

    get columns() {
        let cols = [...COLUMNS];
        // Use custom criteria for showing APPOINTMENT_COLUMN in second position
        if (!this.hideAppointment) {
            cols.splice(1, 0, APPOINTMENT_COLUMN);
        }
        return cols;
    }

    @track providerData = []; // validCarriers from quotingCarriers lwc
    @track carrierAccountId;
    selectedProviderId;
    selectedProviderName;
    subCodeLabel;
    openSetLogin = false;
    openSetRequest = false;
    isLoading;
    loadingMessage = 'Loading carriers...';

    @api policyType;
    @api policyId;
    @api quotingState;
    @api hideAppointment;

    @api
    get providerOptions() {
        return this.providerData;
    }
    set providerOptions(value) {
        this.providerData = value.map((provider) => ({ ...provider }));
        if (Array.isArray(this.providerData) && this.providerData.length > 0) {
            this.loadCarrierData();
            if (!this.hideAppointment) {
                this.loadCarrierAppointmentRequests();
            }
        }
    }

    @api selectedProviders; // selectedCarrierCodes from quotingCarriers lwc

    getSelectedRow(event) {
        const selectedRows = event.detail.selectedRows;
        this.dispatchEvent(
            new CustomEvent('selected', { detail: selectedRows })
        );
    }

    @track selectedCarrier;
    @api agentId = USER_ID;

    loadCarrierAppointmentRequests() {
        this.isLoading = true;
        getCarrierAppointmentRequests({
            carrierAccountIds: this.providerData.map(
                (provider) => provider.carrierAccountId
            ),
            quotingState: this.quotingState,
        })
            .then((result) => {
                // Create a map of carrierAccountId to appointment info for easier lookup
                const appointmentMap = new Map();
                result.forEach((appointment) => {
                    appointmentMap.set(
                        appointment.carrierAccountId,
                        appointment
                    );
                });

                // Update providerData with appointment information
                this.providerData = this.providerData.map((provider) => {
                    const appointmentInfo = appointmentMap.get(
                        provider.carrierAccountId
                    );
                    if (appointmentInfo) {
                        return {
                            ...provider,
                            appointmentStatus:
                                appointmentInfo.appointmentStatus,
                            setRequest: appointmentInfo.setRequest,
                        };
                    }
                    return provider;
                });
            })
            .catch((error) => {
                console.error('Error loading carrier requests:', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    /**
     * To summarize, this function is responsible for getting credential information from enigma service.
     * We just reused the existing code since we're planning to discontinue enigma service soon.
     */
    loadCarrierData() {
        this.isLoading = true;
        this.loadingMessage = 'Loading carriers...';
        this.dispatchEvent(new CustomEvent('carrierlistavailable', { detail: false }));
        // Get all the credentials for carriers from enigma service of logged in user        
        getCarriersForQuoting({ lobType: this.policyType, stateCode: this.quotingState })
            .then((result) => {
                if (result) {
                    let setLoginMap = new Map();
                    result.forEach((logindata) => {
                        // Filling setLoginMap with information in object type
                        setLoginMap.set(logindata.carriercode, {
                            setLogin: logindata.setlogin,
                            id: logindata.id,
                            subCodeLabel: logindata.subCodeLabel,
                        });
                    });

                    // Since providerData is the validCarriers, we only need credential info for these carriers
                    this.providerData.forEach((provider) => {
                        const loginInfo = setLoginMap.get(provider.carrierCode);
                        // Filling setlogin, id, subCodeLabel info for each of the providerData records that are found in setLoginMap
                        if (loginInfo) {
                            provider.setlogin = loginInfo.setLogin;
                            provider.id = loginInfo.id;
                            provider.subCodeLabel = loginInfo.subCodeLabel;
                        }
                    });



                    // Now we have credential information for providerData records.
                    this.loginDataSet = true;
                    this.dispatchEvent(new CustomEvent('carrierlistavailable', { detail: true }));
                }
            })
            .catch((error) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message:
                            error?.body?.message ||
                            'An unexpected error occurred',
                        variant: 'error',
                        mode: 'sticky',
                        duration: 3000,
                    })
                );
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    /**
     * This function dispatched quotingCarrierSelectionTable when we clicked Set Login button for carrier
     */
    handleSetLoginControl(event) {
        this.openSetLogin = true; // Controller to open loginEntry lwc
        // Determines for which carrier we need to open quotingCredential lwc to Set the login credential
        this.selectedProviderId = event.detail.recordid;
        this.selectedProviderName = event.detail.recordname;
        this.subCodeLabel = this.getSubCodeLabel(event.detail.recordid);
        
        // Set the selectedCarrier object for the c-login-entry component
        const carrierIndex = this.providerData.findIndex(provider => provider.id === event.detail.recordid);
        if (carrierIndex !== -1) {
            const carrier = this.providerData[carrierIndex];
            this.selectedCarrier = {
                carrierCode: carrier.carrierCode,
                carrierName: carrier.carrierName,
                policyTypes: [this.policyType],
                states: [this.quotingState]
            };
        }
    }

    handleSetRequestControl(event) {
        this.openSetRequest = true;
        this.carrierAccountId = event.detail.accountId;
    }

    handleSaveRequest() {
        this.showToast(
            'Success',
            'Request has been successfully created.',
            'success'
        );
        this.loadCarrierAppointmentRequests();
    }

    handleSetLoading() {
        this.openSetRequest = false;
        this.isLoading = true;
        this.loadingMessage = 'Requesting appointment...';
    }

    // Dispatched from quotingCredential lwc when modal is closed
    handleCloseModal() {
        this.openSetLogin = false;
        this.openSetRequest = false;
    }

    // Dispatched from c-login-entry when login is successfully saved
    handleLoginSaved() {
        this.showToast('Success', 'Login credentials saved successfully', 'success');
        this.openSetLogin = false;
        // Reload carrier data to refresh the credential status
        this.loadCarrierData();
    }

    // Handle clicking outside modal to close
    handleModalBackdropClick(event) {
        // Only close if clicking on the backdrop, not the modal content
        if (event.target.classList.contains('slds-backdrop')) {
            this.handleCloseModal();
        }
    }

    // Provides sub code label info. this.subCodeLabel will be filled or null
    getSubCodeLabel(recordid) {
        let index = this.providerData.findIndex((p) => p.id == recordid);
        return this.providerData.at(index).subCodeLabel;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
            })
        );
    }
}