import { LightningElement, api, track } from 'lwc';
import getCarriersListForCredentials from "@salesforce/apex/RI_QuotingCredsController.getCarriersListForCredentials";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const COLUMNS = [
    { label: 'Carrier Information', fieldName: 'carrierInfo', type: 'carrierInfoType', typeAttributes: {
        imageurlvalue: { fieldName: 'carrierLogoUrl'},
        carriernamevalue: { fieldName: 'carrierName'}
    }},
    { label: 'Rater Available', fieldName: 'raterAvailable'},
    { label: 'Status', fieldName: 'actions', type: 'actionButton', typeAttributes: {
        action: { fieldName: 'setlogin'},
        recordid : { fieldName : 'id'},
        recordname : { fieldName : 'carrierName'},
        recordlabel : {fieldName: 'subCodeLabel'}
    }}
];

export default class CarrierSelectionController extends LightningElement {
    
    columns = COLUMNS;

    @track providerData = [];

    @api selectedProviders;

    loginDataSet = false;

    selectedProviderId;
    selectedProviderName;
    subCodeLabel;
    openSetLogin = false;

    @api
    get providerOptions(){
        return this.providerData;
    }
    set providerOptions(value){
        this.providerData = value.map(provider => ({...provider, raterAvailable: 'YES'}));
    }

    getSelectedRow(event){
        const selectedRows = event.detail.selectedRows;
        this.dispatchEvent(new CustomEvent('selected', {detail: selectedRows}));
    }

    connectedCallback(){
        this.loadCarrierData();
    }

    @api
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