import { LightningElement, api } from 'lwc';

const CSS_CLASS = 'modal-hidden';
const MEDIUM = "medium";
const SMALL = "small";
const LARGE = "large";
const ERROR_VARIANT = "error";
const WARNING_VARIANT = "warning";

export default class Modal extends LightningElement {
    showModal = false;
    @api
    size;
    @api
    isFollowup;
    @api
    variant = "default";
    
    @api
    set header(value) {
        this.hasHeaderString = value !== '';
        this._headerPrivate = value;
    }
    
    get header() {
        return this._headerPrivate;
    }
    
    get displayDefault() {
        return ((this.variant !== ERROR_VARIANT) && (this.variant !== WARNING_VARIANT));
    }
    
    get displayWarning() {
        return this.variant === WARNING_VARIANT;
    }
    
    get displayError() {
        return this.variant === ERROR_VARIANT;
    }

    get modalClass(){
        let mClasses = "slds-modal slds-fade-in-open";
        if(this.size === SMALL){
            mClasses += " slds-modal_small";
        }else if(this.size === MEDIUM){
            mClasses += " slds-modal_medium";
        }else if(this.size === LARGE){
            mClasses += " slds-modal_large";
        }
        return mClasses;
    }
    get contentClass(){
        let cClasses = "slds-modal__content slds-p-around_medium";
        if(this.isFollowup){
            cClasses += " follow-up";
        }
        return cClasses;
    }
    
    hasHeaderString = false;
    _headerPrivate;
    
    @api show() {
        this.showModal = true;
    }
    
    @api hide() {
        this.showModal = false;
    }

    handleDialogClose() {
        //Let parent know that dialog is closed (mainly by that cross button) so it can set proper variables if needed
        const closedialog = new CustomEvent('closedialog');
        this.dispatchEvent(closedialog);
        this.hide();
    }

    handleSlotTaglineChange() {
        // Only needed in "show" state. If hiding, we're removing from DOM anyway
        // Added to address Issue #344 where querySelector would intermittently return null element on hide
        if (this.showModal === false) {
            return;
        }
        const taglineEl = this.template.querySelector('p');
        taglineEl.classList.remove(CSS_CLASS);
    }

    handleSlotFooterChange() {
        // Only needed in "show" state. If hiding, we're removing from DOM anyway
        // Added to address Issue #344 where querySelector would intermittently return null element on hide
        if (this.showModal === false) {
            return;
        }
        const footerEl = this.template.querySelector('footer');
        footerEl.classList.remove(CSS_CLASS);
    }
}
