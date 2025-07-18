import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import getRecentMessages from '@salesforce/apex/RI_MessagingController.getRecentMessages';
import sendTwilioSMS from '@salesforce/apex/RI_MessagingController.sendTwilioSMS';
import getContacts from '@salesforce/apex/RI_MessagingController.getContacts';
import getSMSTemplates from '@salesforce/apex/RI_MessagingController.getSMSTemplates';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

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

export default class RiMessages extends LightningElement {
    @api recordId;
    @api showAddMessageOnly = false;
	@api objectApiName;
    @track messages = [];
    @track relatedRecordId;
    @track accountId;
    @track policyId;
    @track accountName;
    @track contactNumber;
    error;

    // SMS Form properties
    @track showSMSForm = false;
    @track isLoading = false;
    
    // Account information for SMS
    @track accountNameForSMS = '';
    @track accountPhoneForSMS = '';
    @track accountIdForSMS = '';
    
    // Contact selection for SMS
    @track contactOptions = [];
    @track selectedContactId = '';
    @track selectedContactPhone = '';
    @track contacts = [];
    
    // Message for SMS
    @track messageBody = '';
    @track messageLength = 0;

    // Form validation
    @track contactError = '';
    @track messageError = '';
    @track wiredMessagesResult;

    // SMS Template properties
    @track smsTemplates = [];
    @track smsTemplateOptions = [];
    @track selectedTemplateId = '';
    @track selectedCategory = '';
    @track categoryOptions = [];
    @track filteredTemplateOptions = [];

