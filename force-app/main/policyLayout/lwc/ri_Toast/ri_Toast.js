import { LightningElement, api } from 'lwc';

const AUTO_DISMISS_MS = 5000;

export default class RiToast extends LightningElement {
    @api show = false;
    @api variant = 'success'; // 'success' | 'error'
    @api title = '';
    @api message = '';

    _timeoutId = null;
    _lastShow = false;

    renderedCallback() {
        if (this.show && !this._lastShow) {
            this._lastShow = true;
            this._startAutoDismiss();
        }
        if (!this.show) {
            this._lastShow = false;
            this._clearAutoDismiss();
        }
    }

    disconnectedCallback() {
        this._clearAutoDismiss();
    }

    _startAutoDismiss() {
        this._clearAutoDismiss();
        this._timeoutId = setTimeout(() => {
            this._timeoutId = null;
            this.dispatchClose();
        }, AUTO_DISMISS_MS);
    }

    _clearAutoDismiss() {
        if (this._timeoutId) {
            clearTimeout(this._timeoutId);
            this._timeoutId = null;
        }
    }

    handleClose() {
        this._clearAutoDismiss();
        this.dispatchClose();
    }

    dispatchClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    get toastWrapperClass() {
        const v = this.variant === 'error' ? 'error' : 'success';
        return `toast toast_${v}`;
    }

    get isSuccess() {
        return this.variant === 'success';
    }

    get isError() {
        return this.variant === 'error';
    }
}
