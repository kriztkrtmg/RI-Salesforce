import { LightningElement, api, wire } from "lwc";
import getAppointmentsByAgent from "@salesforce/apex/RI_AppointmentSelector.getAppointmentsByAgent";

export default class Ri_AppointmentTable extends LightningElement {
	@api recordId;

	appointmentsData;
	error;
	cardTitle;

	columns = [
		{
			label: "Appointment",
			fieldName: "AppointmentUrl",
			type: "url",
			typeAttributes: { label: { fieldName: "AppointmentName" }, target: "_self" }
		},
		{ label: "Carrier", fieldName: "CarrierName" },
		{
			label: "Carrier Code",
			fieldName: "CarrierCodeUrl",
			type: "url",
			typeAttributes: { label: { fieldName: "CarrierCodeName" }, target: "_self" }
		},
		{ label: "Carrier Code Type", fieldName: "Carrier_Code_Type__c" },
		{ label: "State", fieldName: "State__c" },
		{ label: "Carrier Appointment Status", fieldName: "Carrier_Appointment_Status__c" }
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
					CarrierName: appointment.Carrier__r.Name,
					CarrierCodeUrl: appointment.Carrier_Code__c
						? `/lightning/r/${appointment.Carrier_Code__c}/view`
						: "",
					CarrierCodeName: appointment.Carrier_Code__c ? appointment.Carrier_Code__r.Name : "",
					Carrier_Code_Type__c: appointment.Carrier_Code_Type__c,
					State__c: appointment.State__c,
					Carrier_Appointment_Status__c: appointment.Carrier_Appointment_Status__c
				}));
			}
			this.error = undefined;
		} else if (error) {
			this.error = error;
			this.appointmentsData = undefined;
		}
	}
}
