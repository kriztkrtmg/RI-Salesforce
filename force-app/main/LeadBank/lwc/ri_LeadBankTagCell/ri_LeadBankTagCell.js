import { LightningElement, api } from 'lwc';

export default class Ri_LeadBankTagCell extends LightningElement {
    @api tagValue;

    // Tag colors mapping
    tagColors = {
        'New': { bg: '#c8f7c5', text: '#218c5a' },
        'Urgent': { bg: '#ffcdd2', text: '#c62828' },
        'Late': { bg: '#ffcdd2', text: '#c62828' },
        'Bundle Lead': { bg: '#e1bee7', text: '#7b1fa2' },
        'High Intent': { bg: '#fff9c4', text: '#f57f17' }
    };

    get tagArray() {
        if (!this.tagValue || (typeof this.tagValue === 'string' && this.tagValue.trim() === '')) {
            return [];
        }
        // Convert to string if needed and split comma-separated tags
        const tagString = String(this.tagValue || '');
        if (tagString.trim() === '') {
            return [];
        }
        // Split comma-separated tags and trim whitespace, then add style
        return tagString.split(',').map(tag => {
            const trimmedTag = tag.trim();
            if (trimmedTag === '') return null;
            const colorObj = this.tagColors[trimmedTag] || { bg: '#d3d3d3', text: '#666666' };
            return {
                label: trimmedTag,
                style: `background-color: ${colorObj.bg}; color: ${colorObj.text}; padding: 0.5rem 1rem; border-radius: 1.25rem; font-weight: bold; text-align: center; display: inline-block; margin-right: 4px; font-size: 12px; border: none;`
            };
        }).filter(tag => tag !== null);
    }
}

