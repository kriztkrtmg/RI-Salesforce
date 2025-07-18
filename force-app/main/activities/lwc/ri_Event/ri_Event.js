import { LightningElement, api, wire, track } from 'lwc';
import createEvent from '@salesforce/apex/RI_EventController.createEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';

const MASTER_RECORD_TYPE_ID = '012000000000000AAA';

export default class RiEvent extends LightningElement {
    @api recordId;
    @api showAddEventOnly = false;
    @track showForm = false;
    @track eventData = {
        Subject: '',
        StartDateTime: '',
        EndDateTime: '',
        Location: '',
        Description: '',
        WhatId: '',
        Type: '',
        ShowAs: 'Busy'
    };
    @track isLoading = false;
    @track error;

    // Track picklist options
    @track typeOptions = [];
    @track showAsOptions = [];

    connectedCallback() {
        if (this.recordId) {
            this.eventData.WhatId = this.recordId;
        }
        if (this.showAddEventOnly) {
            this.showForm = true;
        }
    }

    // Wire services for picklists using master record type ID
    @wire(getPicklistValues, { recordTypeId: MASTER_RECORD_TYPE_ID, fieldApiName: 'Event.Type' })
    wiredTypePicklistValues({ error, data }) {
        if (data) {
            this.typeOptions = data.values;
        } else if (error) {
            console.error('Error fetching type picklist values', error);
            // Fallback options if wire service fails
            this.typeOptions = [
                { label: 'Meeting', value: 'Meeting' },
                { label: 'Call', value: 'Call' },
                { label: 'Email', value: 'Email' },
                { label: 'Lunch', value: 'Lunch' },
                { label: 'Other', value: 'Other' }
            ];
        }
    }

    @wire(getPicklistValues, { recordTypeId: MASTER_RECORD_TYPE_ID, fieldApiName: 'Event.ShowAs' })
    wiredShowAsPicklistValues({ error, data }) {
        if (data) {
            this.showAsOptions = data.values;
        } else if (error) {
            console.error('Error fetching show as picklist values', error);
            // Fallback options if wire service fails
            this.showAsOptions = [
                { label: 'Busy', value: 'Busy' },
                { label: 'Free', value: 'Free' },
                { label: 'Out of Office', value: 'Out of Office' },
                { label: 'Working Elsewhere', value: 'Working Elsewhere' }
            ];
        }
    }

    @api
    showEventForm() {
        this.showForm = true;
        // Ensure picklists are initialized
        if (this.typeOptions.length === 0) {
            this.typeOptions = [
                { label: 'Meeting', value: 'Meeting' },
                { label: 'Call', value: 'Call' },
                { label: 'Email', value: 'Email' },
                { label: 'Lunch', value: 'Lunch' },
                { label: 'Other', value: 'Other' }
            ];
        }
        if (this.showAsOptions.length === 0) {
            this.showAsOptions = [
                { label: 'Busy', value: 'Busy' },
                { label: 'Free', value: 'Free' },
                { label: 'Out of Office', value: 'Out of Office' },
                { label: 'Working Elsewhere', value: 'Working Elsewhere' }
            ];
        }
    }

    @api
    hideEventForm() {
        this.showForm = false;
        this.resetForm();
    }

    handleInputChange(event) {
        const { name, value } = event.target;
        
        // Handle record picker for AssignedTo
        if (name === 'AssignedTo' && event.detail && event.detail.recordId) {
            this.eventData[name] = event.detail.recordId;
        } else {
            this.eventData[name] = value;
        }
    }

    handleSubmit() {
        this.isLoading = true;
        this.error = null;

        createEvent({ eventData: this.eventData })
            .then(() => {
                this.dispatchEvent(new CustomEvent('eventsuccess', {
                    detail: { recordId: this.recordId }
                }));
                this.hideEventForm();
            })
            .catch(error => {
                this.error = error.body?.message || 'An error occurred while creating the event.';
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleCancel() {
        this.hideEventForm();
    }

    resetForm() {
        this.eventData = {
            Subject: '',
            StartDateTime: '',
            EndDateTime: '',
            Location: '',
            Description: '',
            WhatId: this.recordId || '',
            Type: '',
            ShowAs: 'Busy'
        };
        this.error = null;
    }
} 