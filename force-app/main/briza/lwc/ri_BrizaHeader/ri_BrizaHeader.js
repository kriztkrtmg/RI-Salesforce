import { LightningElement, api, track } from 'lwc';
import getSlugToPolicyTypeMap from '@salesforce/apex/Ri_BrizaController.getSlugToPolicyTypeMap';
export default class Ri_BrizaHeader extends LightningElement {
    @api headerData;
    @track POLICY_TYPE;

    connectedCallback() {
        this.getPolicyMap();
    }

    async getPolicyMap() {
        try {
            this.POLICY_TYPE = await getSlugToPolicyTypeMap();
        } catch (error) {
            console.error('Error fetching slug to policy type map:', error);
        }
    }

    get getBusinessName() {
        if (!this.headerData?.BusinessName) return '';
        if (!this.POLICY_TYPE || Object.keys(this.POLICY_TYPE).length === 0) {
            return this.headerData.BusinessName;
        }
        const policyType = this.POLICY_TYPE[this.headerData.RequestedTypesOfInsurance?.[0]];
        return this.headerData.BusinessName + (policyType ? ` - (${policyType})` : '');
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