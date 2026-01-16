import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAvailableCarriers from "@salesforce/apex/RI_FilteredCarrierLibraryController.getAvailableCarriers";
import getCarrierAppointmentRequests from "@salesforce/apex/RI_RNQ_Controller.getCarrierAppointmentRequests";
import getPolicyMarketShare from '@salesforce/apex/RI_RNQ_Controller.getPolicyMarketShare';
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
		}
	},
	{
		label: 'Appointment',
		fieldName: 'appointmentAction',
		type: 'appointmentActionButton',
		typeAttributes: {
			action: { fieldName: 'setRequest'},
			accountId : { fieldName : 'carrierId'},
			recordStatus : { fieldName : 'appointmentStatus'}
		},
		cellAttributes: {
			style: "background-color: #FFFFFF",
		},
		hideDefaultActions: true
	},
	{
		label: "Portal",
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
		label: "Commission",
		fieldName: "commissionStructure",
		type: "commissionInfoType",
		typeAttributes: {
			richTextContent: { fieldName: "commissionStatement" },
			textContent: { fieldName: "commissionPercent" }
		},
		cellAttributes: {
			style: "background-color: #FFFFFF"
		},
		hideDefaultActions: true
	},
	{
        label: 'Policy Share',
        fieldName: 'marketShareName',
        cellAttributes: {
            style: "background-color: #FFFFFF",
        }
    },
	{
		label: "Accepting NB Appetite ?",
		fieldName: "newBusiness",
		cellAttributes: {
			style: "background-color: #FFFFFF"
		}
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

const RATER_AVAILABLE_COLUMNS = {
	label: "Renegade Rater",
	fieldName: "raterAvailable",
	cellAttributes: {
		style: { fieldName: "raterStyle" }
	},
	hideDefaultActions: true,
	fixedWidth: 120
}

export default class Ri_MarketAccessTable extends LightningElement {
	@api recordId;
	@api raterAvailable; // This will be string true or false
	@api showTableByDefault = false;
	@api showEmptyStateMessage = false; // Only show "no carriers" message when true (in Explore Markets modal)
	@track carrierData = [];
	@track showHeaderInfo = false;
	@track showCarriers;
	get columns() {
		let cols = [...COLUMNS];
		if (String(this.raterAvailable).toLowerCase() === "true") {
			cols.push(RATER_AVAILABLE_COLUMNS);
		}
		return cols;
	}

	policyDepartment;
	@track riskState;
	policyType;
	openSetRequest = false;
	isLoading = false;
	@track carrierAccountId;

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
						raterStyle,
						marketShareValue: 0,
						marketShareName: '-',
						commissionPercent: carrier.commissionPercent
					};
				});
				this.checkAndDispatchRaterAvailable();
				if (this.carrierData.length > 0) {
					// Simple sort by commission value
					this.carrierData.sort((a, b) => {
						const valueA = this.parseCommissionValue(a.commissionPercent);
						const valueB = this.parseCommissionValue(b.commissionPercent);
						return valueB - valueA;
					});

					this.loadCarrierAppointmentRequests();
					this.loadPolicyMarketShare();
				}
			})
			.catch((error) => {
				console.error("Error loading carrier attributes : ", error);
			});
	}

	checkAndDispatchRaterAvailable() {
		const totalCount = this.carrierData.length;
		const yesCount = this.carrierData.filter(carrier => carrier.raterAvailable === "Yes").length;
			this.dispatchEvent(new CustomEvent('ratercountfound', {
				detail: { yesCount: yesCount, totalCount: totalCount },
				bubbles: true,
				composed: true
			}));
	}

	parseCommissionValue(commissionStr) {
		const cleaned = (commissionStr || '').replace(/\s+/g, '').replace(/%/g, '');
		const match = cleaned.match(/\d+(\.\d+)?/);
		return match ? parseFloat(match[0]) : 0;
	}

	loadCarrierAppointmentRequests(){
        this.isLoading = true;
        getCarrierAppointmentRequests({
            carrierAccountIds: this.carrierData.map(carrier => carrier.carrierId),
            quotingState: this.riskState
        })
        .then(result => {
            // Create a map of carrierAccountId to appointment info for easier lookup
            const appointmentMap = new Map();
            result.forEach(appointment => {
                appointmentMap.set(appointment.carrierAccountId, appointment);
            });

            // Update carrierData with appointment information
            this.carrierData = this.carrierData.map(carrier => {
                const appointmentInfo = appointmentMap.get(carrier.carrierId);
                if (appointmentInfo) {
                    return {
                        ...carrier,
                        appointmentStatus: appointmentInfo.appointmentStatus,
                        setRequest: appointmentInfo.setRequest
                    };
                }
                return carrier;
            });
            this.showHeaderInfo = this.carrierData && this.carrierData.length > 0;
			if (this.showHeaderInfo) {
				this.showCarriers = this.showTableByDefault;
			}
        })
        .catch(error => {
            console.error('Error loading carrier requests:', error);
        })
        .finally(() => {
            this.isLoading = false;
        });
    }

	loadPolicyMarketShare(){
        getPolicyMarketShare({
                carrierAccountIds: this.carrierData.map(carrier => carrier.carrierId),
                policyType: this.policyType,
                quotingState: this.riskState
        })
        .then(marketShareData => {
            if (Array.isArray(marketShareData) && marketShareData.length > 0){
                // Create a map for quick lookup of market share by Account ID
                const marketShareMap = new Map();
                marketShareData.forEach(shareData => {
                    marketShareMap.set(shareData.Account__c, shareData.Market_Share__c);
                });

                // Update carrierData with market share information only if found in marketShareData
                this.carrierData = this.carrierData.map(carrier => {
                    // Only update the marketShare if it exists in marketShareMap
                    if (marketShareMap.has(carrier.carrierId)) {
                        return {
                            ...carrier,
                            marketShareValue: marketShareMap.get(carrier.carrierId),
                            marketShareName: marketShareMap.get(carrier.carrierId) + ' %'
                        };
                    }
                    // Otherwise, return the carrier object unchanged
                    return carrier;
                });

                // // Sort carrierData by marketShareValue in descending order, then by newBusiness alphabetically
                // this.carrierData.sort((a, b) => {
                //     if (b.marketShareValue !== a.marketShareValue) {
                //         return b.marketShareValue - a.marketShareValue;
                //     }
                //     // If marketShareValue is the same, sort by newBusiness (NB Appetite)
                //     if (a.newBusiness && b.newBusiness) {
                //         return a.newBusiness.localeCompare(b.newBusiness);
                //     }
                //     return 0;
                // });
            }
        })
        .catch(error => {
            console.error('Error getting policy market share.', error);
        });
    }

	handleSetRequestControl(event){
        this.openSetRequest = true;
        this.carrierAccountId = event.detail.accountId;
    }

	handleSaveRequest(){
        this.showToast('Success', 'Request has been successfully created.', 'success');
        this.loadCarrierAppointmentRequests();
    }

	handleSetLoading(){
        this.openSetRequest = false;
        this.isLoading = true;
		this.loadingMessage = 'Requesting appointment...';
    }

	handleCloseModal(){
        this.openSetRequest = false;
    }

	handleToggleIcon() {
		this.showCarriers = !this.showCarriers;
	}

	get showCarriersClass() {
		return this.showCarriers ? "" : "slds-hide";
	}

	get showCarrierContainerClass() {
        return this.carrierData.length > 10 ? "large-container" : "small-container";
    }

	get toggleIconClass() {
		return this.showCarriers ? "utility:up" : "utility:down";
	}

	showToast(title, message, variant){
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

	get showCarrierNotAvailableMessage() {
		const showMessage = String(this.showEmptyStateMessage).toLowerCase() === "true";
		return showMessage && !this.isLoading && Boolean(this.riskState) && this.carrierData.length === 0;
	}
}
