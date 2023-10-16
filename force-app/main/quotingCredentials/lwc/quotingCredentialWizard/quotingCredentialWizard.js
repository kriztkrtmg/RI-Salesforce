import {LightningElement, api, track, wire} from "lwc";
import getCarriersListForCredentials from '@salesforce/apex/RI_QuotingCredsController.getCarriersListForCredentials';
import getCarriersListForCredentialsByCarrierName from "@salesforce/apex/RI_QuotingCredsController.getCarriersListForCredentialsByCarrierName";
import { refreshApex } from '@salesforce/apex';

const COLUMNS = [
    { label: 'Carrier Information', fieldName: 'carrierInfo', type: 'carrierInfoType', typeAttributes: {
        imageurlvalue: { fieldName: 'imageurl'},
        carriernamevalue: { fieldName: 'carriername'}
    }},
    {label: 'Carrier Code', fieldName: 'carriercode'},
    { label: 'Actions', fieldName: 'actions', type: 'actionButton', typeAttributes: {
        action: { fieldName: 'setlogin'},
        recordid : { fieldName : 'id'},
        recordname : { fieldName : 'carriername'},
        recordlabel : {fieldName :'subCodeLabel'}
    }}
];
const ERROR_TITLE = "An error has occurred";

export default class QuotingCredentialWizard extends LightningElement {

    columns = COLUMNS;

    selectedProviderId;
    selectedProviderName;
    subCodeLabel;

    @track carrierName = '';
    @track carrierCredsData = [];
    carrierCredsOriginalCopy = [];

    openSetLogin = false;
    openEditLogin = false;
    openDeleteCreds = false;

    connectedCallback() {
        this.refreshTable();
    }

    handleSetLoginControl(event){
        this.openSetLogin = true;
        this.selectedProviderId = event.detail.recordid;
        this.selectedProviderName = event.detail.recordname;
        this.subCodeLabel = event.detail.recordlabel;
    }

    handleEditLoginControl(event){
        this.openEditLogin = true;
        this.selectedProviderId = event.detail.recordid;
        this.selectedProviderName = event.detail.recordname;
        this.subCodeLabel = event.detail.recordlabel;
    }

    handleCloseModal(){
        this.openSetLogin = false;
        this.openEditLogin = false;
        this.openDeleteCreds = false;
    }

    handleDeleteCreds(event){
        this.openDeleteCreds = true;
        this.selectedProviderId = event.detail.recordid;
    }

    refreshTable(){
        getCarriersListForCredentialsByCarrierName()
        .then(result => {
            this.carrierCredsData = result;
            this.carrierCredsOriginalCopy = [...result];
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title: ERROR_TITLE,
                message: error.body.message,
                variant: "error",
                mode: "sticky",
                duration: 3000
            }));
        }).finally(() => {
            refreshApex(this.carrierCredsData);
        });
    }

    handleCarrierCredentialSearch(event){
        this.carrierName = event.target.value;
        this.searchCarrierCredentials();
    }

    searchCarrierCredentials() {
        if(this.carrierName){
            this.carrierCredsData.splice(0, this.carrierCredsData.length);
            this.carrierCredsOriginalCopy.forEach(cred=>{
                if(cred.carriername.match(new RegExp(this.carrierName,"i"))){
                    this.carrierCredsData.push(cred);
                }
            });
        }else{
            this.carrierCredsData.splice(0, this.carrierCredsData.length);
            this.carrierCredsData = [...this.carrierCredsOriginalCopy]
        }
        this.carrierCredsData = JSON.parse(JSON.stringify(this.carrierCredsData));
    }
}