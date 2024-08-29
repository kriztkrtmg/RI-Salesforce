import { LightningElement, api, wire } from 'lwc';
import { getRelatedListRecords } from 'lightning/uiRelatedListApi';
import getCarrierNames from '@salesforce/apex/RI_ProposedCarrierController.getCarrierNames';

export default class Ri_ProposedCarrierTable extends LightningElement {
    @api recordId;
    
    error;
    cardTitle
    proposedCarriers;

    columns = [
        {
            label: 'Issuing Carrier',
            fieldName: 'CarrierUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'CarrierName'},
                target: '_self' 
            }
        },
        { label: 'Premium', fieldName: 'Premium__c',},
        { label: 'Status', fieldName: 'Status__c' },
        { label: 'Competitive Quote Flag', fieldName: 'Competitive_Quote_Flag__c', type: 'boolean' },
        { label: 'Comments', fieldName: 'Comments__c' }
    ];

    @wire (getRelatedListRecords, {
        parentRecordId : "$recordId",
        relatedListId : "Proposed_Carriers__r",
        fields : [
            "Proposed_Carrier__c.Carrier_Name__c",
            "Proposed_Carrier__c.Premium__c",
            "Proposed_Carrier__c.Status__c",
            "Proposed_Carrier__c.Competitive_Quote_Flag__c",
            "Proposed_Carrier__c.Comments__c"
        ]
    })
    wiredProposedCarriers({error,data}){
        if (data) {
            this.cardTitle = `Proposed (${data.count})`;
            if (data.count === 0) {
                this.proposedCarriers = undefined;
            } else {
                const carrierIds = new Set();
                this.proposedCarriers = data.records.map(record => {
                    const carrierId = record.fields.Carrier_Name__c.value;
                    carrierIds.add(carrierId);
                    return {
                        CarrierUrl: `/lightning/r/${carrierId}/view`,
                        CarrierName: carrierId,
                        Premium__c: record.fields.Premium__c.displayValue,
                        Status__c: record.fields.Status__c.value,
                        Competitive_Quote_Flag__c: record.fields.Competitive_Quote_Flag__c.value,
                        Comments__c: record.fields.Comments__c.value
                    };
                });

                getCarrierNames({ accountIds: Array.from(carrierIds)})
                .then(result => {
                    this.proposedCarriers = this.proposedCarriers.map(eachRecord => {
                        return {
                            ...eachRecord,
                            CarrierName: result[eachRecord.CarrierName]
                        }
                    })
                })
                this.error = undefined;
            }
        } else if (error) {
            this.error = error;
            this.proposedCarriers = undefined;
        }
    }
}

