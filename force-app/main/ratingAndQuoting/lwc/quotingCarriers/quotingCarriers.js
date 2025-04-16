import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import {ShowToastEvent} from "lightning/platformShowToastEvent";
import getLobFromPolicyType from '@salesforce/apex/RI_RNQ_Controller.getLobFromPolicyType';
import getCarriersForStateAndLOB from '@salesforce/apex/RI_RNQ_Controller.getCarriersForStateAndLOB';
import getCarrierAttribute from '@salesforce/apex/RI_RNQ_Controller.getCarrierAttribute';
import createQuoteRequestRecord from '@salesforce/apex/RI_RNQ_Controller.createQuoteRequestRecord';
import { NavigationMixin } from 'lightning/navigation';

const QUICK_QUOTE_INFO = 'Default values (e.g., coverage limits, deductibles) are used for a faster quote. Turn it off to customize fields for a more accurate, personalized quote.';

const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c',
    'VRNA__Policy__c.VRNA__Policy_Type__c',
    'VRNA__Policy__c.VRNA__Department__c',
    'VRNA__Policy__c.Creation_Source__c',
    'VRNA__Policy__c.VRNA__Effective_Date__c'
]

export default class QuotingCarriers extends NavigationMixin(LightningElement) {
    
    @api policyId;
    @track isLoading = false;

    @track showMarkets = false;
    quickQuoteInfo = QUICK_QUOTE_INFO;
    quickQuote = true;
    
    @track quotingCarrierList = []; // This will have response carriers from md_line_of_business.
    @track validCarriers = []; // This is quotingCarrierList filtered with carrier Attributes records.
    @track selectedCarrierCodes = []; // This is quotingCarrierList filtered with carrier Attributes records.
    @track carrierCountTest;
    @track confirmEffectiveDate = false;

    quotingState;
    policyType;
    policyDepartment;
    lineOfBusiness;
    policyCreationSource;
    policyEffectiveDate;
    quoteRequestId;

    @wire(getRecord, {recordId : "$policyId", fields : POLICY_FIELDS})
    wiredPolicyRecord({error, data}){
        if (data) {
            this.quotingState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
            this.policyType = data.fields.VRNA__Policy_Type__c.value;
            this.policyDepartment = data.fields.VRNA__Department__c.value;
            this.policyCreationSource = data.fields.Creation_Source__c.value;
            this.policyEffectiveDate = data.fields.VRNA__Effective_Date__c.value;
            this.getLineOfBusiness();

        } else if (error) {
            console.error('Error loading policy record.', error);
        }
    }

    getLineOfBusiness(){
        getLobFromPolicyType({policyType: this.policyType})
        .then(result => {
            this.lineOfBusiness = result;
            if(this.lineOfBusiness && this.quotingState){
                this.populateCarriers();
            }
        })
        .catch(error => {
            console.error('Error getting LOB from Policy Type.', error);
        });
    }

    populateCarriers(){
        getCarriersForStateAndLOB({ lobType:this.lineOfBusiness, stateCode: this.quotingState })
        .then(carrierWrappersMap => {
            if(carrierWrappersMap.length > 0) {
                this.quotingCarrierList = carrierWrappersMap;
                this.proceedCarrierAttributes();
            }
        })
        .catch(error => {
            console.error('Error getting LOB from Policy Type.', error);
        });
    }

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
        getCarrierAttribute({filterSet: carrierAttributeDto})
        .then(carrierAttributeData => {
            if(carrierAttributeData.length > 0) {
                this.carrierCountTest = carrierAttributeData.length;
                console.log("carrierAttributeData : ", carrierAttributeData);
                this.selectedCarrierCodes = carrierAttributeData.map(carrier => carrier.Quoting_Carrier_Code__c);
                let quotingCarrierListMap = new Map();
                this.quotingCarrierList.forEach(qcl => {
                    quotingCarrierListMap.set(qcl.carrierCode, qcl);
                });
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
                        commissionStatement: carrier.Carrier__r.Commission_Percentage__c
                    };
                });
                this.showMarkets = true;
            } else {
                this.showMarkets = false;
            }
        })
        .catch(error => {
            console.error('Error getting carrier attribute record.', error);
        });
    }

    toggleQuickQuote(event){
        this.quickQuote = event.target.checked;
    }

    handleCarrierSelection(event){
        this.selectedCarrierCodes = [];
        const selectedCarriers = event.detail;
        selectedCarriers.forEach(selectedCarrier => {
            this.selectedCarrierCodes.push(selectedCarrier.carrierCode);
        });
        this.validCarriers.forEach(option => {
            if(this.selectedCarrierCodes.includes(option.carrierCode)){
                option.selected = true;
            }
            else{
                option.selected = false;
            }
        });
    }

    selectCarriers(){
        if(!this.validateSelectedCarriers()){
            return;
        }
        this.confirmEffectiveDate = true;
    }

    handleEffectiveDateModalClose(){
        this.confirmEffectiveDate = false;
    }

    handleSetLoading() {
        this.confirmEffectiveDate = false;
        this.isLoading = true;
    }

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
        createQuoteRequestRecord({requestData: quoteRequestDto})
        .then(qrId => {
            this.showMarkets = false;
            this.quoteRequestId = qrId;
            this.isLoading = false;
        })
        .catch(error => {
            console.error('Error creating quote request record.', error);
        });

    }

    validateSelectedCarriers(){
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
        const providerOptions = this.template.querySelector('.carrierSelector').providerOptions;
        let credentialsSet = true;
        providerOptions.forEach(provider => {
            if(this.selectedCarrierCodes.includes(provider.carrierCode) && provider.setlogin){
                credentialsSet = false;
            }
        });
        if(!credentialsSet){
            this.dispatchEvent(
                new ShowToastEvent({
                    title: "Set Credentials",
                    message: "Please set login credentials for all the Selected Carriers",
                    variant: "warning",
                    mode: "dismissable"
                })
            );
            return false;
        }
        return true;
    }
}