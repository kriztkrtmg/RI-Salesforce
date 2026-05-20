import { LightningElement, api, track } from 'lwc';
import getCredentialContext from '@salesforce/apex/RI_RatingMasterController.getCredentialContext';
import saveCredential from '@salesforce/apex/RI_RatingMasterController.saveCredential';
import updateCredential from '@salesforce/apex/RI_RatingMasterController.updateCredential';

export default class RiCredentialModal extends LightningElement {
    @api carrier;
    @api state;
    @api policyType;
    @api mode = 'add';

    _isOpen = false;
    @api
    get isOpen() {
        return this._isOpen;
    }
    set isOpen(value) {
        const next = !!value;
        const wasOpen = this._isOpen;
        this._isOpen = next;
        if (next && !wasOpen) {
            this._reset();
            // Defer to a microtask so sibling @api setters (mode, carrier, state, policyType)
            // have finished applying before we read them in _loadContext().
            Promise.resolve().then(() => {
                if (this._isOpen) {
                    this._loadContext();
                }
            });
        }
    }

    @track username = '';
    @track password = '';
    @track confirmPassword = '';
    @track subcode = '';

    @track usernameLabel = 'Username';
    @track passwordLabel = 'Password';
    @track subcodeLabel = '';
    @track usernameTooltip = '';
    @track passwordTooltip = '';
    @track subcodeTooltip = '';

    @track existingRecordId = null;
    @track isLoadingContext = false;
    @track isSubmitting = false;
    @track formError = '';
    @track errors = {};

    get isEditMode() {
        return this.mode === 'edit';
    }

    get titleAction() {
        return this.isEditMode ? 'Manage Login' : 'Set Login';
    }

    get carrierName() {
        return this.carrier?.carrierName || 'Carrier';
    }

    get submitLabel() {
        return this.isEditMode ? 'Update' : 'Save';
    }

    get submitOverlayTitle() {
        return this.isEditMode ? 'Updating credentials…' : 'Saving credentials…';
    }

    get submitOverlayMessage() {
        const portal = this.carrierName ? `${this.carrierName} portal` : 'the carrier portal';
        return `Verifying with ${portal}. This may take up to a minute — please don’t close this window.`;
    }

    get showSubcode() {
        return !!this.subcodeLabel && this.subcodeLabel.trim() !== '';
    }

    get showConfirmPassword() {
        return true;
    }

    get confirmPasswordLabel() {
        return 'Confirm ' + (this.passwordLabel || 'Password');
    }

    get hasFormError() {
        return !!this.formError;
    }

    get usernameError() { return this.errors?.username || ''; }
    get passwordError() { return this.errors?.password || ''; }
    get confirmPasswordError() { return this.errors?.confirmPassword || ''; }
    get subcodeError() { return this.errors?.subcode || ''; }

    get usernameInputClass() {
        return 'rm-cred__input' + (this.errors?.username ? ' rm-cred__input--error' : '');
    }
    get passwordInputClass() {
        return 'rm-cred__input' + (this.errors?.password ? ' rm-cred__input--error' : '');
    }
    get confirmPasswordInputClass() {
        return 'rm-cred__input' + (this.errors?.confirmPassword ? ' rm-cred__input--error' : '');
    }
    get subcodeInputClass() {
        return 'rm-cred__input' + (this.errors?.subcode ? ' rm-cred__input--error' : '');
    }

    handleUsername(event) {
        this.username = event.target.value;
        this._clearFieldError('username');
    }

    handlePassword(event) {
        this.password = event.target.value;
        this._clearFieldError('password');
        this._clearFieldError('confirmPassword');
    }

    handleConfirmPassword(event) {
        this.confirmPassword = event.target.value;
        this._clearFieldError('confirmPassword');
    }

