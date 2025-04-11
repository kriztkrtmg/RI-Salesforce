import { LightningElement, track, api } from 'lwc';
import getCarriersListForCredentials from "@salesforce/apex/RI_QuotingCredsController.getCarriersListForCredentials";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const COLUMNS = [
    {
        label: 'Carrier',
        fieldName: 'carrierInfo',
        type: 'carrierInfoType',
        typeAttributes: {
            imageurlvalue: { fieldName: 'carrierLogo'},
            carriernamevalue: {fieldName: 'carrierName'}
        },
        hideDefaultActions: true,
        fixedWidth: 200
    },
    {
        label: 'Credentials',
        fieldName: 'credentialActions',
        type: 'credentialActionButton',
        typeAttributes: {
            action: { fieldName: 'setlogin'},
            recordid : { fieldName : 'id'},
            recordname : { fieldName : 'carrierName'},
            recordlabel : {fieldName: 'subCodeLabel'}
        },
        hideDefaultActions: true
    },
    {
        label: 'Accepting NB?',
        fieldName: 'newBusiness',
        hideDefaultActions: true
    },
    {
        label: 'Commission Structure',
        fieldName: 'commissionInfo',
        type: 'commissionInfoType',
        typeAttributes: {
            richTextContent: { fieldName: 'commissionStatement'}
        },
        hideDefaultActions: true
    }
    
];

export default class QuotingCarrierSelectionController extends LightningElement {
    columns = COLUMNS;
    loginDataSet = false;

    @track providerData = [];

    selectedProviderId;
    selectedProviderName;
    subCodeLabel;
    openSetLogin = false;

    @api
    get providerOptions(){
        return this.providerData;
    }
    set providerOptions(value){
        this.providerData = value.map(provider => ({...provider}));
    }

    @api selectedProviders;

    getSelectedRow(event){
        const selectedRows = event.detail.selectedRows;
        this.dispatchEvent(new CustomEvent('selected', {detail: selectedRows}));
    }

    connectedCallback(){
        console.log("Provider Option  : ", this.providerOptions);
        console.log("Provider Data  : ", this.providerData);
        this.loadCarrierData();
    }

    loadCarrierData(){
        this.isCarrierListLoading=true;
        getCarriersListForCredentials()
        .then(result => {
            let setLoginArray = [];
            if(result){
                result.forEach(logindata => {
                    setLoginArray.push({'carrierCode': logindata.carriercode, 'setLogin' : logindata.setlogin, 'id': logindata.id, 'subCodeLabel': logindata.subCodeLabel});
                });
                this.providerData.forEach(provider => {
                    const index = setLoginArray.findIndex(setLogin => setLogin.carrierCode === provider.carrierCode);
                    if(index !== -1){
                        provider.setlogin = setLoginArray[index].setLogin;
                        provider.id = setLoginArray[index].id;
                        provider.subCodeLabel = setLoginArray[index].subCodeLabel
                    }
                });
                this.loginDataSet = true;
            }
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title: "Error",
                message: error.body.message,
                variant: "error",
                mode: "sticky",
                duration: 3000
            }));
        }).finally(() => {
            this.providerData = JSON.parse(JSON.stringify(this.providerData));
            this.isCarrierListLoading = false;
        });
        
    }

    handleSetLoginControl(event){
        this.openSetLogin = true;
        this.selectedProviderId = event.detail.recordid;
        this.selectedProviderName = event.detail.recordname;
        this.subCodeLabel = this.getSubCodeLabel(event.detail.recordid);
    }

    getSubCodeLabel(recordid){
        let index = this.providerData.findIndex(p=>p.id==recordid);
        return this.providerData.at(index).subCodeLabel;
    }

    handleCloseModal(){
        this.openSetLogin = false;
    }

}