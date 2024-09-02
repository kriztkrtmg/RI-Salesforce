import getCarrierAttributes from '@salesforce/apex/RI_CarrierAttributeController.getCarrierAttributes';
import getAppointmentStatus from '@salesforce/apex/RI_CarrierAttributePicklistHelper.getAppointmentStatus';
import getDiscountPicklistValues from '@salesforce/apex/RI_CarrierAttributePicklistHelper.getDiscountPicklistValues';
import getLobPicklistValues from '@salesforce/apex/RI_CarrierAttributePicklistHelper.getLobPicklistValues';
import getRaterAvailableOptions from '@salesforce/apex/RI_CarrierAttributePicklistHelper.getRaterAvailableOptions';
import getStatePicklistValues from '@salesforce/apex/RI_CarrierAttributePicklistHelper.getStatePicklistValues';
import getSubLobPicklistValues from '@salesforce/apex/RI_CarrierAttributePicklistHelper.getSubLobPicklistValues';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { LightningElement, track } from 'lwc';

export default class CarrierAttributeSearch extends LightningElement {

    @track isLoading = false; 
    @track isLoading = false; 
    @track carrierName = '';
    @track selectedState = 'All';
    @track selectedLob = 'All';
    @track selectedSubLob = 'All';
    @track selectedDiscounts = [];
    @track additionalQualifier = '';
    @track selectedAppointmentStatus = 'All';
    @track selectedRaterAvailable = 'All';

    @track stateOptions = [];
    @track lobOptions = [];
    @track subLobOptions = [];
    @track discountOptions = [];
    @track appointmentStatuses = [];
    @track raterAvailableOptions = [];

    @track pagedData = [];
    @track currentPage = 1;
    @track totalPages = 0;
    @track disablePrevious = true;
    @track disableNext = true;

    @track data = [];
    @track columns = [
        { label: 'Carrier Name', 
            fieldName: 'CarrierUrl', 
            type: 'url', 
            typeAttributes: { 
                label: { fieldName: 'Carrier_Name__c' }, 
                target: '_self' 
            }},
        { label: 'Carrier Name', 
            fieldName: 'CarrierUrl', 
            type: 'url', 
            typeAttributes: { 
                label: { fieldName: 'Carrier_Name__c' }, 
                target: '_self' 
            }},
        { label: 'State', fieldName: 'State__c' },
        { label: 'Line of Business', fieldName: 'Appointed_LOBs__c' },
        { label: 'Sub LOB', fieldName: 'Sub_LOBs__c' },
        // { label: 'Renegade Appointment Status', fieldName: 'Renegade_Appointment__c' },
        { label: 'Discount', fieldName: 'Discounts__c' },
        { label: 'Tags', fieldName: 'Additional_Qualifier__c' },
        { label: 'Apointment Fees', fieldName: 'Fee' },
        { label: 'Rating', fieldName: 'Rating__c' },
        { label: 'Accepting Appointments', fieldName: 'Accepting_Appointments__c', type: 'boolean'}
        // { label: 'Rater Available?', fieldName: 'Rater_Available__c', type: 'boolean' }
        // { label: 'Quoting Portal', fieldName: 'Quoting_Portal_URL__c' }
    ];

    connectedCallback() {
        this.fetchPicklistValues();
        this.handleSearch();
    }

