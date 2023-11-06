import { LightningElement, track, wire, api } from 'lwc';
import getAllCarriers from '@salesforce/apex/RI_CarrierLibraryExtractor.getAllCarrier';

const columns = [
    { label: 'State', fieldName: 'State__c', sortable: true },
    { label: 'LOB', fieldName: 'LOB__c', sortable: true },
    { label: 'Carrier', fieldName: 'Carrier__c', sortable: true },
    { label: 'Renegade Appointment', fieldName: 'Renegade_Appointment__c', sortable: true },
    { label: 'Rater Availability', fieldName: 'Rater_Availability__c', sortable: true },
    { label: 'Remarks', fieldName: 'Remarks__c' },
    { label: 'Link', fieldName: 'Link__c', type: 'url' }
];

//@TODO: later query dynamically
const stateOptions = [
    { label: 'All', value: '' },
    { label: 'Alabama', value: 'AL' },
    { label: 'Alaska', value: 'AK' },
    { label: 'Arizona', value: 'AZ' },
    { label: 'Arkansas', value: 'AR' },
    { label: 'California', value: 'CA' },
    { label: 'Colorado', value: 'CO' },
    { label: 'Connecticut', value: 'CT' },
    { label: 'Delaware', value: 'DE' },
    { label: 'Florida', value: 'FL' },
    { label: 'Georgia', value: 'GA' },
    { label: 'Hawaii', value: 'HI' },
    { label: 'Idaho', value: 'ID' },
    { label: 'Illinois', value: 'IL' },
    { label: 'Indiana', value: 'IN' },
    { label: 'Iowa', value: 'IA' },
    { label: 'Kansas', value: 'KS' },
    { label: 'Kentucky', value: 'KY' },
    { label: 'Louisiana', value: 'LA' },
    { label: 'Maine', value: 'ME' },
    { label: 'Maryland', value: 'MD' },
    { label: 'Massachusetts', value: 'MA' },
    { label: 'Michigan', value: 'MI' },
    { label: 'Minnesota', value: 'MN' },
    { label: 'Mississippi', value: 'MS' },
    { label: 'Missouri', value: 'MO' },
    { label: 'Montana', value: 'MT' },
    { label: 'Nebraska', value: 'NE' },
    { label: 'Nevada', value: 'NV' },
    { label: 'New Hampshire', value: 'NH' },
    { label: 'New Jersey', value: 'NJ' },
    { label: 'New Mexico', value: 'NM' },
    { label: 'New York', value: 'NY' },
    { label: 'North Carolina', value: 'NC' },
    { label: 'North Dakota', value: 'ND' },
    { label: 'Ohio', value: 'OH' },
    { label: 'Oklahoma', value: 'OK' },
    { label: 'Oregon', value: 'OR' },
    { label: 'Pennsylvania', value: 'PA' },
    { label: 'Rhode Island', value: 'RI' },
    { label: 'South Carolina', value: 'SC' },
    { label: 'South Dakota', value: 'SD' },
    { label: 'Tennessee', value: 'TN' },
    { label: 'Texas', value: 'TX' },
    { label: 'Utah', value: 'UT' },
    { label: 'Vermont', value: 'VT' },
    { label: 'Virginia', value: 'VA' },
    { label: 'Washington', value: 'WA' },
    { label: 'West Virginia', value: 'WV' },
    { label: 'Wisconsin', value: 'WI' },
    { label: 'Wyoming', value: 'WY' },];

const lobOptions = [
    { label: 'All', value: '' },
    { label: 'Auto', value: 'AUTO' },
    { label: 'Home', value: 'HOME' }];


const availabilityOptions = [
    { label: 'All', value: '' },
    { label: 'Enabled', value: 'Enabled' },
    { label: 'Disabled', value: 'Disabled' },
    { label: 'In Progress', value: 'In Progress' },
    { label: 'No', value: 'No' }
];

export default class CarrierLibraryTable extends LightningElement {
    @track
    states = '';
    @track
    lobs = '';
    @track
    carrierName = '';
    @track
    raterAvailabilities = '';

    @track stateOptions = stateOptions;
    @track lobOptions = lobOptions;
    @track availabilityOptions = availabilityOptions;

    filteredData = [];

    @wire(getAllCarriers, { states: '$states', lobs: '$lobs', carrierName: '$carrierName', raterAvailabilities: '$raterAvailabilities', }) carrierLibraryItems({ data, error }) {
        if (data) {
            this.filteredData = data;
        } else if (error) {
            this.showToast('error', 'error', error.body.message, 'dismissible');
        }
    }
    columns = columns;

    handleStateChange(event) {
        this.states = event.detail.value;
    }
    handleLobChange(event) {
        this.lobs = event.detail.value;
    }
    handleCarrierChange(event) {
        this.carrierName = event.detail.value;
    }
    handleRaterAvailabilityChange(event) {
        this.raterAvailabilities = event.detail.value;
    }

}