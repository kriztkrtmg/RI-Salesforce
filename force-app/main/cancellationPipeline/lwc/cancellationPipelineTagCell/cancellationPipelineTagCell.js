import { LightningElement, api } from 'lwc';
import { tagColors } from 'c/cancellationPipelineUtils';
export default class CancellationPipelineTagCell extends LightningElement {
    @api tagValue;

    get style() {
        const color = tagColors?.[this.tagValue] || '#d3d3d3';
        return `min-width:100px; background-color: ${color}; color: white; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block;`;
    }
}


