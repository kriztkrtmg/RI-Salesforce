import { LightningElement, api, track, wire } from "lwc";
import getAvailableCarriers from "@salesforce/apex/RI_FilteredCarrierLibraryController.getAvailableCarriers";
import { getRecord } from "lightning/uiRecordApi";

const POLICY_FIELDS = [
	"VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c",
	"VRNA__Policy__c.VRNA__Policy_Type__c",
	"VRNA__Policy__c.VRNA__Department__c"
];

const COLUMNS = [
	{
		label: "Carrier",
		fieldName: "carrierName",
		cellAttributes: {
			style: "background-color: #FFFFFF"
		},
		hideDefaultActions: true
	},
	{
		label: "NB Appetite",
		fieldName: "newBusiness",
		cellAttributes: {
			style: "background-color: #FFFFFF"
		},
		hideDefaultActions: true
	},
	{
		label: "Carrier Portal Link",
		fieldName: "carrierPortalUrl",
		type: "carrierPortalUrlType",
		typeAttributes: {
			carrierurlvalue: { fieldName: "carrierUrl" }
		},
		cellAttributes: {
			style: "background-color: #FFFFFF"
		},
		hideDefaultActions: true
	},
	{
		label: "Commission Structure",
		fieldName: "commissionStructure",
		type: "commissionInfoType",
		typeAttributes: {
			richTextContent: { fieldName: "commissionStatement" }
		},
		cellAttributes: {
			style: "background-color: #FFFFFF"
		},
		hideDefaultActions: true
	}
];

const RATER_AVAILABLE_COLUMNS = {
	label: "Rater Available",
	fieldName: "raterAvailable",
	cellAttributes: {
		style: { fieldName: "raterStyle" }
	},
	hideDefaultActions: true
}

export default class Ri_MarketAccessTable extends LightningElement {
	@api recordId;
	@api raterAvailable; // This will be string true or false
	@track carrierData = [];
	@track showHeaderInfo = false;
	@track showCarriers = false;

	get columns() {
		let cols = [...COLUMNS];
		if (String(this.raterAvailable).toLowerCase() === "true") {
			cols.push(RATER_AVAILABLE_COLUMNS);
		}
		return cols;
	}

	policyDepartment;
	riskState;
	policyType;

	@wire(getRecord, { recordId: "$recordId", fields: POLICY_FIELDS })
	wiredPolicyRecord({ error, data }) {
		if (data) {
			this.policyDepartment = data.fields.VRNA__Department__c.value;
			this.riskState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
			this.policyType = data.fields.VRNA__Policy_Type__c.value;
			this.getCarrierAttributes();
		} else if (error) {
			console.error("Error loading policy record : ", error);
		}
	}

	getCarrierAttributes() {
		getAvailableCarriers({
			riskState: this.riskState,
			policyType: this.policyType,
			department: this.policyDepartment,
			raterAvailable: this.raterAvailable
		})
			.then((result) => {
				// Map through results to add cellAttributes dynamically
				this.carrierData = result.map((carrier) => {
					const raterStyle =
						carrier.raterAvailable === "Yes"
							? "background-color: #d4f4dd; color: green;"
							: "background-color: #fddddd; color: red;";
					return {
						...carrier,
						raterStyle
					};
				});
				this.showHeaderInfo = this.carrierData.length > 0;
			})
			.catch((error) => {
				console.error("Error loading carrier attributes : ", error);
			});
	}

	handleToggleIcon() {
		this.showCarriers = !this.showCarriers;
	}

	get showCarriersClass() {
		return this.showCarriers ? "carriers-container" : "slds-hide";
	}

	get toggleIconClass() {
		return this.showCarriers ? "utility:up" : "utility:down";
	}
}
