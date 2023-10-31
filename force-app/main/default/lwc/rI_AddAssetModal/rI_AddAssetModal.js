import { LightningElement, api } from 'lwc';

import LightningModal from 'lightning/modal';
export default class RI_AddAssetModal extends LightningModal {
    @api accountId;

    handleClose(e){
        this.close("success");
    }
}