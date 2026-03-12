/**
 * Duplicate Account Modal Component
 *
 * Reusable modal that displays duplicate account warnings during
 * account creation. Shows existing account details and allows the user
 * to either go back or select the existing account.
 *
 * @module ri_duplicateAccountModal
 */
import { LightningElement, api } from 'lwc';

export default class Ri_duplicateAccountModal extends LightningElement {
    // =========================================================================
    // PUBLIC API PROPERTIES
    // =========================================================================

    /** @type {boolean} Whether the modal is visible */
    @api show = false;

    /** @type {Array<Object>} Duplicate account records to display */
    @api accounts = [];

    // =========================================================================
    // COMPUTED PROPERTIES
    // =========================================================================

    get firstAccountId() {
        return this.accounts.length > 0 ? this.accounts[0].id : '';
    }

    // =========================================================================
    // EVENT HANDLERS
    // =========================================================================

    handleBackdropClick() {
        this.dispatchClose();
    }

    handleWrapperClick(event) {
        event.stopPropagation();
    }

    handleClose() {
        this.dispatchClose();
    }

    handleSelectAccount(event) {
        const accountId = event.currentTarget.dataset.id;
        const account = this.accounts.find((acc) => acc.id === accountId);
        if (account) {
            this.dispatchEvent(
                new CustomEvent('selectaccount', {
                    detail: {
                        accountId: account.id,
                        accountName: account.name,
                    },
                })
            );
        }
    }

    // =========================================================================
    // PRIVATE METHODS
    // =========================================================================

    dispatchClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}