    fetchPicklistValues() {
        // Fetch picklist values for state, lob, and discount (these methods need to be defined in your Apex controller)
        getStatePicklistValues()
            .then(result => {
                this.stateOptions = result.map(state => ({ label: state, value: state }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getLobPicklistValues()
            .then(result => {
                this.lobOptions = result.map(lob => ({ label: lob, value: lob }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getSubLobPicklistValues({ lobValue: this.selectedLob})
            .then(result => {
                this.subLobOptions = result.map(subLob => ({ label: subLob, value: subLob }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getDiscountPicklistValues()
            .then(result => {
                this.discountOptions = result.map(discount => ({ label: discount, value: discount }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getAppointmentStatus()
            .then(result => {
                this.appointmentStatuses = result.map(appointmentStatus => ({ label: appointmentStatus, value: appointmentStatus }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getRaterAvailableOptions()
            .then(result => {
            this.raterAvailableOptions = result.map(raterAvailable => ({ label: raterAvailable, value: raterAvailable }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });
    }

    handleInputChange(event) {
        const field = event.target.dataset.id;
        if (field === 'state') {
            this.selectedLob = 'All';
            this.selectedSubLob = 'All';
            this.selectedDiscounts = [];
            this.additionalQualifier = '';
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
            this.selectedState = event.target.value;
        }
        else if (field === 'lob') {
            this.selectedSubLob = 'All';
            this.selectedDiscounts = [];
            this.additionalQualifier = '';
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
            getSubLobPicklistValues({ lobValue: event.target.value })
                .then(result => {
                    this.subLobOptions = result.map(subLob => ({ label: subLob, value: subLob }));
                    return Promise.resolve();
                })
                .then(this.selectedLob = event.target.value)
                .then(this.handleSearch())
                .catch(error => {
                    this.showErrorToast(error);
                });
        }
        else if (field === 'subLob') {
            this.selectedSubLob = event.target.value;
            this.selectedDiscounts = [];
            this.additionalQualifier = '';
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
        }
        else if (field === 'discount') {
            this.additionalQualifier = '';
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
            this.selectedDiscounts = event.detail.value;
        } else if (field === 'additionalQualifier') {
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
            this.additionalQualifier = event.target.value;
        }
        else if (field === 'appointmentStatus') {
            this.selectedRaterAvailable = 'All';
            this.selectedAppointmentStatus = event.target.value;
        }
        else if (field === 'raterAvailable') {
            this.selectedRaterAvailable = event.target.value;
        }
        
        this.handleSearch();
    }

    handleMultiSelectChange(event) {
        const field = event.target.dataset.id;
    }

    prepareData(data) {
        return data.map(row => {
            return {
                ...row,
                Fee: '$ '+row.Appointment_Fees__c,
                CarrierUrl: `/lightning/r/Account/${row.Carrier__c}/view`
            };
        });
    }

    handleSearch() {
        this.isLoading = true;
        this.isLoading = true;
        getCarrierAttributes(
            { filter:
                {
                    state: this.selectedState,
                    lob: this.selectedLob,
                    subLob: this.selectedSubLob,
                    discounts: this.selectedDiscounts,
                    appointmentStatus: this.selectedAppointmentStatus,
                    additionalQualifier: this.additionalQualifier,
                    raterAvailable: this.selectedRaterAvailable
                }
            })
            .then(result => {
                this.isLoading = false;
                this.data = this.prepareData(result);
                if (this.data.length === 0) {
                    const evt = new ShowToastEvent({
                        title: "No Records Found!",
                        message: 'There are no Carriers matching the selected criteria. Edit the filters to narrow down the search.',        
                        timeout: 8000,
                        variant: "info"
                    });
                    this.dispatchEvent(evt);
                }
                this.isLoading = false;
                this.data = this.prepareData(result);
                if (this.data.length === 0) {
                    const evt = new ShowToastEvent({
                        title: "No Records Found!",
                        message: 'There are no Carriers matching the selected criteria. Edit the filters to narrow down the search.',        
                        timeout: 8000,
                        variant: "info"
                    });
                    this.dispatchEvent(evt);
                }
            })
            .catch(error => {
                this.isLoading = false;
                this.isLoading = false;
                this.showErrorToast(error);
            });
    }

    updatePagedData() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        const end = start + PAGE_SIZE;
        this.pagedData = this.data.slice(start, end);
        this.disablePrevious = this.currentPage === 1;
        this.disableNext = this.currentPage === this.totalPages;
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage -= 1;
            this.updatePagedData();
        }
    }

    handleNext() {
        if (this.currentPage < this.totalPages) {
            this.currentPage += 1;
            this.updatePagedData();
        }
    }

    showErrorToast(error) {
        const evt = new ShowToastEvent({
            title: "Error",
            message: error.body.message,
            variant: "error"
        });
        this.dispatchEvent(evt);
    }

    generateCarrierPortalUrl(row) {
        return row.Carrier__r.Carrier_Portal_URL__c;
    }
}
