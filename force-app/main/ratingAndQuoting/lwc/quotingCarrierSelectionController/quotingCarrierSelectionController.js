import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCarrierAppointmentRequests from "@salesforce/apex/RI_RNQ_Controller.getCarrierAppointmentRequests";
import getCarriersListForCredentials from "@salesforce/apex/RI_QuotingCredsController.getCarriersListForCredentials";

const COLUMNS = [
    {
        label: 'Carrier',
        fieldName: 'carrierInfo',
        type: 'carrierInfoType',
        typeAttributes: {
            imageurlvalue: { fieldName: 'carrierLogo'},
            carriernamevalue: {fieldName: 'carrierName'}
        },
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    },
    {
        label: 'Credentials',
        fieldName: 'credentialActions',
        type: 'credentialActionButton',
        typeAttributes: {
            action: { fieldName: 'setlogin'},
            recordid : { fieldName : 'id'},
            recordname : { fieldName : 'carrierName'},
            recordlabel : {fieldName: 'subCodeLabel'}
        },
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    },
    {
        label: 'Accepting NB?',
        fieldName: 'newBusiness',
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    },
    {
        label: 'Commission Structure',
        fieldName: 'commissionInfo',
        type: 'commissionInfoType',
        typeAttributes: {
            richTextContent: { fieldName: 'commissionStatement'}
        },
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    }
    
];

const APPOINTMENT_COLUMN = {
    label: 'Appointment Status',
    fieldName: 'appointmentAction',
    type: 'appointmentActionButton',
    typeAttributes: {
        action: { fieldName: 'setRequest'},
        accountId : { fieldName : 'carrierAccountId'},
        recordStatus : { fieldName : 'appointmentStatus'}
    },
    cellAttributes: {
        style: "background-color: #FFFFFF",
    },
    hideDefaultActions: true
}

export default class QuotingCarrierSelectionController extends LightningElement {
    loginDataSet = false;

    get columns() {
        console.log("We are here in columns section: ", this.hideAppointment);
        let cols = [...COLUMNS];
        // Use custom criteria for showing APPOINTMENT_COLUMN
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
    get providerOptions(){
        return this.providerData;
    }
    set providerOptions(value){
        this.providerData = value.map(provider => ({...provider}));
        if (Array.isArray(this.providerData) && this.providerData.length > 0){
            if(!this.hideAppointment){
                this.loadCarrierAppointmentRequests();
            };
            this.loadCarrierData();
        }
    }

    @api selectedProviders; // selectedCarrierCodes from quotingCarriers lwc

    getSelectedRow(event){
        const selectedRows = event.detail.selectedRows;
        this.dispatchEvent(new CustomEvent('selected', {detail: selectedRows}));
    }

    loadCarrierAppointmentRequests(){
        getCarrierAppointmentRequests({
            carrierAccountIds: this.providerData.map(provider => provider.carrierAccountId),
            policyType: this.policyType,
            quotingState: this.quotingState
        })
        .then(result => {
            // Create a map of carrierAccountId to appointment info for easier lookup
            const appointmentMap = new Map();
            result.forEach(appointment => {
                appointmentMap.set(appointment.carrierAccountId, appointment);
            });

            // Update providerData with appointment information
            this.providerData = this.providerData.map(provider => {
                const appointmentInfo = appointmentMap.get(provider.carrierAccountId);
                if (appointmentInfo) {
                    return {
                        ...provider,
                        appointmentStatus: appointmentInfo.appointmentStatus,
                        setRequest: appointmentInfo.setRequest
                    };
                }
                return provider;
            });
        })
        .catch(error => {
            console.error('Error loading carrier requests:', error);
        });
    }

    /**
     * To summarize, this function is responsible for getting credential information from enigma service.
     * We just reused the existing code since we're planning to discontinue enigma service soon.
     */
    loadCarrierData(){
        this.isLoading = true;
        // Get all the credentials for carriers from enigma service of logged in user
        getCarriersListForCredentials()
        .then(result => {
            if(result){
                let setLoginMap = new Map();
                result.forEach(logindata => {
                    // Filling setLoginMap with information in object type
                    setLoginMap.set(logindata.carriercode, {
                        setLogin: logindata.setlogin,
                        id: logindata.id,
                        subCodeLabel: logindata.subCodeLabel
                    });
                });

                // Since providerData is the validCarriers, we only need credential info for these carriers
                this.providerData.forEach(provider => {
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
            }
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title: "Error",
                message: error?.body?.message || 'An unexpected error occurred',
                variant: "error",
                mode: "sticky",
                duration: 3000
            }));
        }).finally(() => {
            // Now we are okay to show the carrier table, so loading is set to false.
            this.isLoading = false;
        });
        
    }

    /**
     * This function dispatched quotingCarrierSelectionTable when we clicked Set Login button for carrier
     */
    handleSetLoginControl(event){
        this.openSetLogin = true; // Controller to open quotingCredential lwc
        // Determines for which carrier we need to open quotingCredential lwc to Set the login credential
        this.selectedProviderId = event.detail.recordid;
        this.selectedProviderName = event.detail.recordname;
        this.subCodeLabel = this.getSubCodeLabel(event.detail.recordid);
    }

    handleSetRequestControl(event){
        this.openSetRequest = true;
        this.carrierAccountId = event.detail.accountId;
    }

    handleSetLoading(){
        this.openSetRequest = false;
        this.isLoading = true;
        this.loadingMessage = 'Requesting appointment...';
    }

    // Provides sub code label info. this.subCodeLabel will be filled or null
    getSubCodeLabel(recordid){
        let index = this.providerData.findIndex(p=>p.id==recordid);
        return this.providerData.at(index).subCodeLabel;
    }

    // Dispatched from quotingCredential lwc when modal is closed
    handleCloseModal(){
        this.openSetLogin = false;
        this.openSetRequest = false;
        this.isLoading = false;
    }

}