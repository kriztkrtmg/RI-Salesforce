import { LightningElement, api } from 'lwc';

export default class Ri_LeadBankTagCell extends LightningElement {
    @api tagValue;

    // Tag colors mapping
    tagColors = {
        'Won': { bg: '#4caf50', text: '#ffffff' }, // Green
        'Urgent': { bg: '#ffcdd2', text: '#c62828' }, // Red
        'In-Progress': { bg: '#90caf9', text: '#1565c0' }, // Blue
        'Bundle Lead': { bg: '#e1bee7', text: '#7b1fa2' }, // Purple
        'High Intent': { bg: '#fff9c4', text: '#f57f17' }, // Yellow
        'New': { bg: '#c8f7c5', text: '#218c5a' }, // Light Green
        'Late': { bg: '#ffe0b2', text: '#e65100' } // Orange
    };

    get tagArray() {
        if (!this.tagValue || (typeof this.tagValue === 'string' && this.tagValue.trim() === '')) {
            return [];
        }
        
        // Formula field already returns a single tag, so just use it directly
        const tag = String(this.tagValue).trim();
        if (tag === '') {
            return [];
        }
        
        // Get color for the single tag
        const colorObj = this.tagColors[tag] || { bg: '#d3d3d3', text: '#666666' };
        return [{
            label: tag,
            style: `background-color: ${colorObj.bg}; color: ${colorObj.text}; padding: 0.5rem 1rem; border-radius: 1.25rem; font-weight: bold; text-align: center; display: inline-block; margin-right: 4px; font-size: 12px; border: none;`
        }];
    }
}

