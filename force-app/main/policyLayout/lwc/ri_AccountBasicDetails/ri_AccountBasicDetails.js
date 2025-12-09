import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// Policy field to get Account ID
import POLICY_ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

// Account Information fields
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNT_ID_FIELD from '@salesforce/schema/Account.Id';
import ACCOUNT_RECORD_TYPE_FIELD from '@salesforce/schema/Account.RecordType.Name';
import TIER_FIELD from '@salesforce/schema/Account.Customer_Tier__c';
import EMAIL_FIELD from '@salesforce/schema/Account.VRNA__Email__c';
import PHONE_FIELD from '@salesforce/schema/Account.Phone';
import NAMED_INSURED_FIELD from '@salesforce/schema/Account.VRNA__First_Name__c';
import SHIPPING_STREET_FIELD from '@salesforce/schema/Account.ShippingStreet';
import SHIPPING_CITY_FIELD from '@salesforce/schema/Account.ShippingCity';
import SHIPPING_STATE_CODE_FIELD from '@salesforce/schema/Account.ShippingStateCode';
import SHIPPING_POSTAL_CODE_FIELD from '@salesforce/schema/Account.ShippingPostalCode';
import SHIPPING_COUNTRY_FIELD from '@salesforce/schema/Account.ShippingCountry';
import TYPE_FIELD from '@salesforce/schema/Account.Type';

// Business Information fields
import DBA_FIELD from '@salesforce/schema/Account.VRNA__D_B_A__c';
import DESCRIPTION_FIELD from '@salesforce/schema/VRNA__Policy__c.Detailed_Operation_Descriptions__c';
import NAICS_CODE_REF_FIELD from '@salesforce/schema/Account.Business_NAICS_Code__r.NAICS_Code__c';
import NAICS_DESCRIPTION_FIELD from '@salesforce/schema/Account.Business_NAICS_Code__r.NAICS_Description__c';
import NAICS_INDUSTRY_FIELD from '@salesforce/schema/Account.Business_NAICS_Code__r.Industry_Title__c';
import SIC_FIELD from '@salesforce/schema/Account.Business_NAICS_Code__r.NAICS_SIC__c';

export default class RiAccountBasicDetails extends LightningElement {
    @api recordId; // This is the Policy record ID
    emptyValue = '—';

    accountId; // Account ID from Policy
    // Account Information
    accountName;
    recordTypeName;
    tier;
    type;
    email;
    phone;
    namedInsured;
    shippingStreet;
    shippingCity;
    shippingStateCode;
    shippingPostalCode;
    shippingCountry;

    // Business Information
    dba;
    description;
    naicsCode;
    naicsDescription;
    naicsIndustry;
    sic;
    
    // First wire: Get Account ID from Policy
    @wire(getRecord, { recordId: '$recordId', fields: [POLICY_ACCOUNT_FIELD, DESCRIPTION_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, POLICY_ACCOUNT_FIELD);
            this.description = getFieldValue(data, DESCRIPTION_FIELD);
        } else if (error) {
            this.accountId = null;
        }
    }

