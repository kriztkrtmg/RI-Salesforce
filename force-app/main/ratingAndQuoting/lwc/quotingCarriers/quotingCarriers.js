import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import {ShowToastEvent} from "lightning/platformShowToastEvent";
import getCarrierAttribute from '@salesforce/apex/RI_RNQ_Controller.getCarrierAttribute';
import getLobFromPolicyType from '@salesforce/apex/RI_RNQ_Controller.getLobFromPolicyType';
import createQuoteRequestRecord from '@salesforce/apex/RI_RNQ_Controller.createQuoteRequestRecord';
import updateQuoteRequestRecord from '@salesforce/apex/RI_RNQ_Controller.updateQuoteRequestRecord';
import getCarriersForStateAndLOB from '@salesforce/apex/RI_RNQ_Controller.getCarriersForStateAndLOB';
import hasBackOfficePermission from '@salesforce/apex/RI_RNQ_Controller.hasBackOfficePermission';
import getPolicyMarketShare from '@salesforce/apex/RI_RNQ_Controller.getPolicyMarketShare';

const QUICK_QUOTE_INFO = 'Default values (e.g., coverage limits, deductibles) are used for a faster quote. Turn it off to customize fields for a more accurate, personalized quote.';

const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c',
    'VRNA__Policy__c.VRNA__Policy_Type__c',
    'VRNA__Policy__c.VRNA__Department__c',
    'VRNA__Policy__c.Creation_Source__c',
    'VRNA__Policy__c.VRNA__Effective_Date__c',
    'VRNA__Policy__c.VRNA__Account__c'
]

export default class QuotingCarriers extends NavigationMixin(LightningElement) {
    
    @api policyId; // This lwc only requires VRNA__Policy__c record Id
    @api accessFromPolicyPage = false; // track if the quotingCarriers lwc is accessed from policy page directly
    @api quoteRequestId; // Stores created Quote_Request__c object recordId set by the parent component
    @track isLoading = false; // For loading animation
    @track showHeaderInfo = false; // Controller to show header container - check html for details
    @track showCarriers = true; // Controller to show or hide carrier list table
    quickQuoteInfo = QUICK_QUOTE_INFO;
    quickQuote = true; // Setting quickquote toggle button checked by default
    
    @track quotingCarrierList = []; // This will have response carriers from md_line_of_business
    @track validCarriers = []; // This is quotingCarrierList filtered with carrier Attributes records
    @track selectedCarrierCodes = []; // Stores list of carrierCodes
    @track confirmEffectiveDate = false;
    @track hideAppointment = true; // Default to true (hide column) until we know for sure
    @track skipEffectiveDateConfirmation = false; // track if we need to continue to quote wizard

    carrierListNotLoaded = true;

    quotingState; //Policy Risk State - VRNA__Policy_Issuing_State_picklist__c
    policyType; // VRNA__Policy_Type__c
    policyDepartment; // VRNA__Department__c
    lineOfBusiness; // Mapped value of policyType - HOME/AUTO/FLOOD
    policyCreationSource; // Creation_Source__c
    policyEffectiveDate; // VRNA__Effective_Date__c
    _quoteRequestId; // local variable to store created Quote_Request__c object recordId
    accountId; // Stores lookup account record id of policyId

    // First get the POLICY_FIELDS information from policyId
    @wire(getRecord, {recordId : "$policyId", fields : POLICY_FIELDS})
    wiredPolicyRecord({error, data}){
        if (data) {
            this.quotingState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
            this.policyType = data.fields.VRNA__Policy_Type__c.value;
            this.policyDepartment = data.fields.VRNA__Department__c.value;
            this.policyCreationSource = data.fields.Creation_Source__c.value;
            this.policyEffectiveDate = data.fields.VRNA__Effective_Date__c.value;
            this.accountId = data.fields.VRNA__Account__c.value;
            this.getLineOfBusiness();

        } else if (error) {
            console.error('Error loading policy record.', error);
        }
    }

