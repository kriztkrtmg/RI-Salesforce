import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';

export default class AccountAORInfo extends NavigationMixin(LightningElement) {
    @api recordId;
    
    @track introductionGuidelines = '';

    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: ['Account.Introduction_Guidelines__c'] 
    })
    wiredRecord({ error, data }) {
        if (data && this.recordId) {
            this.introductionGuidelines = data.fields?.Introduction_Guidelines__c?.value || '';
            this.updateRichTextContent();
        } else if (error) {
            console.error('Error loading record data:', error);
        } else if (!this.recordId) {
            console.error('RecordId is empty');
        }
    }

    getFieldValue(record, fieldName) {
        const fieldPath = fieldName.includes('.') ? fieldName : `Account.${fieldName}`;
        const fieldParts = fieldPath.split('.');
        let value = record;
        
        for (const part of fieldParts) {
            if (value && value.fields && value.fields[part]) {
                value = value.fields[part].value;
            } else {
                return null;
            }
        }
        
        return value;
    }

    get introductionGuidelinesHasData() {
        const hasData = this.introductionGuidelines && this.introductionGuidelines.trim().length > 0;
        return hasData;
    }

    connectedCallback() {
    }

    renderedCallback() {
        setTimeout(() => {
            this.updateRichTextContent();
        }, 0);
    }

    updateRichTextContent() {
        try {
            const introSpan = this.template.querySelector('span[data-id="intro-content"]');
            if (introSpan) {
                if (this.introductionGuidelinesHasData) {
                    const plainText = this.sanitizeHTML(this.introductionGuidelines);
                    introSpan.textContent = plainText;
                } else {
                    introSpan.textContent = '';
                }
            }
        } catch (error) {
            console.error('Error updating rich text content:', error);
        }
    }

    sanitizeHTML(htmlString) {
        if (!htmlString) return '';
        const tempDiv = document.createElement('div');
        tempDiv.innerHTML = htmlString;
        let plainText = tempDiv.textContent || tempDiv.innerText || '';
        plainText = plainText
            .replace(/\s+/g, ' ')
            .trim();
        
        return plainText;
    }

}
