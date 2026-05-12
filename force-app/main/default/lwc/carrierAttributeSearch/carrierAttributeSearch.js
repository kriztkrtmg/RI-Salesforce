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
    @track sortDirection = 'asc'; // Initialize sort direction
    @track sortBy; // Initialize sort by field
    @track department = 'All';

    @track data = [];

    departmentOptions = [
        { label: 'All', value: 'All' },
        { label: 'Personal', value: 'Personal' },
        { label: 'Commercial', value: 'Commercial' },
        { label: 'Life', value: 'Life' },
        { label: 'Trucking', value: 'Trucking' }
    ];

    @track columns = [
        { label: 'Carrier/MGA', 
            fieldName: 'CarrierUrl', 
            type: 'url', 
            typeAttributes: { 
                label: { fieldName: 'Carrier_Name__c' }, 
                target: '_self' 
            },
            sortable: true,
            sortFieldName: 'Carrier_Name__c'},
        { label: 'State', fieldName: 'State__c', sortable: true },
        { label: 'Line of Business/Product', fieldName: 'Appointed_LOBs__c', sortable: true },
        // { label: 'Sub LOB', fieldName: 'Sub_LOBs__c', sortable: true },
        // { label: 'Renegade Appointment Status', fieldName: 'Renegade_Appointment__c' },
        // { label: 'Discount', fieldName: 'Discounts__c', sortable: true },
        { label: 'New Business', fieldName: 'Rating__c', sortable: true },
        { label: 'Commission', fieldName: 'CommissionPercent', sortable: true },
        { label: 'Accepting Appointments ?', fieldName: 'Accepting_Appointment__c' , sortable: true},
        {
            label: 'Promotions',
            fieldName: 'promotionContent',
            type: 'promotionInfoType',
            typeAttributes: {
                promotionContent: { fieldName: 'promotions' },
            }
        },
        // { label: 'Appoint Fee', fieldName: 'Fee', sortable: true },
        { label: 'Tags', fieldName: 'Additional_Qualifier__c', sortable: true },        
        { label: 'SF Rater', fieldName: 'RaterCheck', sortable: true, 
            cellAttributes: { 
                class: { fieldName: 'raterColorClass' }
            }
        }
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
            this.department = 'All';
            this.selectedState = event.target.value;
        }
        else if (field === 'lob') {
            this.selectedSubLob = 'All';
            this.selectedDiscounts = [];
            this.additionalQualifier = '';
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
            this.department = 'All';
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
        else if (field === 'department') {
            this.selectedAppointmentStatus = 'All';
            this.selectedRaterAvailable = 'All';
            this.department = event.target.value;
        }
        
        this.handleSearch();
    }

    // handleMultiSelectChange(event) {
    //     const field = event.target.dataset.id;
    // }

    prepareData(data) {
        return data.map(row => {
            return {
                ...row,
                Fee: (row.Appointment_Fees__c === undefined) ? 'N/A' : 
                ('$ ' + row.Appointment_Fees__c),
                RaterCheck: row.Rater_Available__c ? 'Yes' : 'No',
                raterColorClass: row.Rater_Available__c ? 
                    'slds-text-color_success' : 'slds-text-color_error',
                CarrierUrl: `/lightning/r/Account/${row.Carrier__c}/view`,
                CommissionPercent: row.Commission_Percent__c ? row.Commission_Percent__c : null,
                promotions: row.Promotions__c ? row.Promotions__c : null
            };
        });
    }

    handleSearch() {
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
                    raterAvailable: this.selectedRaterAvailable,
                    department: this.department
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

    // updatePagedData() {
    //     const start = (this.currentPage - 1) * PAGE_SIZE;
    //     const end = start + PAGE_SIZE;
    //     this.pagedData = this.data.slice(start, end);
    //     this.disablePrevious = this.currentPage === 1;
    //     this.disableNext = this.currentPage === this.totalPages;
    // }

    // handlePrevious() {
    //     if (this.currentPage > 1) {
    //         this.currentPage -= 1;
    //         this.updatePagedData();
    //     }
    // }

    // handleNext() {
    //     if (this.currentPage < this.totalPages) {
    //         this.currentPage += 1;
    //         this.updatePagedData();
    //     }
    // }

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

    handleSort(event) {
        // Get the field to sort by - either the sortFieldName if provided, or the fieldName
        const fieldName = event.detail.fieldName;
        const columnDef = this.columns.find(column => column.fieldName === fieldName);
        
        // Use sortFieldName if provided, otherwise use fieldName
        this.sortBy = columnDef.sortFieldName || fieldName;
        
        // If clicking the same column, toggle the direction
        if (this.lastSortBy === this.sortBy) {
            this.sortDirection = this.sortDirection === 'asc' ? 'desc' : 'asc';
        } else {
            // New column clicked, start with ascending
            this.sortDirection = 'asc';
        }
        
        this.lastSortBy = this.sortBy;
        this.sortData();
    }

    sortData() {
        const cloneData = [...this.data];
        cloneData.sort((a, b) => {
            if (this.sortBy === 'Fee') {
                const aValue = a[this.sortBy] === undefined || a[this.sortBy] === null ? -1 : parseFloat(a[this.sortBy].replaceAll('$', ''));
                const bValue = b[this.sortBy] === undefined || b[this.sortBy] === null ? -1 : parseFloat(b[this.sortBy].replaceAll('$', ''));
                
                const isAsc = this.sortDirection === 'asc';
                if (aValue > bValue) {
                    return isAsc ? 1 : -1;
                }
                if (aValue < bValue) {
                    return isAsc ? -1 : 1;
                }
                return 0;  // values are equal
            } 
            else {                
                const aValue = this.getSortValue(a[this.sortBy]);
                const bValue = this.getSortValue(b[this.sortBy]);
                
                const isAsc = this.sortDirection === 'asc';
                if (aValue > bValue) {
                    return isAsc ? 1 : -1;
                }
                if (aValue < bValue) {
                    return isAsc ? -1 : 1;
                }
                return 0;  // values are equal
            }
            });
        this.data = cloneData;
    }

    getSortValue(value) {
        // Handle different types of values for sorting
        if (value === null || value === undefined) return '';
        if (value instanceof Date) return value.getTime();
        return value.toString().toLowerCase();
    }
}