    /**
	 * Initial component setup
	 */
	connectedCallback() {
        if (this.showAddMessageOnly) {
            this.showSMSForm = true;
        }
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
					case OBJECT_TYPES.POLICY:
                        this.policyId = this.recordId;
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

    get hasMoreMessages() {
        return this.messages.length > 5;
    }

    // Computed property for send button state
    get isSendDisabled() {
        return !this.selectedContactPhone || !this.messageBody.trim() || this.isLoading;
    }

    // Computed property to check if selected contact has a phone number
    get hasContactPhone() {
        if (!this.selectedContactId) return false;
        const selectedContact = this.contacts.find(contact => contact.Id === this.selectedContactId);
        return selectedContact && (selectedContact.Phone || selectedContact.MobilePhone);
    }

    // Computed property to determine if template combobox should be disabled
    get isTemplateDisabled() {
        return this.selectedCategory === '' && this.categoryOptions.length > 1;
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
    wiredMessages(result) {
        this.isLoading = true;
        this.wiredMessagesResult = result;
        const { data, error } = result;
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
                        : '',
                    linkName: `/lightning/r/${msg.Id}/view`
                };
            });
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.messages = [];
        }
        this.isLoading = false;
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

    // SMS Methods
    /**
     * Toggles the SMS form display
     */
    toggleSMSForm() {
        this.showSMSForm = !this.showSMSForm;
        if (this.showSMSForm) {
            this.loadContacts();
            this.loadSMSTemplates();
        } else {
            this.resetForm();
        }
    }

    /**
     * Loads contacts for the account
     */
    async loadContacts() {
        try {
            this.contacts = await getContacts({ recordId: this.recordId });
            this.contactOptions = this.contacts.map(contact => ({
                label: contact.Name + ' - ' + (contact.Phone || contact.MobilePhone),
                value: contact.Id,
                phone: contact.Phone || contact.MobilePhone
            }));
        } catch (error) {
            console.error('Error loading contacts:', error);
            this.showToast('Error', 'Failed to load contacts', 'error');
        }
    }

    /**
     * Loads SMS templates
     */
    async loadSMSTemplates() {
        try {
            this.smsTemplates = await getSMSTemplates();
            
            // Create all template options
            this.smsTemplateOptions = this.smsTemplates.map(template => ({
                label: template.Name,
                value: template.Id,
                body: template.Body__c,
                category: template.Category__c
            }));
            
            // Create category options (unique categories)
            const categories = [...new Set(this.smsTemplates.map(template => template.Category__c).filter(Boolean))];
            this.categoryOptions = [
                { label: 'All Categories', value: '' },
                ...categories.map(category => ({
                    label: category,
                    value: category
                }))
            ];
            
            // Initially show all templates
            this.filteredTemplateOptions = this.smsTemplateOptions;
            
        } catch (error) {
            console.error('Error loading SMS templates:', error);
            this.showToast('Error', 'Failed to load SMS templates', 'error');
        }
    }

    /**
     * Handles contact selection change
     */
    handleContactChange(event) {
        this.selectedContactId = event.target.value;
        this.selectedContactPhone = '';
        this.contactError = '';
        
        if (this.selectedContactId) {
            const selectedContact = this.contacts.find(contact => contact.Id === this.selectedContactId);
            if (selectedContact) {
                // Prefill phone number if contact has one
                this.selectedContactPhone = selectedContact.Phone || selectedContact.MobilePhone || '';
            }
        }
    }

    /**
     * Handles message text change
     */
    handleMessageChange(event) {
        this.messageBody = event.target.value;
        this.messageLength = this.messageBody.length;
        this.messageError = '';
    }

    /**
     * Handles manual phone number input
     */
    handlePhoneChange(event) {
        this.selectedContactPhone = event.target.value;
        this.contactError = '';
    }

    /**
     * Handles SMS template selection
     */
    handleTemplateChange(event) {
        this.selectedTemplateId = event.target.value;
        this.messageBody = '';
        this.messageLength = 0;
        this.messageError = '';
        
        if (this.selectedTemplateId) {
            const selectedTemplate = this.smsTemplates.find(template => template.Id === this.selectedTemplateId);
            if (selectedTemplate) {
                this.messageBody = selectedTemplate.Body__c || '';
                this.messageLength = this.messageBody.length;
            }
        }
    }

    /**
     * Handles category selection and filters templates
     */
    handleCategoryChange(event) {
        this.selectedCategory = event.target.value;
        this.selectedTemplateId = '';
        this.messageBody = '';
        this.messageLength = 0;
        this.messageError = '';
        
        // Filter templates based on selected category
        if (this.selectedCategory) {
            this.filteredTemplateOptions = this.smsTemplateOptions.filter(template => 
                template.category === this.selectedCategory
            );
        } else {
            // Show all templates when "All Categories" is selected
            this.filteredTemplateOptions = this.smsTemplateOptions;
        }
    }

    /**
     * Shows toast notification
     */
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    /**
     * Validates the SMS form
     */
    validateForm() {
        let isValid = true;
        
        if (!this.selectedContactPhone) {
            this.contactError = 'Please select a contact with a phone number or enter a phone number manually';
            isValid = false;
        }
        
        if (!this.messageBody.trim()) {
            this.messageError = 'Please enter a message';
            isValid = false;
        }
        
        return isValid;
    }

    /**
     * Resets the SMS form
     */
    resetForm() {
        this.selectedContactId = '';
        this.selectedContactPhone = '';
        this.selectedCategory = '';
        this.selectedTemplateId = '';
        this.messageBody = '';
        this.messageLength = 0;
        this.contactError = '';
        this.messageError = '';
        this.filteredTemplateOptions = this.smsTemplateOptions;
    }

    /**
     * Sends the SMS
     */
    async sendTwilioSMS() {
        if (!this.validateForm()) {
            return;
        }

        this.isLoading = true;

        await sendTwilioSMS({
            toNumber: this.selectedContactPhone,
            messageBody: this.messageBody.trim(),
            recordId: this.recordId
        }).then(() => {
            this.showToast('Success', 'SMS sent successfully!', 'success');
            this.toggleSMSForm();
            this.refreshActivities();
        }).catch((error) => {
            console.error('Error sending SMS:', error);
            this.showToast('Error', error.body?.message || 'Failed to send SMS', 'error');
        }).finally(() => {
            refreshApex(this.wiredMessagesResult);
            this.isLoading = false;
        });
    }

    refreshActivities() {
    // Send message to refresh activities timeline
    window.postMessage({
                    source: 'ri_messages',
                    action: 'refreshActivities',
            recordId: this.recordId,
            timestamp: Date.now()
        }, '*');
    }

} 