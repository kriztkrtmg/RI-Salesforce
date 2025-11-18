import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValues, getObjectInfo} from 'lightning/uiObjectInfoApi';
import { refreshApex } from '@salesforce/apex';
import getAccountOfferings from '@salesforce/apex/RI_ProductOfferingsController.getProductOfferings';
import upsertAccountOfferings from '@salesforce/apex/RI_ProductOfferingsController.upsertProductOffering';
import deleteAccountOfferings from '@salesforce/apex/RI_ProductOfferingsController.deleteProductOffering';
import getPoliciesForAccount from '@salesforce/apex/RI_ProductOfferingsController.getPoliciesForAccount';
import POLICY_TYPE_C from "@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c";
import POLICY_OBJECT from "@salesforce/schema/VRNA__Policy__c";
import LightningConfirm from 'lightning/confirm';
import { getRecord } from "lightning/uiRecordApi";

export default class Ri_ShowProductOfferings extends LightningElement {
    @api recordId;
    @track opportunities = [];
    @track error;
    @track isModalOpen = false;
    @track currentOpportunity = {};
    @track policyOptions = [];
    @track policyTypeOptions = [];
    @track plPicklistLoaded = false;
    @track clPicklistLoaded = false;
    @track plPicklistValues = [];
    @track clPicklistValues = [];
    @track selectedDepartment = '';
    @track currentPolicyId;
    @track masterAccount;
    @track masterPolicy;
    wiredOpportunitiesResult;
    @track clPolicyRecord = '';
    @track plPolicyRecord = '';
    @track isCurrentlyInsured = '';
    @track infoValue = false;
    @track Current_Carrier__c = null;
    @track selectedCarrierAccountId = ''
    @track sourceType = '';
    @track isLoading = false;
    @track modalError = ''; // For showing modal errors
    @track modalSuccess = ''; // For showing modal success messages
    housePolicy = false;
    activeAMPolicy = false;
    activeProducerAccount = false;
    activeAMAccount = false;
    activeProducerPolicy = false;

    @wire(getRecord, {
        recordId: '$recordId',
        fields: [
            "Account.VRNA__Account_Manager__c",  
            "Account.VRNA__Primary_Producer__c",
            "Account.Record_Type_Initial__c"
        ],
        optionalFields: [
            "Account.VRNA__Account_Manager__r.IsActive", 
            "Account.VRNA__Primary_Producer__r.IsActive" 
        ]
    })
    wiredAccount({ error, data }) {
        if (data) {
            this.activeAMAccount = data.fields.VRNA__Account_Manager__r?.value?.fields?.IsActive?.value?? false;
            this.activeProducerAccount = data.fields.VRNA__Primary_Producer__r?.value?.fields?.IsActive?.value?? false;
            
            // Get Department from Account Record_Type_Initial__c field if recordId is an Account
            let recordTypeInitial = data.fields.Record_Type_Initial__c?.value;
            
            // Fallback to recordTypeInfo if Record_Type_Initial__c is not available
            if (!recordTypeInitial && data.recordTypeInfo && data.recordTypeInfo.developerName) {
                const recordTypeName = data.recordTypeInfo.developerName;
                if (recordTypeName && recordTypeName.startsWith('Individual_Account_')) {
                    recordTypeInitial = 'Individual';
                } else if (recordTypeName && recordTypeName.startsWith('Business_Account_')) {
                    recordTypeInitial = 'Business';
                }
            }
            
            // Set Department based on Account record type
            if (recordTypeInitial === 'Individual') {
                this.selectedDepartment = 'Personal';
            } else if (recordTypeInitial === 'Business') {
                this.selectedDepartment = 'Commercial';
            } else {
                // If we can't determine, leave it empty (will show empty picklist)
                this.selectedDepartment = '';
            }
            
            // Always update policy type options when Department changes
            this.updatePolicyTypeOptions();

        } else if (error) {
            console.log('error here ' + error.body.message);
        }
    }
    @wire(getRecord, {
        recordId: '$recordId',
        fields: '$policyFields',
        optionalFields: '$policyOptionalFields'
    })
    wiredPolicy({ error, data }) {
        if (data) {
            this.housePolicy = data.fields.VRNA__House__c?.value;
            this.activeAMPolicy = data.fields.VRNA__Account_Manager__r?.value?.fields?.IsActive?.value ?? false;
            this.activeProducerPolicy = data.fields.VRNA__Primary_Producer__r?.value?.fields?.IsActive?.value ?? false;
            
            // Get Department from Policy if recordId is a Policy
            if (data.fields.VRNA__Department__c?.value) {
                this.selectedDepartment = data.fields.VRNA__Department__c.value;
                this.updatePolicyTypeOptions();
            }

        } else if (error) {
            console.log('error here ' + error.body.message);
        }
    }
     
