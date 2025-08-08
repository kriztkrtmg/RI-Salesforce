import { LightningElement, api } from 'lwc';
import { statusColors } from 'c/cancellationPipelineUtils';

export default class CancellationPipelineStatusCell extends LightningElement {
    @api statusValue;

    get statusStyle() {
        if (!this.statusValue) {
            return '';
        }
        
        const colorConfig = this.getColorConfig();
        return `background-color: ${colorConfig.bg}; color: ${colorConfig.text};`;
    }

    get displayLabel() {
        // if (this.statusValue === 'Not Written (Not Sold)' || this.statusValue === 'Flat Cancelled') {
        //     return 'Lost';
        // }
        return this.statusValue || '';
    }

    getColorConfig() {
        if (statusColors[this.statusValue]) {
            return statusColors[this.statusValue];
        }
        // Default fallback for any other status
        return {
            bg: '#98d0dc',
            text: '#423838'
        };
    }
} 