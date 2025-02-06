import { LightningElement,api, track } from 'lwc';

export default class LoadingStatus extends LightningElement {
    @api isLoading = false; // Controlled by parent
    @api isSuccess = false; // Controlled by parent
    @api isError = false; // Controlled by parent
    @api message = '';
}