    @wire(hasBackOfficePermission)
    wiredBackOfficePermission({ error, data }) {
        // Only update if we have a definitive value
        if (data !== undefined) {
            this.hideAppointment = data;
        } else if (error) {
            this.hideAppointment = false;
        }
    }

    // Get policyType mapped lineOfBusiness value
    getLineOfBusiness(){
        getLobFromPolicyType({policyType: this.policyType})
        .then(result => {
            this.lineOfBusiness = result;
            if (!this.lineOfBusiness) {
                return;
            }
            if (this.quotingState){
                this.populateCarriers();
            }
        })
        .catch(error => {
            console.error('Error getting LOB from Policy Type.', error);
        });
    }

    // Calls this function only after we have lineOfBusiness and quotingState
    populateCarriers(){
        // Get list of carriers available based on lob & state from md_line_of_business collection
        getCarriersForStateAndLOB({ lobType:this.lineOfBusiness, stateCode: this.quotingState })
        .then(carrierWrappersMap => {
            if(carrierWrappersMap.length > 0) {
                this.quotingCarrierList = carrierWrappersMap;
                this.proceedCarrierAttributes();
            }
        })
        .catch(error => {
            console.error('Error getting carriers from md_line_of_business.', error);
        });
    }

    // Calls this function only after we have carriers from md_line_of_business
    proceedCarrierAttributes(){
        if(!this.quotingCarrierList){
            return;
        }
        const carrierCodes = this.quotingCarrierList.map(carrier => carrier.carrierCode);
        const carrierAttributeDto = {
            stateCode: this.quotingState,
            policyType: this.policyType,
            carrierCodes: carrierCodes,
            policyDepartment: this.policyDepartment,
            raterAvailable: true
        };

        /**
         * We need to query Carrier_Attribute__c object to get the list of carrier.
         * Carriers available in both Carrier_Attribute__c object and md_line_of_business
         * are eligible for quoting & rating.
         */
        getCarrierAttribute({filterSet: carrierAttributeDto})
        .then(carrierAttributeData => {
            if(carrierAttributeData.length > 0) {
                /**
                 * List of carrierCodes from Carrier_Attribute__c
                 * This is done to select all the carriers in table initially
                 */
                this.selectedCarrierCodes = carrierAttributeData.map(carrier => carrier.Quoting_Carrier_Code__c);
                let quotingCarrierListMap = new Map();
                this.quotingCarrierList.forEach(qcl => {
                    quotingCarrierListMap.set(qcl.carrierCode, qcl);
                });
                /**
                 * Getting only carriers that falls in both criteria.
                 * md_line_of_business and Carrier_Attribute__c
                 */
                this.validCarriers = carrierAttributeData.map(carrier => {
                    const qc = quotingCarrierListMap.get(carrier.Quoting_Carrier_Code__c);
                    return {
                        carrierCode: qc.carrierCode,
                        carrierLogo: qc.carrierLogo,
                        carrierLogoUrl: qc.carrierLogoUrl,
                        carrierName: qc.carrierName,
                        carrierWebsite: qc.carrierWebsite,
                        integrationType: qc.integrationType,
                        newBusiness: carrier.Rating__c,
                        selected: true,
                        carrierAccountId: carrier.Carrier__c,
                        commissionBasePercent: carrier.Commission_Percent__c,
                        commissionStatement: carrier.Carrier__r.Commission_Percentage__c,
                        marketShareValue: 0,
                        marketShareName: '-'
                    };
                });

                // Sort by commission value
                this.validCarriers.sort((a, b) => {
                    const valueA = this.parseCommissionValue(a.commissionBasePercent);
                    const valueB = this.parseCommissionValue(b.commissionBasePercent);
                    return valueB - valueA;
                });

                this.loadPolicyMarketShare();
                // Finally we are okay to show the headerInfo - html.
                this.showHeaderInfo = true;
            } else {
                this.showHeaderInfo = false;
            }
        })
        .catch(error => {
            console.error('Error getting carrier attribute record.', error);
        });
    }

