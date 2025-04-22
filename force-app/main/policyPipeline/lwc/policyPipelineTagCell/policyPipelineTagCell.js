import { LightningElement, api } from 'lwc';

const colors = {
    'Fresh': '#3BB159',
    'Cross-sell': '#9747FF',
    'Follow-up': '#FFCC00',
    'Late': '#FF3B30',
    'Win Back': '#30A2FF',
};

export default class PolicyPipelineTagCell extends LightningElement {
    @api tagValue;

    get style() {
        const color = colors[this.tagValue] || '#d3d3d3';
        return `background-color: ${color}; color: white; padding: 4px 12px; border-radius: 6px; font-weight: bold; text-align: center; display: inline-block;`;
    }
}
