import { LightningElement, api } from 'lwc';
import { tagColors } from 'c/renewalPipelineUtilis';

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

    get style() {
        const color = tagColors?.[this.tagValue] || '#d3d3d3';
        return `min-width:100px; background-color: ${color}; color: white; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block; cursor: pointer;`;
    }

    get tooltipContent() {
        if (!this.tagValue) return [];

        const riskFlags = [
            { field: 'Carrier Related Risk', value: this.carrierRelatedRisk },
            { field: 'Claims Related Risk', value: this.claimsRelatedRisk },
            { field: 'Coverage Related Risk', value: this.coverageRelatedRisk },
            { field: 'Documents Related Risk', value: this.documentsRelatedRisk },
            { field: 'Engagement Related Risk', value: this.engagementRelatedRisk },
            { field: 'Payment Related Risk', value: this.paymentRelatedRisk },
            { field: 'People Related Risk', value: this.peopleRelatedRisk },
            { field: 'Risk Profile Related Risk', value: this.riskProfileRelatedRisk }
        ];

        const activeRiskFlags = riskFlags.filter(flag => flag.value);

        if (activeRiskFlags.length === 0) {
            return [{ label: '', value: 'No risk flags selected' }];
        }

        return activeRiskFlags.map(flag => ({
            label: flag.field,
            value: flag.value
        }));
    }

    handleMouseEnter() {
        this.showTooltip = true;
    }

    handleMouseLeave() {
        this.showTooltip = false;
    }
}