    parseCommissionValue(commissionStr) {
        const cleaned = (commissionStr || '').replace(/\s+/g, '').replace(/%/g, '');
        const match = cleaned.match(/\d+(\.\d+)?/);
        return match ? parseFloat(match[0]) : 0;
    }

    // Quick quote toggle button handle function to change boolean value
    toggleQuickQuote(event){
        this.quickQuote = event.target.checked;
    }

    // This function is dispatched by quotingCarrierSelectionController lwc
    handleCarrierSelection(event){
        // Cleanup selectedCarrierCodes because we'll have updated selected carriers in event
        this.selectedCarrierCodes = [];
        const selectedCarriers = event.detail;
        selectedCarriers.forEach(selectedCarrier => {
            this.selectedCarrierCodes.push(selectedCarrier.carrierCode);
        });
        this.validCarriers.forEach(option => {
            // Marking selected carriers as selected
            if(this.selectedCarrierCodes.includes(option.carrierCode)){
                option.selected = true;
            }
            else{
                option.selected = false;
            }
        });
    }

    loadPolicyMarketShare(){
        getPolicyMarketShare({
                carrierAccountIds: this.validCarriers.map(carrier => carrier.carrierAccountId),
                policyType: this.policyType,
                quotingState: this.quotingState
        })
        .then(marketShareData => {
            console.log("Market Share Data", marketShareData);
            if (Array.isArray(marketShareData) && marketShareData.length > 0){
                // Create a map for quick lookup of market share by Account ID
                const marketShareMap = new Map();
                marketShareData.forEach(shareData => {
                    marketShareMap.set(shareData.Account__c, shareData.Market_Share__c);
                });
                
                // Update validCarriers with market share information only if found in marketShareData
                this.validCarriers = this.validCarriers.map(carrier => {
                    // Only update the marketShare if it exists in marketShareMap
                    if (marketShareMap.has(carrier.carrierAccountId)) {
                        return {
                            ...carrier,
                            marketShareValue: marketShareMap.get(carrier.carrierAccountId),
                            marketShareName: marketShareMap.get(carrier.carrierAccountId) + ' %'
                        };
                    }
                    // Otherwise, return the carrier object unchanged
                    return carrier;
                });

                // Sort validCarriers by marketShareValue in descending order, then by newBusiness alphabetically
                // this.validCarriers.sort((a, b) => {
                //     if (b.marketShareValue !== a.marketShareValue) {
                //         return b.marketShareValue - a.marketShareValue;
                //     }
                //     // If marketShareValue is the same, sort by newBusiness (NB Appetite)
                //     if (a.newBusiness && b.newBusiness) {
                //         return a.newBusiness.localeCompare(b.newBusiness);
                //     }
                //     return 0;
                // });
                
            }
        })
        .catch(error => {
            console.error('Error getting policy market share.', error);
        });
    }

    // Calls this function after we clicked Launch Rater button
    selectCarriers(){
        if(!this.validateSelectedCarriers()){
            return;
        }

        // only confirm effective date if this lwc is not accessed from policy page.
        if(!this.accessFromPolicyPage){
            // Opens quotingEffectiveDate lwc
            this.confirmEffectiveDate = true;
        }else{
            this.showHeaderInfo = false;
            this.skipEffectiveDateConfirmation = true;
            this.proceedToQuoteRequestCreation();
        }
    }

    // Close quotingEffectiveDate lwc
    handleEffectiveDateModalClose(){
        this.confirmEffectiveDate = false;
    }

    /**
     * This function is dispatched by quotingEffectiveDate lwc
     * Closes everything & proceed to quoting tool after effective date confirmation
     */
    handleSetLoading() {
        this.isLoading = true;
        this.showCarriers = false;
        this.showHeaderInfo = false;
        this.confirmEffectiveDate = false;
    }

