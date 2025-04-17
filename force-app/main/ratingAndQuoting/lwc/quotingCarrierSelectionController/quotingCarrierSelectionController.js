import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCarriersListForCredentials from "@salesforce/apex/RI_QuotingCredsController.getCarriersListForCredentials";

const COLUMNS = [
    {
        label: 'Carrier',
        fieldName: 'carrierInfo',
        type: 'carrierInfoType',
        typeAttributes: {
            imageurlvalue: { fieldName: 'carrierLogo'},
            carriernamevalue: {fieldName: 'carrierName'}
        },
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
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
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    },
    {
        label: 'Accepting NB?',
        fieldName: 'newBusiness',
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    },
    {
        label: 'Commission Structure',
        fieldName: 'commissionInfo',
        type: 'commissionInfoType',
        typeAttributes: {
            richTextContent: { fieldName: 'commissionStatement'}
        },
        cellAttributes: {
            style: "background-color: #FFFFFF",
        },
        hideDefaultActions: true
    }
    
];

export default class QuotingCarrierSelectionController extends LightningElement {
    columns = COLUMNS; // Fully customized column properties configuration
    loginDataSet = false;

    @track providerData = []; // validCarriers from quotingCarriers lwc

    selectedProviderId;
    selectedProviderName;
    subCodeLabel;
    openSetLogin = false;
    isCarrierListLoading;

    @api
    get providerOptions(){
        return this.providerData;
    }
    set providerOptions(value){
        this.providerData = value.map(provider => ({...provider}));
    }

    @api selectedProviders; // selectedCarrierCodes from quotingCarriers lwc

    getSelectedRow(event){
        const selectedRows = event.detail.selectedRows;
        this.dispatchEvent(new CustomEvent('selected', {detail: selectedRows}));
    }

    // The component is now on the page. Do some initial process.
    connectedCallback(){
        this.isCarrierListLoading = true;
        this.loadCarrierData();
    }

    /**
     * To summarize, this function is responsible for getting credential information from enigma service.
     * We just reused the existing code since we're planning to discontinue enigma service soon.
     */
    loadCarrierData(){
        // Get all the credentials for carriers from enigma service of logged in user
        getCarriersListForCredentials()
        .then(result => {
            let setLoginArray = [];
            if(result){
                result.forEach(logindata => {
                    // Filling setLoginArray with information in object type
                    setLoginArray.push({'carrierCode': logindata.carriercode, 'setLogin' : logindata.setlogin, 'id': logindata.id, 'subCodeLabel': logindata.subCodeLabel});
                });

                // Since providerData is the validCarriers, we only need credential info for these carriers
                this.providerData.forEach(provider => {
                    const index = setLoginArray.findIndex(setLogin => setLogin.carrierCode === provider.carrierCode);
                    /**
                     * If providerData record is not found in setLoginArray, it returns -1
                     * This index !== -1 means we found the record in setLoginArray
                     */
                    if(index !== -1){
                        // Filling setlogin, id, subCodeLabel info for each of the providerData records that are found in setLoginArray
                        provider.setlogin = setLoginArray[index].setLogin;
                        provider.id = setLoginArray[index].id;
                        provider.subCodeLabel = setLoginArray[index].subCodeLabel
                    }
                });
                // Now we have credential information for providerData records.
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
            // Now we are okay to show the carrier table, so loading is set to false.
            this.isCarrierListLoading = false;
        });
        
    }

    /**
     * This function is dispatched quotingCarrierSelectionTable when we clicked Set Login button for carrier
     */
    handleSetLoginControl(event){
        this.openSetLogin = true; // Controller to open quotingCredential lwc
        // Determines for which carrier we need to open quotingCredential lwc to Set the login credential
        this.selectedProviderId = event.detail.recordid;
        this.selectedProviderName = event.detail.recordname;
        this.subCodeLabel = this.getSubCodeLabel(event.detail.recordid);
    }

    // Provides sub code label info. this.subCodeLabel will be filled or null
    getSubCodeLabel(recordid){
        let index = this.providerData.findIndex(p=>p.id==recordid);
        return this.providerData.at(index).subCodeLabel;
    }

    // Dispatched from quotingCredential lwc when modal is closed
    handleCloseModal(){
        this.openSetLogin = false;
    }

}