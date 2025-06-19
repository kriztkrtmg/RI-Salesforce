import { LightningElement, api } from 'lwc';
import { tagColors } from 'c/ri_renewalPipelineUtils';


export default class RI_RenewalPipelineTagCell extends LightningElement {
    @api tagValue;

    get style() {
        if (!this.tagValue) {
            return '';
        }
        const color = tagColors?.[this.tagValue] || '#FFFFFF';
        return `min-width:100px; background-color: ${color}; color: white; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block; cursor: pointer;`;
    }
}