    // Getting record types for PL Prospective and CL Prospective
    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT }) wireAccountData(objectInfo,error){
        if(objectInfo){            
            let recordTypeInfo = objectInfo?.data?.recordTypeInfos;
            if(recordTypeInfo){
                this.clPolicyRecord = Object.keys(recordTypeInfo).find(rtype=>(recordTypeInfo[rtype].name === 'Prospective CL'));   
                this.plPolicyRecord = Object.keys(recordTypeInfo).find(rtype=>(recordTypeInfo[rtype].name === 'Prospective PL'));  
            }
        } else if (error) {
            this.error = error;
        }
    }

    // Getting PL Policy Types
    @wire(getPicklistValues, { recordTypeId: '$plPolicyRecord', fieldApiName: POLICY_TYPE_C })
    wiredPLPicklistValues({ error, data }) {
        if (data) {
            this.plPicklistValues = data.values;
            this.plPicklistLoaded = true;
            this.updatePolicyTypeOptions();
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.plPicklistValues = [];
            this.plPicklistLoaded = true;
            this.updatePolicyTypeOptions();
        }
    }

    // Getting CL Policy Types
    @wire(getPicklistValues, { recordTypeId: '$clPolicyRecord', fieldApiName: POLICY_TYPE_C })
    wiredCLPicklistValues({ error, data }) {
        if (data) {
            this.clPicklistValues = data.values;
            this.clPicklistLoaded = true;
            this.updatePolicyTypeOptions();
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.clPicklistValues = [];
            this.clPicklistLoaded = true;
            this.updatePolicyTypeOptions();
        }
    }

    @wire(getAccountOfferings, { recordId: '$recordId' })
    wiredOpportunities(result) {
        this.wiredOpportunitiesResult = result;
        if (result.data) {
            this.opportunities = this.prepareData(result.data);
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.opportunities = undefined;
        }
    }

    @wire(getPoliciesForAccount, { recordId: '$recordId' })
    wiredPolicies({ error, data }) {
        if (data) {
            this.policyOptions = data.map(policy => ({
                label: `${policy.Name}`,
                value: policy.Id,
                department: policy.VRNA__Department__c
            }));
            if (data[0])
                this.masterAccount = data[0].VRNA__Account__c;
        } else if (error) {
            console.error('Error fetching policies:', error);
        }
    }

    get modalTitle() {
        if (this.modalSuccess && this.modalSuccess.includes('deleted')) {
            return 'Delete Confirmation';
        } else if (this.modalError && this.modalError.includes('deleting')) {
            return 'Delete Error';
        } else {
            return this.currentOpportunity.Id ? 'Edit Cross-Sell Opportunity' : 'New Cross-Sell Opportunity';
        }
    }

    get isDeleteMessage() {
        return (this.modalSuccess && this.modalSuccess.includes('deleted')) || 
               (this.modalError && this.modalError.includes('deleting'));
    }

    get interestLevelOptions() {
        return [
            { label: 'Yes', value: 'Yes' },
            { label: 'Maybe', value: 'Maybe' },
            { label: 'No', value: 'No' }
        ];
    }

    get hasOpportunities() {
        return this.opportunities && (this.opportunities? this.opportunities.length > 0: false);
    }

    get policyFields() {
        // Only return Policy fields if recordId is a Policy (not starting with '001')
        if (this.recordId && !this.recordId.startsWith('001')) {
            return [
                "VRNA__Policy__c.VRNA__Account_Manager__c",  
                "VRNA__Policy__c.VRNA__Primary_Producer__c",
                "VRNA__Policy__c.VRNA__House__c",
                "VRNA__Policy__c.VRNA__Department__c",
            ];
        }
        return [];
    }

    get policyOptionalFields() {
        // Only return Policy optional fields if recordId is a Policy (not starting with '001')
        if (this.recordId && !this.recordId.startsWith('001')) {
            return [
                "VRNA__Policy__c.VRNA__Account_Manager__r.IsActive", 
                "VRNA__Policy__c.VRNA__Primary_Producer__r.IsActive" 
            ];
        }
        return [];
    }

    // Method to update policy type options based on Department
    updatePolicyTypeOptions() {
        // Only update when both picklists have loaded (or attempted to load)
        if (!this.plPicklistLoaded || !this.clPicklistLoaded) {
            return;
        }

        // If Department is set, filter by Department
        // Personal department shows Personal Lines (PL) policy types
        if (this.selectedDepartment === 'Personal') {
            this.policyTypeOptions = [...(this.plPicklistValues || [])];
        } 
        // Commercial and Trucking departments show Commercial Lines (CL) policy types
        else if (this.selectedDepartment === 'Commercial' || this.selectedDepartment === 'Trucking') {
            this.policyTypeOptions = [...(this.clPicklistValues || [])];
        } else {
            // If no department selected yet, don't show any options
            // This prevents showing all options before Department is determined
            this.policyTypeOptions = [];
        }
    }

    handlePolicyChange(event) {
        this.currentOpportunity.Master_Policy__c = event.detail.value;
        this.currentPolicyId = event.detail.value;
        
        // Get Department from selected Master Policy
        if (event.detail.value) {
            this.getDepartmentFromPolicy(event.detail.value);
        } else {
            this.selectedDepartment = '';
            this.updatePolicyTypeOptions();
        }
    }

    // Get Department from Master Policy
    getDepartmentFromPolicy(policyId) {
        if (!policyId) {
            this.selectedDepartment = '';
            this.updatePolicyTypeOptions();
            return;
        }

        // Find the policy in policyOptions to get its Department
        const selectedPolicy = this.policyOptions.find(policy => policy.value === policyId);
        if (selectedPolicy && selectedPolicy.department) {
            this.selectedDepartment = selectedPolicy.department;
            this.updatePolicyTypeOptions();
        } else {
            // If policy not found in policyOptions, reset Department
            this.selectedDepartment = '';
            this.updatePolicyTypeOptions();
        }
    }

    prepareData(data) {
        return data.map(row => {
            return {
                ...row,
                rowStyle: this.getRowStyle(row.Interested__c),
                OriginalPolicyUrl: row.Master_Policy__c!= null? `/lightning/r/Policy__c/${row.Master_Policy__c}/view`: '',
                OriginalPolicyName: row.Master_Policy__c!= null? row.Master_Policy__r.Name:'',
                CrossSellPolicyName: row.Cross_Sell_Policy__c!= null? row.Cross_Sell_Policy__r.Name:'',
                CrossSellPolicyUrl: row.Cross_Sell_Policy__c ? `/lightning/r/Policy__c/${row.Cross_Sell_Policy__c}/view` : ''
            };
        });
    }

    getRowStyle(interestLevel) {
        if (!interestLevel) return '';
        switch (interestLevel.toLowerCase()) {
            case 'yes':
                return 'background-color: #c1f5ce;';
            case 'maybe':
                return 'background-color: #eda668;';
            case 'no':
                return 'background-color: #f58c95;';
            default:
                return '';
        }
    }

    refreshData() {
        this.wiredOpportunities({ recordId: this.recordId });    
    }

    handleRefresh() {
        refreshApex(this.wiredOpportunitiesResult);
        this.Is_it_currently_Insured__c = false;
        this.isCurrentlyInsured = false;
        this.infoValue = false;
        this.selectedCarrierAccountId = "";
        this.Info_unavailable_needs_instant_quote__c = false;
        this.Follow_Up_Date__c = ""
        this.showFollowUpDate = false;
    }

    handleNew() {
        this.modalError = ''; // Clear any previous error messages
        this.modalSuccess = ''; // Clear any previous success messages
        this.sourceType = this.recordId.startsWith('001') ? 'Account' : 'Policy';       
        this.currentOpportunity = { 
            Master_Account__c: this.recordId.startsWith('001')?   this.recordId : this.masterAccount,
            Master_Policy__c: this.recordId.startsWith('001') ? null: this.recordId,
            Opportunity_Source__c: this.sourceType
        };
        if (this.sourceType === 'Policy') {
            this.masterPolicy = this.recordId;
            // Get Department from the Policy
            this.getDepartmentFromPolicy(this.recordId);
        } else {
            // If creating from Account, Department should already be set from wiredAccount
            // If Department is not set, it means the wire hasn't completed yet
            // In that case, updatePolicyTypeOptions will be called when Department is set
            // For now, ensure we update with current state
            if (!this.selectedDepartment) {
                // Department not set yet, will be set when wiredAccount completes
                // Don't show any options until Department is determined
                this.policyTypeOptions = [];
            } else {
                this.updatePolicyTypeOptions();
            }
        }
        this.isModalOpen = true;
    }

    handleEdit(event) {
        this.modalError = ''; // Clear any previous error messages
        this.modalSuccess = ''; // Clear any previous success messages
        const opportunityId = event.target.dataset.id;
        this.currentOpportunity = { ...this.opportunities.find(opp => opp.Id === opportunityId) };
        this.currentPolicyId = this.currentOpportunity.Master_Policy__c;
        
        // Get Department from Master Policy if it exists
        if (this.currentPolicyId) {
            this.getDepartmentFromPolicy(this.currentPolicyId);
        } else {
            this.selectedDepartment = '';
            this.updatePolicyTypeOptions();
        }
        
        if (this.currentOpportunity.Is_it_currently_Insured__c === 'Yes')
            {
            this.isCurrentlyInsured = true;
            this.selectedCarrierAccountId = this.currentOpportunity.Current_Carrier__c;       
            }
        if (this.currentOpportunity.Is_it_currently_Insured__c === 'No' || this.currentOpportunity.Is_it_currently_Insured__c === 'Maybe')
            {
                this.showFollowUpDate = true;
                this.Follow_Up_Date__c = this.currentOpportunity.Follow_Up_Date__c;
            }
        if (this.currentOpportunity.Info_unavailable_needs_instant_quote__c)
            {
                this.infoValue = true;
                this.Interested__c = this.currentOpportunity.Interested__c;
                this.Info_unavailable_needs_instant_quote__c = true;
            }
        
        this.isModalOpen = true;
    }

    async handleDelete(event) {
        const opportunityId = event.target.dataset.id;
        const result = await LightningConfirm.open({
            message: 'Do you want to delete this Cross-Sell Opportunity?',
            variant: 'header',
            label: 'Confirm Deletion'
        });
        if (result) {
            deleteAccountOfferings({ offeringId: opportunityId })
                .then(() => {
                    this.modalSuccess = 'Cross-Sell Opportunity deleted successfully.';
                    this.isModalOpen = true;
                    this.handleRefresh();
                    // Clear success message after 3 seconds and close modal
                    setTimeout(() => {
                        this.modalSuccess = '';
                        this.isModalOpen = false;
                    }, 2000);
                })
                .catch(error => {
                    let errorMessage = 'Error deleting Cross-Sell Opportunity: ';
                    if (error.body && error.body.message) {
                        errorMessage += error.body.message;
                    } else if (error.message) {
                        errorMessage += error.message;
                    } else {
                        errorMessage += 'Unknown error occurred.';
                    }
                    this.modalError = errorMessage;
                    this.isModalOpen = true;
                    console.error('Error deleting opportunity:', error);
                });
        }
    }
    handleModalClose() {
        this.isCurrentlyInsured = false;
        this.showFollowUpDate = false;
        this.infoValue = false;
        this.modalError = ''; // Clear any error messages
        this.modalSuccess = ''; // Clear any success messages
        this.isModalOpen = false;
    }

    checkIfDateInThePast(date) {
        const currentDate = new Date();
    // Reset current date to midnight (local timezone)
        currentDate.setHours(0, 0, 0, 0);
    // Parse the date string properly to avoid timezone issues
        let inputDate;
        if (typeof date === 'string') {
            // Split the date string and create date in local timezone
            const [year, month, day] = date.split('-').map(Number);
            inputDate = new Date(year, month - 1, day); // month is 0-indexed
        } else {
            inputDate = new Date(date);
        }

        return inputDate < currentDate;
}

    handleSave() {
        // Clear any previous messages
        this.modalError = '';
        this.modalSuccess = '';
        
        if (!this.currentOpportunity.Policy_Type__c) {
            this.modalError = 'Policy Type is required.';
            this.scrollToError();
            return; 
        }
        if (!this.currentOpportunity.Is_it_currently_Insured__c) {
            this.modalError = 'Is it currently Insured? is required.';
            this.scrollToError();
            return; 
        }
       // Check if the recordId is from an Account or Policy
        if (this.recordId.startsWith('001')) {

            if (!this.activeAMAccount || !this.activeProducerAccount) {
                this.modalError = 'Both the Producer and Account Manager for this customer are inactive. Please contact your supervisor!';
                this.scrollToError();
                return;
            }
        } else {

            if (this.housePolicy && !this.activeAMPolicy) {
                this.modalError = 'Cannot create offering: Account Manager is missing or inactive. Please contact your supervisor!';
                this.scrollToError();
                return;
            }
            if (!this.housePolicy && (!this.activeAMPolicy || !this.activeProducerPolicy)) {
                this.modalError = 'Cannot create offering: Account Manager or Producer is missing or inactive. Please contact your supervisor!';
                this.scrollToError();
                return;
            }
        }
        if (this.currentOpportunity.Is_it_currently_Insured__c === 'Yes' && !this.currentOpportunity.Info_unavailable_needs_instant_quote__c) {
            if (!this.currentOpportunity.Current_Expiration__c || this.currentOpportunity.Current_Expiration__c === '') {
                this.modalError = 'Current Expiration is required when the policy is currently insured.';
                this.scrollToError();
                return;
            }
            if (this.checkIfDateInThePast(this.currentOpportunity.Current_Expiration__c)) {
                this.modalError = 'Current Expiration date cannot be in the past.';
                this.scrollToError();
                return;
            }
        }

        if (this.currentOpportunity.Is_it_currently_Insured__c !== 'Yes' && !this.currentOpportunity.Info_unavailable_needs_instant_quote__c) {
            if (!this.currentOpportunity.Follow_Up_Date__c) {
                this.modalError = 'Follow Up date is required when the policy is not currently insured.';
                this.scrollToError();
                return;
            }
            if (this.checkIfDateInThePast(this.currentOpportunity.Follow_Up_Date__c)) {
                this.modalError = 'Follow Up date cannot be in the past.';
                this.scrollToError();
                return;
                }
        }
        
        this.isLoading = true;

        upsertAccountOfferings({ offering: this.currentOpportunity })
            .then(() => {
                this.modalSuccess = 'Cross-Sell Opportunity saved successfully.';
                this.scrollToSuccess();
                this.handleRefresh();
                // Clear success message after 3 seconds and close modal
                setTimeout(() => {
                    this.modalSuccess = '';
                    this.isModalOpen = false;
                }, 2000);
            })
            .catch(error => {
                let errorMessage = 'Error saving Cross-Sell Opportunity: ';
                if (error.body && error.body.message) {
                    errorMessage += error.body.message;
                } else if (error.message) {
                    errorMessage += error.message;
                } else {
                    errorMessage += 'Unknown error occurred.';
                }
                this.modalError = errorMessage;
                this.scrollToError();
                console.error('Error saving opportunity:', error);
            }).finally(() => {
                this.isLoading = false;
            });
    }
    handleInputChange(event) {
        const field = event.target.dataset.field;
        let value = event.target.value;
        if (event.target.type === 'checkbox') {
            value = event.target.checked; 
        }
        this.currentOpportunity = { ...this.currentOpportunity, [field]: value };
        if (field === 'Is_it_currently_Insured__c'){
            this.isCurrentlyInsured = value === 'Yes';
            this.showFollowUpDate = (value === 'No' || value === 'Maybe');
            }
         if (field === 'Info_unavailable_needs_instant_quote__c')
            {
            this.infoValue = value;
            }    
    }
    handleCarrierSelectChange(event) {
        this.selectedCarrierAccountId = event.detail.recordId;
        this.currentOpportunity = { ...this.currentOpportunity, Current_Carrier__c: this.selectedCarrierAccountId };
	}
    carrierAccountFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Carrier_Broker_Billing_Company"
			},
			{
				fieldPath: "VRNA__Issuing_Carrier__c",
				operator: "eq",
				value: true
			}
		],
		filterLogic: "1 AND 2"
	}; 
    // Method to scroll to error message when it appears
    scrollToError() {
        if (this.modalError) {
            setTimeout(() => {
                const errorElement = this.template.querySelector('.submission-error');
                if (errorElement) {
                    errorElement.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
            }, 100);
        }
    }

    // Method to scroll to success message when it appears
    scrollToSuccess() {
        if (this.modalSuccess) {
            setTimeout(() => {
                const successElement = this.template.querySelector('.success-message');
                if (successElement) {
                    successElement.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
            }, 100);
        }
    }
}