    handleSubcode(event) {
        this.subcode = event.target.value;
        this._clearFieldError('subcode');
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleCancel() {
        this.handleClose();
    }

    async handleSubmit() {
        if (!this._validate()) {
            return;
        }
        this.isSubmitting = true;
        this.formError = '';
        const payload = {
            recordId: this.existingRecordId || null,
            carrierCode: this.carrier?.carrierCode,
            carrierName: this.carrier?.carrierName,
            state: this.state,
            policyType: this.policyType,
            username: this.username,
            password: this.password,
            subcode: this.subcode || null,
            subcodeLabel: this.subcodeLabel || null
        };
        console.log('[CredentialModal] submitting payload:', JSON.stringify({
            ...payload,
            password: '***',
            carrierObj: this.carrier
        }));
        try {
            if (this.isEditMode) {
                await updateCredential({ payload });
            } else {
                await saveCredential({ payload });
            }
            this.dispatchEvent(new CustomEvent('credentialsaved'));
        } catch (e) {
            console.error('[CredentialModal] save error:', JSON.stringify(e), e);
            const messages = [];
            if (e?.body?.message) messages.push(e.body.message);
            if (Array.isArray(e?.body?.pageErrors)) {
                e.body.pageErrors.forEach(p => p?.message && messages.push(p.message));
            }
            if (Array.isArray(e?.body?.fieldErrors)) {
                e.body.fieldErrors.forEach(f => f?.message && messages.push(f.message));
            }
            if (e?.body?.output?.errors?.length) {
                e.body.output.errors.forEach(o => o?.message && messages.push(o.message));
            }
            if (!messages.length && e?.message) messages.push(e.message);
            this.formError = messages.length
                ? messages.join(' | ')
                : 'Unable to save credentials. Check the browser console for details.';
        } finally {
            this.isSubmitting = false;
        }
    }

    async _loadContext() {
        if (!this.carrier?.carrierCode) {
            console.warn('[CredentialModal] _loadContext skipped — carrier missing', this.carrier);
            return;
        }
        console.log('[CredentialModal] _loadContext params:', {
            mode: this.mode,
            isEditMode: this.isEditMode,
            carrierCode: this.carrier.carrierCode,
            state: this.state,
            policyType: this.policyType
        });
        this.isLoadingContext = true;
        try {
            const ctx = await getCredentialContext({
                carrierCode: this.carrier.carrierCode,
                carrierName: this.carrier.carrierName,
                state: this.state,
                policyType: this.policyType
            });
            console.log('[CredentialModal] _loadContext response:', JSON.stringify(ctx));
            const labels = ctx?.labels || {};
            this.usernameLabel = labels.usernameLabel || 'Username';
            this.passwordLabel = labels.passwordLabel || 'Password';
            this.subcodeLabel = labels.subcodeLabel || '';
            this.usernameTooltip = labels.usernameTooltip || '';
            this.passwordTooltip = labels.passwordTooltip || '';
            this.subcodeTooltip = labels.subcodeTooltip || '';

            if (this.isEditMode && ctx?.existing) {
                this.existingRecordId = ctx.existing.recordId;
                this.username = ctx.existing.username || '';
                this.password = ctx.existing.password || '';
                this.confirmPassword = ctx.existing.password || '';
                this.subcode = ctx.existing.subcode || '';
            } else if (this.isEditMode) {
                console.warn('[CredentialModal] edit mode but no existing record returned by getCredentialContext');
            }
        } catch (e) {
            console.error('[CredentialModal] _loadContext error:', JSON.stringify(e), e);
            this.formError = e?.body?.message || e?.message || 'Unable to load credential details.';
        } finally {
            this.isLoadingContext = false;
        }
    }

    _validate() {
        const errors = {};
        if (!this.username || !this.username.trim()) {
            errors.username = `${this.usernameLabel} is required.`;
        }
        if (!this.password || !this.password.trim()) {
            errors.password = `${this.passwordLabel} is required.`;
        }
        if (this.showConfirmPassword) {
            const label = this.passwordLabel || 'Password';
            if (!this.confirmPassword || !this.confirmPassword.trim()) {
                errors.confirmPassword = `Please confirm the ${label}.`;
            } else if (this.confirmPassword !== this.password) {
                errors.confirmPassword = `${label} entries do not match.`;
            }
        }
        if (this.showSubcode && (!this.subcode || !this.subcode.trim())) {
            errors.subcode = `${this.subcodeLabel} is required.`;
        }
        this.errors = errors;
        return Object.keys(errors).length === 0;
    }

    _clearFieldError(field) {
        if (this.errors && this.errors[field]) {
            const next = { ...this.errors };
            delete next[field];
            this.errors = next;
        }
    }

    _reset() {
        this.username = '';
        this.password = '';
        this.confirmPassword = '';
        this.subcode = '';
        this.usernameLabel = 'Username';
        this.passwordLabel = 'Password';
        this.subcodeLabel = '';
        this.usernameTooltip = '';
        this.passwordTooltip = '';
        this.subcodeTooltip = '';
        this.existingRecordId = null;
        this.formError = '';
        this.errors = {};
        this.isSubmitting = false;
    }
}
