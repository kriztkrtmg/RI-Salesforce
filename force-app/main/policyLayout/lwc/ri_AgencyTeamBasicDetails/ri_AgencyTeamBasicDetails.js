import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import AGENCY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency__c';
import BRANCH_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import PRIMARY_PRODUCER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__r.Name';
import PRIMARY_PRODUCER_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Primary_Producer__c';
import ACCOUNT_MANAGER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account_Manager__r.Name';
import ACCOUNT_MANAGER_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account_Manager__c';
import CSR_FIELD from '@salesforce/schema/VRNA__Policy__c.Customer_Service_Representative__r.Name';
import CSR_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.Customer_Service_Representative__c';
import HOUSE_CHECK_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__House__c';

export default class RiAgencyTeamBasicDetails extends LightningElement {
    @api recordId;
    emptyValue = '—';

    agency;
    branch;
    department;
    primaryProducer;
    primaryProducerId;
    accountManager;
    accountManagerId;
    csr;
    csrId;
    isHousePolicy;
    
    @wire(getRecord, { recordId: '$recordId', fields: [
        AGENCY_FIELD,
        BRANCH_FIELD,
        DEPARTMENT_FIELD,
        PRIMARY_PRODUCER_FIELD,
        PRIMARY_PRODUCER_ID_FIELD,
        ACCOUNT_MANAGER_FIELD,
        ACCOUNT_MANAGER_ID_FIELD,
        CSR_FIELD,
        CSR_ID_FIELD,
        HOUSE_CHECK_FIELD
    ] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.agency = getFieldValue(data, AGENCY_FIELD);
            this.branch = getFieldValue(data, BRANCH_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
            this.primaryProducer = getFieldValue(data, PRIMARY_PRODUCER_FIELD);
            this.primaryProducerId = getFieldValue(data, PRIMARY_PRODUCER_ID_FIELD);
            this.accountManager = getFieldValue(data, ACCOUNT_MANAGER_FIELD);
            this.accountManagerId = getFieldValue(data, ACCOUNT_MANAGER_ID_FIELD);
            this.csr = getFieldValue(data, CSR_FIELD);
            this.csrId = getFieldValue(data, CSR_ID_FIELD);
            this.isHousePolicy = getFieldValue(data, HOUSE_CHECK_FIELD);
        } else if (error) {
            this.agency = '';
            this.branch = '';
            this.department = '';
            this.primaryProducer = '';
            this.primaryProducerId = '';
            this.accountManager = '';
            this.accountManagerId = '';
            this.csr = '';
            this.csrId = '';
            this.isHousePolicy = false;
        }
    }

    get primaryProducerUrl() {
        return this.primaryProducerId ? `/lightning/r/User/${this.primaryProducerId}/view` : null;
    }

    get accountManagerUrl() {
        return this.accountManagerId ? `/lightning/r/User/${this.accountManagerId}/view` : null;
    }

    get csrUrl() {
        return this.csrId ? `/lightning/r/User/${this.csrId}/view` : null;
    }

    get getDisplayPrimaryProducer() {
        return this.primaryProducer || this.emptyValue;
    }

    get getDisplayAccountManager() {
        return this.accountManager || this.emptyValue;
    }

    get getDisplayCsr() {
        return this.csr || this.emptyValue;
    }

    get getDisplayDepartment() {
        return this.department || this.emptyValue;
    }

    get getDisplayAgency() {
        return this.agency || this.emptyValue;
    }

    get getDisplayBranch() {
        return this.branch || this.emptyValue;
    }
}

