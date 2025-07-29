import { LightningElement, api } from 'lwc';

const POLICY_TYPE = {
    "gl": "General Liability",
    "wc": "Worker's Compensation",
    "bop": "Business Owners",
    "eo": "Miscellaneous Professional Liability",
    "cyber": "Commercial Cyber and Privacy Liability"
  };

export default class Ri_BrizaHeader extends LightningElement {
    @api headerData;
    
    get getBusinessName() {
        return this.headerData.BusinessName + ' - (' + POLICY_TYPE[this.headerData.RequestedTypesOfInsurance[0]] + ')';
    }
    get getAddress() {
        const address = this.headerData.Location1Address;
        if (!address) return '';
    
        const {
            street,
            city,
            region,
            postalCode,
            country,
            county
        } = address;
    
        const line1 = [street, city].filter(Boolean).join(', ');
        const line2 = [
            postalCode ? `- ${postalCode}` : '',
            county ? `(${county})` : '',
            region ? `${region}, ` : '',
            country
        ].filter(Boolean).join(' ').replace(/\s+/g, ' ').trim();
    
        return `${line1} ${line2}`.trim();
    }
    
    get accountInitials() {
        const accountName = this.headerData.BusinessName;
        if (!accountName || typeof accountName !== 'string') return '';
        const trimmedName = accountName.trim();
        if (!trimmedName) return '';
        const names = trimmedName.split(' ');
        if (names.length === 1) return names[0][0].toUpperCase();
        return (names[0][0] + names[names.length - 1][0]).toUpperCase();
    }
}