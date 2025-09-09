import { LightningElement, api, wire } from "lwc";
import { getRelatedListRecords } from "lightning/uiRelatedListApi";

export default class Ri_ProposedCarrierTable extends LightningElement {
	@api recordId;

	error;
	cardTitle;
	proposedCarriers;

	columns = [
		{
			label: "Issuing Carrier",
			fieldName: "CarrierUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "CarrierName" },
				target: "_self"
			}
		},
        { label: "Billing Company",
            fieldName: "BillingCompanyUrl",
            type: "url",
            typeAttributes: {
                label: { fieldName: "BillingCompanyName" },
                target: "_self"
        } },
		{ label: "Premium", fieldName: "Premium__c" },
		{ label: "Status", fieldName: "Status__c" },
		{ label: "Recommended?", fieldName: "Competitive_Quote_Flag__c", type: "boolean" },
		{ label: "Comments", fieldName: "Comments__c" }
	];

    @wire (getRelatedListRecords, {
        parentRecordId : "$recordId",
        relatedListId : "Proposed_Carriers__r",
        fields : [
            "Proposed_Carrier__c.Carrier_Name__c",
            "Proposed_Carrier__c.Premium__c",
            "Proposed_Carrier__c.Billing_Company__c",
            "Proposed_Carrier__c.Status__c",
            "Proposed_Carrier__c.Competitive_Quote_Flag__c",
            "Proposed_Carrier__c.Comments__c",
            "Proposed_Carrier__c.Carrier_Name__r.Name",
            "Proposed_Carrier__c.Billing_Company__r.Name"
        ]
    })
    wiredProposedCarriers({error,data}){
        if (data) {
            this.cardTitle = `Proposal (${data.count})`;
            if (data.count === 0) {
                this.proposedCarriers = undefined;
            } else {
                this.proposedCarriers = data.records.map(record => {
                    return {
                        CarrierUrl: record.fields.Carrier_Name__c.value ? `/lightning/r/${record.fields.Carrier_Name__c.value}/view` : null,
                        CarrierName: record.fields.Carrier_Name__r.displayValue,
                        BillingCompanyUrl: record.fields.Billing_Company__c.value ? `/lightning/r/${record.fields.Billing_Company__c.value}/view` : null,
                        BillingCompanyName: record.fields.Billing_Company__r.displayValue,
                        Premium__c: record.fields.Premium__c.displayValue,
                        Status__c: record.fields.Status__c.value,
                        Competitive_Quote_Flag__c: record.fields.Competitive_Quote_Flag__c.value,
                        Comments__c: record.fields.Comments__c.value
                    };
                });
                this.error = undefined;
            }
        } else if (error) {
            this.error = error;
            this.proposedCarriers = undefined;
        }
    }
}
