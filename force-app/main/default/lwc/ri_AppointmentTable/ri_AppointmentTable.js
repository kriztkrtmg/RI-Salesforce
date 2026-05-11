import { LightningElement, api, wire } from "lwc";
import getAppointmentsByAgent from "@salesforce/apex/RI_AppointmentSelector.getAppointmentsByAgent";

export default class Ri_AppointmentTable extends LightningElement {
	@api recordId;

	appointmentsData;
	sortDirection = 'asc';
	sortedBy;

	error;
	cardTitle;

	columns = [
		{
			label: "Appointment",
			fieldName: "AppointmentUrl",
			type: "url",
			typeAttributes: { label: { fieldName: "AppointmentName" }, target: "_self" },
			sortable: true,
			sortFieldName: "AppointmentName"
		},
		{
			label: "Carrier",
			fieldName: "CarrierUrl",
			type: "url",
			typeAttributes: { label: { fieldName: "CarrierName" }, target: "_self" },
			sortable: true,
			sortFieldName: "CarrierName"
		},
		{
			label: "Carrier Code",
			fieldName: "CarrierCodeUrl",
			type: "url",
			typeAttributes: { label: { fieldName: "CarrierCodeName" }, target: "_self" },
			sortable: true,
			sortFieldName: "CarrierCodeName"
		},
		{ label: "Carrier Code Type", fieldName: "Carrier_Code_Type__c", sortable: true },
		{ label: "State", fieldName: "State__c", sortable: true },
		{ label: "Carrier Appointment Status", fieldName: "Carrier_Appointment_Status__c", sortable: true },
		{
			label: "Request",
			fieldName: "RequestUrl",
			type: "url",
			typeAttributes: { label: { fieldName: "RequestName" }, target: "_self" },
			sortable: true,
			sortFieldName: "RequestName"
		}
	];

	@wire(getAppointmentsByAgent, { agentId: "$recordId" })
	wiredAppointments({ error, data }) {
		if (data) {
			this.cardTitle = `Appointments (${data.length})`;
			if (data.length === 0) {
				this.appointmentsData = undefined;
			} else {
				this.appointmentsData = data.map((appointment) => ({
					Id: appointment.Id,
					AppointmentUrl: `/lightning/r/${appointment.Id}/view`,
					AppointmentName: appointment.Name,
					CarrierUrl: appointment.Carrier__c ? `/lightning/r/${appointment.Carrier__c}/view` : "",
					CarrierName: appointment.Carrier__c ? appointment.Carrier__r.Name : "",
					CarrierCodeUrl: appointment.Carrier_Code__c
						? `/lightning/r/${appointment.Carrier_Code__c}/view`
						: "",
					CarrierCodeName: appointment.Carrier_Code__c ? appointment.Carrier_Code__r.Name : "",
					Carrier_Code_Type__c: appointment.Carrier_Code_Type__c,
					State__c: appointment.State__c,
					Carrier_Appointment_Status__c: appointment.Carrier_Appointment_Status__c,
					RequestUrl: appointment.Request__c ? `/lightning/r/${appointment.Request__c}/view` : "",
					RequestName: appointment.Request__c ? appointment.Request__r.Name : ""
				}));
			}
			this.error = undefined;
		} else if (error) {
			this.error = error;
			this.appointmentsData = undefined;
		}
	}

	/**
     * @description Handles sort events from the Lightning Data Table
     * @param {Event} event - The sort event from the data table
     */
    handleSort(event) {
		const { fieldName: sortedByField, sortDirection } = event.detail;
		const cloneData = [...this.appointmentsData];

		// Find the column to get sortFieldName if available
		const column = this.columns.find(col => col.fieldName === sortedByField);
		const actualSortField = column?.sortFieldName || sortedByField;

		cloneData.sort(this.sortBy(actualSortField, sortDirection === 'asc' ? 1 : -1));
		this.appointmentsData = cloneData;
		this.sortDirection = sortDirection;
		this.sortedBy = sortedByField;
	}

	sortBy(field, order, primer) {
		const key = primer
		? function (x) {
			return primer(x[field]);
		}
		: function (x) {
			return x[field];
		};
		// checks if the two rows should switch places
		return function (a, b) {
			const aVal = key(a) ? key(a) : '';
			const bVal = key(b) ? key(b) : '';
			return order * ((aVal > bVal) - (bVal > aVal));
		};
	}
}
