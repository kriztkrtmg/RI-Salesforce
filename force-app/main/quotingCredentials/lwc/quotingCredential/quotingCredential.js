import { LightningElement, api, track, wire } from 'lwc';
import createNewCredential from "@salesforce/apex/RI_QuotingCredsController.createQuotingCredential";
import editQuotingCredential from "@salesforce/apex/RI_QuotingCredsController.editQuotingCredential";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCarriersCredentialByProviderId from '@salesforce/apex/RI_QuotingCredsController.getCarriersCredentialByProviderId';

const ERROR_TITLE = "An error has occurred";
export default class QuotingCredential extends LightningElement {

    username;
    password;
    confirmPassword;
    agentProducerCode;

    @api providerId;

    @api providerName;

    _providerSubCodeLabel;
    @api set providerSubCodeLabel(value){
        if(value){
            this._providerSubCodeLabel = value;
        }
    }
    get providerSubCodeLabel(){
        return this._providerSubCodeLabel;
    }

    isSaving = false;

    @api createlogin = false;
    @api editlogin = false;

    editValuesSet = false;

    @track isPasswordMismatch = false;

    connectedCallback(){
        this.isSaving = true;
        if(this.editlogin){
            getCarriersCredentialByProviderId({ providerId : this.providerId})
            .then(result => {
                this.username = result.username;
                this.agentProducerCode = result.agentProducerCode;
                this.editValuesSet = true;
                this.isSaving = false;
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: ERROR_TITLE,
                    message: error.body.message,
                    variant: "error",
                    mode: "sticky",
                    duration: 3000 //3 seconds
                }));
            })
        }
        else{
            this.editValuesSet = true;
            this.isSaving = false;
        }
        
    }

    get modalHeader(){
        if(this.createlogin){
            return 'Create Credential';
        }
        if(this.editlogin){
            return 'Edit Credential';
        }
    }

    handleUsernameChange(event){
        this.username = event.detail.value;
    }

    handlePasswordChange(event){
        this.password = event.detail.value;
    }

    handleConfirmPasswordChange(event){
        this.confirmPassword = event.detail.value;
    }

    handleAgentProducerCodeChange(event){
        this.agentProducerCode = event.detail.value;
    }

    get isInValidAgentCredential(){
        if(this.username){
            if(this.password){
                let mismatch = this.password !== this.confirmPassword;
                if(this.confirmPassword){
                    this.handleAsyncOperation(mismatch);
                }
                return mismatch;
            }
            return true;
        } else if(this.agentProducerCode){
            return false;
        }
        return true;
    }

    handleSaveCredentials(){
        if(!this.validateInputFields()){
            return;
        }
        this.isSaving = true;
        let credsRequestInfo = {
            username : this.username,
            password : this.password,
            providerId : this.providerId,
            agentProducerCode : this.agentProducerCode ? this.agentProducerCode : null
        };

        if(this.createlogin){
            this.createLogin(credsRequestInfo);
        }
        if(this.editlogin){
            this.editLogin(credsRequestInfo);
        }
    }

    createLogin(credsRequestInfo){

        createNewCredential({ credsRequest : JSON.stringify(credsRequestInfo)})
        .then(result => {
            this.dispatchEvent(new ShowToastEvent({
                title : 'Success',
                message: 'Credentials has been successfully saved.',
                variant: 'success'
            }));
            this.dispatchEvent(new CustomEvent('savecreds'));
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title: ERROR_TITLE,
                message: error.body.message,
                variant: "error",
                mode: "sticky",
                duration: 3000 //3 seconds
            }));
        })
        .finally(() => {
            this.isSaving = false;
            this.closeModal();
            this.createlogin = false;
        });
    }

    editLogin(credsRequestInfo){
        
        editQuotingCredential({ editRequest : JSON.stringify(credsRequestInfo)})
        .then(result => {
            this.dispatchEvent(new ShowToastEvent({
                title : 'Success',
                message: 'Credentials has been successfully updated.',
                variant: 'success'
            }));
            this.dispatchEvent(new CustomEvent('savecreds'));
        })
        .catch(error => {
            this.dispatchEvent(new ShowToastEvent({
                title: ERROR_TITLE,
                message: error.body.message,
                variant: "error",
                mode: "sticky",
                duration: 3000 //3 seconds
            }));
        })
        .finally(() => {
            this.isSaving = false;
            this.closeModal();
            this.createlogin = false;
        });
    }

    closeModal(){
        this.editlogin = false;
        this.createlogin = false;
        this.dispatchEvent(new CustomEvent('closemodal'));
    }

    get passwordRequired(){
        if(this.username !== undefined && this.username !== ''){
            return true;
        }
        else{
            return false;
        }
    }

    get confirmPasswordRequired(){
        if(this.password !== undefined && this.password !== ''){
            return true;
        } else {
            return false;
        }
    }

    set passwordMismatch(mismatch) {
        this.isPasswordMismatch = mismatch;
    }

    // Use this setter to update isPasswordMismatch in async operations
    handleAsyncOperation(mismatch) {
        setTimeout(() => {
            this.passwordMismatch = mismatch;
        }, 500);
    }

    validateInputFields(){
        let inputIsValid = true;
        let inputFields = this.template.querySelectorAll('.validate');
        
        inputFields.forEach(inputField => {
            if(!inputField.checkValidity()){
                inputField.reportValidity();
                inputIsValid = false;
             }
        });
        return inputIsValid;
    }

}