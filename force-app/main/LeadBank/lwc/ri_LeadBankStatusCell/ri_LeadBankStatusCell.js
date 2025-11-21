import { LightningElement, api } from 'lwc';

export default class Ri_LeadBankStatusCell extends LightningElement {
    @api isClaimed;
    @api claimDate;
    
    get formattedClaimDate() {
        if (!this.claimDate) {
            return '';
        }
        try {
            const date = new Date(this.claimDate);
            return date.toLocaleDateString('en-US', {
                year: 'numeric',
                month: 'short',
                day: 'numeric'
            });
        } catch (e) {
            return '';
        }
    }
}

