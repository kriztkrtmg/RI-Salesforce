import { LightningElement, api, wire } from 'lwc';
import { tagColors } from 'c/renewalPipelineUtilis';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';

const FIELD_API_NAMES = [
    'Coverage_Related_Risk__c',
    'Risk_Profile_Related_Risk__c',
    'Carrier_Related_Risk__c',
    'Claims_Related_Risk__c',
    'Documents_Related_Risk__c',
    'Engagement_Related_Risk__c',
    'Payment_Related_Risk__c',
    'People_Related_Risk__c'
];

const SOBJECT_NAME = 'VRNA__Policy__c';
export default class RenewalPipelineTagCell extends LightningElement {
    @api tagValue;
    @api riskCategory;
    @api coverageRelatedRisk;
    @api riskProfileRelatedRisk;
    @api carrierRelatedRisk;
    @api claimsRelatedRisk;
    @api documentsRelatedRisk;
    @api engagementRelatedRisk;
    @api paymentRelatedRisk;
    @api peopleRelatedRisk;
    @api status;
    @api expirationDate;
    showTooltip = false;

    picklistLabelMap = {};

    @wire(getPicklistLabels, { sObjectName: SOBJECT_NAME, fieldApiNames: FIELD_API_NAMES })
    wiredLabels({ error, data }) {
        if (data) {
            this.picklistLabelMap = data;
        }
        // Optionally handle error
    }

    get style() {
        const color = tagColors?.[this.tagValue] || '#d3d3d3';
        return `min-width:100px; background-color: ${color}; color: white; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block; cursor: pointer;`;
    }

    get tooltipContent() {
        if (!this.tagValue) return [];

        const riskFlags = [
            { field: 'Carrier Related Risk', value: this.carrierRelatedRisk, api: 'Carrier_Related_Risk__c' },
            { field: 'Claims Related Risk', value: this.claimsRelatedRisk, api: 'Claims_Related_Risk__c' },
            { field: 'Coverage Related Risk', value: this.coverageRelatedRisk, api: 'Coverage_Related_Risk__c' },
            { field: 'Documents Related Risk', value: this.documentsRelatedRisk, api: 'Documents_Related_Risk__c' },
            { field: 'Engagement Related Risk', value: this.engagementRelatedRisk, api: 'Engagement_Related_Risk__c' },
            { field: 'Payment Related Risk', value: this.paymentRelatedRisk, api: 'Payment_Related_Risk__c' },
            { field: 'People Related Risk', value: this.peopleRelatedRisk, api: 'People_Related_Risk__c' },
            { field: 'Risk Profile Related Risk', value: this.riskProfileRelatedRisk, api: 'Risk_Profile_Related_Risk__c' }
        ];

        const activeRiskFlags = riskFlags.filter(flag => flag.value);

        if (activeRiskFlags.length === 0) {
            return [];
        }

        return activeRiskFlags.map(flag => ({
            label: flag.field,
            value: flag.value
                ? String(flag.value)
                    .split(';')
                    .map(val => (this.picklistLabelMap[flag.api] && this.picklistLabelMap[flag.api][val]) ? this.picklistLabelMap[flag.api][val] : val)
                    .join(', ')
                : ''
        }));
    }

    handleMouseEnter() {
        if (this.tooltipContent.length > 0) {
            this.showTooltip = true;
        }
    }

    handleMouseLeave() {
        this.showTooltip = false;
    }
}
