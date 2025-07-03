import { LightningElement, api } from 'lwc';
import { statusColors } from 'c/ri_PolicyPipelineUtils';
export default class Ri_PolicyPipelineStatusCell extends LightningElement {
    @api statusValue;

    get style() {
        const colorObj = statusColors?.[this.statusValue] || { bg: '#d3d3d3', text: '#666666' };
        return `min-width:100px; background-color: ${colorObj.bg}; color: ${colorObj.text}; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block;`;
    }
}
