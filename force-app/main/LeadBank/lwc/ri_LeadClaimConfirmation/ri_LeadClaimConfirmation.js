/**
 * @description       : Confirmation Modal for Claiming a Lead
 * @author            : Auto-generated
 * @group             : Lead Management
 */
import LightningModal from 'lightning/modal';

export default class Ri_LeadClaimConfirmation extends LightningModal {
    handleConfirm() {
        // Close modal and return true to indicate confirmation
        this.close(true);
    }

    handleCancel() {
        // Close modal and return false to indicate cancellation
        this.close(false);
    }
}

