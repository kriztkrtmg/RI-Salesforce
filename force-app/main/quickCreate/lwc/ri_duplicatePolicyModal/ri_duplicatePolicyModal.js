/**
 * Duplicate Policy Modal Component
 *
 * Displays a warning when a similar policy already exists on the account.
 * Offers the user the choice to create a new policy or update the existing one.
 *
 * @module ri_duplicatePolicyModal
 */
import { LightningElement, api } from 'lwc';

export default class Ri_duplicatePolicyModal extends LightningElement {
    /** @type {boolean} Whether the modal is visible */
    @api show = false;

    /** @type {Object} Duplicate policy data { policyId, accountName, policyType, effectiveDate, stage } */
    @api policy = null;

    get accountName() {
        return this.policy?.accountName || '-';
    }

    get policyType() {
        return this.policy?.policyType || '-';
    }

    get formattedEffectiveDate() {
        if (!this.policy?.effectiveDate) {
            return '-';
        }
        try {
            const date = new Date(this.policy.effectiveDate + 'T00:00:00');
            return date.toLocaleDateString('en-US', { day: 'numeric', month: 'long', year: 'numeric' });
        } catch (e) {
            return this.policy.effectiveDate;
        }
    }

    get stage() {
        return this.policy?.stage || '-';
    }

    handleBackdropClick() {
        this.dispatchClose();
    }

    handleWrapperClick(event) {
        event.stopPropagation();
    }

    handleClose() {
        this.dispatchClose();
    }

    handleCreateNew() {
        this.dispatchEvent(new CustomEvent('createnew'));
    }

    handleUpdateExisting() {
        this.dispatchEvent(
            new CustomEvent('updateexisting', {
                detail: { policyId: this.policy?.policyId }
            })
        );
    }

    dispatchClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}
