import { LightningElement, api } from 'lwc';
import { stageColors } from 'c/ri_renewalPipelineUtils';

export default class RI_RenewalPipelineStageCell extends LightningElement {
    @api stageValue;

    get stageStyle() {
        if (!this.stageValue) {
            return '';
        }
        
        const colorConfig = this.getColorConfig();
        return `background-color: ${colorConfig.bg}; color: ${colorConfig.text};`;
    }

    get displayLabel() {
        if (this.stageValue === 'Not Written (Not Sold)' || this.stageValue === 'Flat Cancelled') {
            return 'Lost';
        }
        return this.stageValue || '';
    }

    getColorConfig() {
        if (stageColors[this.stageValue]) {
            return stageColors[this.stageValue];
        }
        // Default fallback for any other status
        return {
            bg: '#98d0dc',
            text: '#423838'
        };
    }
} 