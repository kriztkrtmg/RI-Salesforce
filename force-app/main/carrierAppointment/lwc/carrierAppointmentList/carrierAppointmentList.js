import { LightningElement, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getAppointments from "@salesforce/apex/CarrierAppointmentController.getAppointments";
import getStatePicklistValues from "@salesforce/apex/CarrierAppointmentController.getStatePicklistValues";

export default class CarrierAppointmentList extends LightningElement {
	@track appointments = [];
	@track error;
	@track isLoading = false;
	@track sortBy = "CarrierName";
	@track sortDirection = "asc";

	// Filter values
	@track selectedState = "";
	@track selectedCarrier = "";
	@track selectedCarrierCode = "";
	@track selectedAgent = "";
	@track selectedUserRole = "";

	// Options for dropdowns
	@track stateOptions = [];
	@track userRoleOptions = [
		{ label: "All", value: "" },
		{ label: "Producer", value: "Producer" },
		{ label: "Account Manager", value: "Account Manager" }
	];

	// Column definitions
	columns = [
		{
			label: "Carrier Name",
			fieldName: "carrierUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "carrierName" },
				target: "_blank"
			},
			sortable: true
		},
		{
			label: "Agent",
			fieldName: "agentUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "agentName" },
				target: "_blank"
			},
			sortable: true
		},
		{
			label: "State",
			fieldName: "state",
			type: "text",
			sortable: true
		},
		{
			label: "Appointment Status",
			fieldName: "appointmentStatus",
			type: "text",
			sortable: true
		},
		{
			label: "Carrier Code Type",
			fieldName: "carrierCodeType",
			type: "text",
			sortable: true
		},
		{
			label: "Carrier Code",
			fieldName: "carrierCodeUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "carrierCode" },
				target: "_blank"
			},
			sortable: true
		}
	];

	// Wire methods
	@wire(getStatePicklistValues)
	wiredStateOptions({ error, data }) {
		if (data) {
			this.stateOptions = data.map((state) => ({
				label: state,
				value: state
			}));
			this.stateOptions.unshift({ label: "All", value: "" });
		} else if (error) {
			this.handleError(error);
		}
	}

	// Filter change handlers
	handleStateChange(event) {
		this.selectedState = event.detail.value;
		this.loadAppointments();
	}

	handleCarrierChange(event) {
		this.selectedCarrier = event.detail.value;
		this.loadAppointments();
	}

	handleCarrierCodeChange(event) {
		this.selectedCarrierCode = event.detail.value;
		this.loadAppointments();
	}

	handleAgentChange(event) {
		this.selectedAgent = event.detail.value;
		this.loadAppointments();
	}

	handleUserRoleChange(event) {
		this.selectedUserRole = event.detail.value;
		this.loadAppointments();
	}

	// Sort handler
	handleSort(event) {
		const { fieldName, sortDirection } = event.detail;
		this.sortBy = fieldName;
		this.sortDirection = sortDirection;
		this.sortData(fieldName, sortDirection);
	}

	// Data loading and processing
	loadAppointments() {
		this.isLoading = true;
		const filters = {
			state: this.selectedState,
			carrier: this.selectedCarrier,
			carrierCode: this.selectedCarrierCode,
			agent: this.selectedAgent,
			userRole: this.selectedUserRole
		};

		getAppointments({ filter: filters })
			.then((result) => {
				this.appointments = this.processAppointmentData(result);
				this.error = undefined;
			})
			.catch((error) => {
				this.handleError(error);
			})
			.finally(() => {
				this.isLoading = false;
			});
	}

	processAppointmentData(data) {
		return data.map((appointment) => ({
			Id: appointment.Id,
			carrierUrl: appointment.Carrier__c ? `/lightning/r/Account/${appointment.Carrier__c}/view` : "",
			carrierName: appointment.Carrier__r?.Name || "",
			agentUrl: appointment.Agent__c ? `/lightning/r/Account/${appointment.Agent__c}/view` : "",
			agentName: appointment.Agent__r?.Name || "",
			state: appointment.State__c || "",
			appointmentStatus: appointment.Carrier_Appointment_Status__c || "",
			carrierCodeType: appointment.Carrier_Code_Type__c || "",
			carrierCodeUrl: appointment.Carrier_Code__c
				? `/lightning/r/Carrier_Code__c/${appointment.Carrier_Code__c}/view`
				: "",
			carrierCode: appointment.Carrier_Code__r?.Name || ""
		}));
	}

	sortData(fieldName, direction) {
		const cloneData = [...this.appointments];
		cloneData.sort((a, b) => {
			let valueA = a[fieldName];
			let valueB = b[fieldName];

			if (valueA === null) valueA = "";
			if (valueB === null) valueB = "";

			if (typeof valueA === "string") {
				valueA = valueA.toLowerCase();
				valueB = valueB.toLowerCase();
			}

			if (valueA < valueB) {
				return direction === "asc" ? -1 : 1;
			}
			if (valueA > valueB) {
				return direction === "asc" ? 1 : -1;
			}
			return 0;
		});
		this.appointments = cloneData;
	}

	handleError(error) {
		this.error = error;
		this.appointments = [];
		this.dispatchEvent(
			new ShowToastEvent({
				title: "Error loading appointments",
				message: error.body?.message || "An error occurred while loading appointments",
				variant: "error"
			})
		);
	}

	// Lifecycle hooks
	connectedCallback() {
		this.loadAppointments();
	}
}
