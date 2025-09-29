import { LightningElement, api } from 'lwc';
import { filterColors } from 'c/cancellationPipelineUtils';

export default class CancellationPipelineTagCell extends LightningElement {
    @api tagValue;

    get style() {
        if (!this.tagValue) {
            return '';
        }
        const colorConfig = filterColors?.tag?.[this.tagValue] || { bg: '#FFFFFF', text: '#333' };
        return `min-width:100px; background-color: ${colorConfig.bg}; color: ${colorConfig.text}; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block; cursor: pointer;`;
    }
}