    // Second wire: Get Account details using Account ID from Policy
    @wire(getRecord, { recordId: '$accountId', fields: [
        ACCOUNT_NAME_FIELD,
        ACCOUNT_ID_FIELD,
        ACCOUNT_RECORD_TYPE_FIELD,
        TIER_FIELD,
        TYPE_FIELD,
        EMAIL_FIELD,
        PHONE_FIELD,
        NAMED_INSURED_FIELD,
        SHIPPING_STREET_FIELD,
        SHIPPING_CITY_FIELD,
        SHIPPING_STATE_CODE_FIELD,
        SHIPPING_POSTAL_CODE_FIELD,
        SHIPPING_COUNTRY_FIELD,
        DBA_FIELD,
        NAICS_CODE_REF_FIELD,
        NAICS_DESCRIPTION_FIELD,
        NAICS_INDUSTRY_FIELD,
        SIC_FIELD
    ] })
    wiredAccount({ error, data }) {
        if (data) {
            this.accountName = getFieldValue(data, ACCOUNT_NAME_FIELD);
            this.accountId = getFieldValue(data, ACCOUNT_ID_FIELD);
            this.recordTypeName = getFieldValue(data, ACCOUNT_RECORD_TYPE_FIELD);
            this.tier = getFieldValue(data, TIER_FIELD);
            this.type = getFieldValue(data, TYPE_FIELD);
            this.email = getFieldValue(data, EMAIL_FIELD);
            this.phone = getFieldValue(data, PHONE_FIELD);
            this.namedInsured = getFieldValue(data, NAMED_INSURED_FIELD);
            this.shippingStreet = getFieldValue(data, SHIPPING_STREET_FIELD);
            this.shippingCity = getFieldValue(data, SHIPPING_CITY_FIELD);
            this.shippingStateCode = getFieldValue(data, SHIPPING_STATE_CODE_FIELD);
            this.shippingPostalCode = getFieldValue(data, SHIPPING_POSTAL_CODE_FIELD);
            this.shippingCountry = getFieldValue(data, SHIPPING_COUNTRY_FIELD);
            this.dba = getFieldValue(data, DBA_FIELD);
            this.naicsCode = getFieldValue(data, NAICS_CODE_REF_FIELD);
            this.naicsDescription = getFieldValue(data, NAICS_DESCRIPTION_FIELD);
            this.naicsIndustry = getFieldValue(data, NAICS_INDUSTRY_FIELD);
            this.sic = getFieldValue(data, SIC_FIELD);
        } else if (error) {
            // Error handling
            this.accountName = '';
            this.accountId = '';
            this.recordTypeName = '';
            this.tier = '';
            this.email = '';
            this.phone = '';
            this.namedInsured = '';
            this.shippingStreet = '';
            this.shippingCity = '';
            this.shippingStateCode = '';
            this.shippingPostalCode = '';
            this.shippingCountry = '';
            this.dba = '';
            this.description = '';
            this.naicsCode = '';
            this.naicsDescription = '';
            this.naicsIndustry = '';
            this.sic = '';
        }
    }

    get accountUrl() {
        return this.accountId ? `/lightning/r/Account/${this.accountId}/view` : null;
    }

    get getDisplayTier() {
        return this.tier || this.emptyValue;
    }

    get getDisplayAccountName() {
        return this.accountName || this.emptyValue;
    }

    get getDisplayEmail() {
        return this.email || this.emptyValue;
    }

    get getDisplayType() {
        return this.type || this.emptyValue;
    }

    get getDisplayPhone() {
        return this.phone || this.emptyValue;
    }

    get getDisplayNamedInsured() {
        return this.namedInsured || this.emptyValue;
    }

    get getShippingAddress() {
        const parts = [
            this.shippingStreet,
            this.shippingCity,
            this.shippingStateCode ? `${this.shippingStateCode} ${this.shippingPostalCode || ''}`.trim() : this.shippingPostalCode,
            this.shippingCountry
        ].filter(part => part && part.trim());
        return parts.length > 0 ? parts.join(', ') : this.emptyValue;
    }

    get getDisplayDBA() {
        return this.dba || this.emptyValue;
    }

    get getDisplayDescription() {
        return this.description || this.emptyValue;
    }

    get getTruncatedDescription() {
        if (!this.description || this.description === this.emptyValue) {
            return this.emptyValue;
        }
        const descStr = String(this.description);
        if (descStr.length > 30) {
            return descStr.substring(0, 30) + '...';
        }
        return descStr;
    }

    get getDisplayNaicsCode() {
        return this.naicsCode || this.emptyValue;
    }

    get getDisplayNaicsDescription() {
        return this.naicsDescription || this.emptyValue;
    }

    get getDisplayNaicsIndustry() {
        return this.naicsIndustry || this.emptyValue;
    }

    get getDisplaySic() {
        return this.sic || this.emptyValue;
    }

    get isBusinessAccount() {
        return this.recordTypeName && this.recordTypeName.toLowerCase().includes('business');
    }

    get isNotBusinessAccount() {
        return !this.isBusinessAccount;
    }
}
