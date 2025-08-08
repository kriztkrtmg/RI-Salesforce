/**
 * @description       : Policy Carrier Link Component
 * @author            : Sumee
 * @group             :
 * @last modified on  : 08-07-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api } from 'lwc';

export default class ri_carrierLink extends LightningElement {
    @api typeAttributes;

    get formattedCarrierPortalUrl() {
        if (!this.typeAttributes.carrierPortalUrl) return '';
        return this.typeAttributes.carrierPortalUrl.startsWith('http') ? this.typeAttributes.carrierPortalUrl : `https://${this.typeAttributes.carrierPortalUrl}`;
    }

    handleCopyClick(event) {
        event.preventDefault();
        event.stopPropagation();
        const policyNumber = this.typeAttributes.policyNumber;
        if (policyNumber) {
            // Copy to clipboard
            navigator.clipboard.writeText(policyNumber).then(() => {
                // Dispatch custom event for toast
                this.dispatchEvent(new CustomEvent('copypolicynumber', {
                    detail: { message: 'Policy number copied!' },
                    bubbles: true,
                    composed: true
                }));
            });
        }
    }
} 