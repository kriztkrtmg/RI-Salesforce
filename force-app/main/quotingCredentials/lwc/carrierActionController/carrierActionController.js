import { LightningElement, api} from 'lwc';

export default class CarrierActionController extends LightningElement {

    buttonLabel;
    _setlogin;

    @api carrierSelectionPage = false;

    @api 
    set setlogin(value){
        if (value){
            this.buttonLabel = 'Set Login';
            this._setlogin = true;
        }
        else{
            this.buttonLabel = 'Edit Login';
            this._setlogin = false;
        }
    }

    get setlogin(){
        return this._setlogin;
    }

    @api recordid;
    @api recordname;
    @api recordlabel;

    get buttonVariant(){
        if(this._setlogin){
            return 'brand';
        }
        else{
            return 'destructive-text';
        }
    }

    handleSetLogin(){
        let logintype;
        if(this._setlogin){
            logintype = 'setlogin';
        }
        else{
            logintype = 'editlogin';
        }
        this.dispatchEvent(new CustomEvent(logintype ,{
            composed: true,
            bubbles: true,
            detail: {
                recordid : this.recordid,
                recordname : this.recordname,
                recordlabel: this.recordlabel
            }
        }));
    }

    handleDelete(){
        this.dispatchEvent(new CustomEvent('deletecreds', {
            composed: true,
            bubbles: true,
            detail: {
                recordid : this.recordid
            }
        }))
    }
}