    /**
     * This function is dispatched by quoteWizard lwc after we've saved the successful quote result
     * And then this will navigate to relative policy record page
     */
    handleFinishTool(){
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.policyId,
                objectApiName: 'VRNA__Policy__c',
                actionName: 'view'
            }
        });
    }

    /**
     * This function is called after effective date is confirmed
     * It is responsible for creating Quote_Request__c record
     */
    proceedToQuoteRequestCreation(){
        const quoteRequestDto = {
            carrierCodes: this.selectedCarrierCodes,
            department: this.policyDepartment,
            lobType: this.lineOfBusiness,
            policyId: this.policyId,
            policyType: this.policyType,
            quickQuote: this.quickQuote,
            quotingState: this.quotingState,
            source: this.policyCreationSource,
            status: 'Beginning Quoting' 
        }

        if(this.quoteRequestId){
            updateQuoteRequestRecord({requestData: quoteRequestDto, accountId : this.accountId, quoteRequestId : this.quoteRequestId})
            .then(qrId => {
                this._quoteRequestId = qrId;
            }).catch(error => {
                console.error('Error updating quote request record.', error);
            })  .finally(() => {
                this.showHeaderInfo = false;
                this.isLoading = false;
            });
        }

        // Sends quoteRequestDto to apex to create Quote_Request__c object
        createQuoteRequestRecord({requestData: quoteRequestDto, accountId : this.accountId})
        .then(qrId => {
            // qrId is Quote_Request__c recordId
            this._quoteRequestId = qrId;
        })
        .catch(error => {
            console.error('Error creating quote request record.', error);
        })
        .finally(() => {
            this.showHeaderInfo = false;
            this.isLoading = false;
        });

    }

    get labelName(){
        return this.accessFromPolicyPage ? 'Continue' : 'Launch Rater';
    }

    // This function is called from lightning-button-icon clicks
    handleToggleIcon(){
        this.showCarriers = !this.showCarriers;
    }

    // We have showCarriersClass in html. This is visible and hiding mechanism
    get showCarriersClass(){
        return this.showCarriers ? '' : 'slds-hide';
    }

    // We have toggleIconClass in html. This is for changing icon
    get toggleIconClass() {
        return this.showCarriers ? 'utility:up' : 'utility:down';
    }

    // Confirming selected carriers have credentials set or not
    validateSelectedCarriers(){
        // At least one carrier should be selected
        if(this.selectedCarrierCodes.length == 0) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Carrier(s) Selection Required",
                    message: "Please select one or more Carriers to continue",
                    variant: "warning",
                    mode: "dismissable"
                })
            );
            return false;
        }
        // Check carrierSelector class in html to get providerOptions (carriers)
        const providerOptions = this.template.querySelector('.carrierSelector').providerOptions;
        let credentialsSet = true;
        let appointmentRequestSet = true;
        providerOptions.forEach(provider => {
            if(this.selectedCarrierCodes.includes(provider.carrierCode)){
                if(provider.setlogin){
                    credentialsSet = false;
                }
                if(provider.appointmentStatus && provider.appointmentStatus !== 'Appointed'){
                    appointmentRequestSet = false;
                }
            };
        });
         // If any one of selected carriers doesn't have carrier appointment
        if(!appointmentRequestSet){
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Carrier Appointment Required",
                    message: "Carrier appointment is required for all the selected carriers.",
                    variant: "warning",
                    mode: "dismissable"
                })
            );
            return false;
        }
        // If any one of selected carriers doesn't have credentials set
        if(!credentialsSet){
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Set Credentials",
                    message: "Please set login credentials for all the selected carriers.",
                    variant: "warning",
                    mode: "dismissable"
                })
            );
            return false;
        }
        return true;
    }

    handleCarrierTableLoaded(event) {
        this.carrierListNotLoaded = !event.detail;
    }
}