import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import getRecentMessages from '@salesforce/apex/RI_MessagingController.getRecentMessages';

// Constants for better organization and maintainability
const OBJECT_TYPES = {
	ACCOUNT: "Account",
	POLICY: "VRNA__Policy__c"
};

// Field definitions for wired getRecord calls
const ACCOUNT_FIELDS = {
	NAME: "Account.Name",
	NORMALIZED_PHONE: "Account.Normalized_Phone_Number__c"
};

const POLICY_FIELDS = {
	ACCOUNT_NAME: "VRNA__Policy__c.VRNA__Account__r.Name",
    ACCOUNT_ID: "VRNA__Policy__c.VRNA__Account__c",
	ACCOUNT_NORMALIZED_PHONE: "VRNA__Policy__c.VRNA__Account__r.Normalized_Phone_Number__c"
};

// Define field mappings for wired getRecord
const FIELD_MAPPINGS = {
	ACCOUNT: [ACCOUNT_FIELDS.NAME, ACCOUNT_FIELDS.NORMALIZED_PHONE],
	POLICY: [POLICY_FIELDS.ACCOUNT_NAME, POLICY_FIELDS.ACCOUNT_NORMALIZED_PHONE, POLICY_FIELDS.ACCOUNT_ID]
};

const TRUNCATE_LENGTH = 30;

export default class Ri_Messages extends LightningElement {
    @api recordId;
	@api objectApiName;
    @track messages = [];
    @track relatedRecordId;
    @track accountId;
    @track policyId;
    @track accountName;
    @track contactNumber;
    error;

    /**
	 * Initial component setup
	 */
	connectedCallback() {
		this.initializeComponent();
	}

	/**
	 * Initialize component based on object type
	 */
	initializeComponent() {
        this.isLoading = true;
		Promise.resolve()
			.then(() => {
				switch (this.objectApiName) {
					case OBJECT_TYPES.ACCOUNT:
                        this.accountId = this.recordId;
                        this.relatedRecordId = this.accountId;
						break;
					case OBJECT_TYPES.POLICY:                        this.policyId = this.recordId;
                        this.relatedRecordId = undefined; // Will be set in processPolicyData
						break;
					default:
						this.handleUnsupportedObject();
				}
			})
			.catch((error) => {
				this.handleError(error, "Error initializing component");
			})
			.finally(() => {
				this.isLoading = false;
			});
	}

    get isMessagesLoaded() {
        return this.messages.length > 0;
    }
    
    @wire(getRecord, { recordId: "$accountId", fields: FIELD_MAPPINGS.ACCOUNT })
	wiredAccountRecord(result) {
		this._accountWiredResult = result;
		const { data, error } = result;

		if (data) {
			this.processAccountData(data);
		} else if (error) {
			this.handleError(error, "Error loading account data");
		}
	}

	processAccountData(data) {
		this.accountName = getFieldValue(data, ACCOUNT_FIELDS.NAME) || "Customer";
		this.contactNumber = getFieldValue(data, ACCOUNT_FIELDS.NORMALIZED_PHONE);
        this.relatedRecordId = this.accountId;
	}

	@wire(getRecord, { recordId: "$policyId", fields: FIELD_MAPPINGS.POLICY })
	wiredPolicyRecord(result) {
		this._policyWiredResult = result;
		const { data, error } = result;

		if (data) {
			this.processPolicyData(data);
		} else if (error) {
			this.handleError(error, "Error loading policy data");
		}
	}

	processPolicyData(data) {
		this.accountName = getFieldValue(data, POLICY_FIELDS.ACCOUNT_NAME) || "Customer";
		this.contactNumber = getFieldValue(data, POLICY_FIELDS.ACCOUNT_NORMALIZED_PHONE);
        this.relatedRecordId = getFieldValue(data, POLICY_FIELDS.ACCOUNT_ID);
	}

    @wire(getRecentMessages, { recordId: '$relatedRecordId' })
    wiredMessages({ error, data }) {
        if (data) {
            this.messages = data.map(msg => {
                const isTruncated = msg.Description && msg.Description.length > TRUNCATE_LENGTH;
                return {
                    ...msg,
                    expanded: false,
                    truncatedDescription: isTruncated
                        ? msg.Description.substring(0, TRUNCATE_LENGTH) + '...'
                        : msg.Description,
                    isTruncated,
                    createdDateFormatted: msg.CreatedDate
                        ? new Date(msg.CreatedDate).toLocaleString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric',
                            hour: '2-digit',
                            minute: '2-digit'
                        })
                        : '',
                    formattedSubject: msg.Subject
                        ? msg.Subject.split('(')[0].trim()
                        : '',
                    phoneNumber: msg.Subject && msg.Subject.includes('Phone: ')
                        ? msg.Subject.split('Phone: ')[1].trim()
                        : ''
                };
            });
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.messages = [];
        }
    }

    handleToggleExpand(event) {
        const msgId = event.currentTarget.dataset.id;
        this.messages = this.messages.map(msg =>
            msg.Id === msgId ? { ...msg, expanded: !msg.expanded } : msg
        );
    }

    handleUnsupportedObject() {
        this.error = "Messages are only supported for Account and Policy records.";
    }
} 