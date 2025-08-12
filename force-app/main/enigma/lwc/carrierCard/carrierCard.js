import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CarrierCard extends LightningElement {
    @api logoUrl;
    @api carrierName;
    @api carrierCode;
    @api carrierUrl;
    @api loginSet; // boolean
    @api productTypes;
    @api stateCount; 

    get carrierUrlFormatted() {
        if (!this.carrierUrl) return null;
        return this.carrierUrl.startsWith('http') ? this.carrierUrl : `https://${this.carrierUrl}`;
    }

    get isExternalLinkDisabled() {
        return !this.carrierUrl || this.carrierUrl.trim() === '';
    }

    get externalLinkHref() {
        if (this.isExternalLinkDisabled) {
            return 'javascript:void(0);';
        }
        return this.carrierUrlFormatted;
    }

    handleExternalLinkClick(event) {
        if (this.isExternalLinkDisabled) {
            event.preventDefault();
            event.stopPropagation();
            // Show LWC toast notification
            this.dispatchEvent(new ShowToastEvent({
                title: 'No Website Available',
                message: `${this.carrierName} does not have a website configured.`,
                variant: 'warning'
            }));
        }
    }

    get formattedProductTypes() {
        if (Array.isArray(this.productTypes)) {
            return this.productTypes.join(', ');
        }
        return this.productTypes || '';
    }

    get loginStatusText() {
        return this.loginSet ? 'Login Set' : 'Login Required';
    }
    get loginStatusClass() {
        return this.loginSet ? 'login-set' : 'login-required';
    }
    get buttonLabel() {
        return this.loginSet ? 'Manage Login' : 'Set Login';
    }
    get buttonClass() {
        return this.loginSet ? 'manage-btn' : 'set-btn';
    }

    handleButtonClick() {
        this.dispatchEvent(new CustomEvent('login', { 
            detail: { 
                carrierCode: this.carrierCode,
                loginSet: this.loginSet
            } 
        }));
    }
} 