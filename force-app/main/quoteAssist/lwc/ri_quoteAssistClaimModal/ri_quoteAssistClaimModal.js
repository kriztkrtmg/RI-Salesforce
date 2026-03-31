/**
 * @description Claim confirmation modal for Quote Assist pipeline
 * @author      Renegade
 * @group       Quote Assist Pipeline
 */
import { LightningElement, api } from 'lwc';

export default class Ri_quoteAssistClaimModal extends LightningElement {
    _show = false;
    @api
    get show() {
        return this._show;
    }
    set show(value) {
        this._show = value;
        if (value) {
            this.isConfirming = false;
        }
    }

    @api record = null;

    isConfirming = false;

    get confirmButtonLabel() {
        return this.isConfirming ? 'Claiming...' : 'Claim Request';
    }

    handleBackdropClick() {
        if (!this.isConfirming) {
            this.close();
        }
    }

    handleModalClick(event) {
        event.stopPropagation();
    }

    handleCancel() {
        if (!this.isConfirming) {
            this.close();
        }
    }

    handleKeydown(event) {
        if (event.key === 'Escape' && !this.isConfirming) {
            this.close();
        }
    }

    handleConfirm() {
        this.isConfirming = true;
        this.dispatchEvent(
            new CustomEvent('confirm', {
                detail: { quoteAssistId: this.record?.quoteAssistId },
            })
        );
    }

    @api
    reset() {
        this.isConfirming = false;
    }

    close() {
        this.isConfirming = false;
        this.dispatchEvent(new CustomEvent('close'));
    }
}
