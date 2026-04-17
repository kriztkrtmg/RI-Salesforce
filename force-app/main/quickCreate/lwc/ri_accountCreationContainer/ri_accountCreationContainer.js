/**
 * Account Creation Container Component
 *
 * Parent container that manages tab switching between Personal and Commercial
 * account creation forms. Handles communication between parent and child components.
 *
 * @module ri_accountCreationContainer
 * @author Renegade Insurance
 */
import { LightningElement, api, track } from 'lwc';
import { validateFileFormat, parseDocument } from 'c/ri_quickCreateUtils';

// Constants
const TAB_PERSONAL = 'personal';
const TAB_COMMERCIAL = 'commercial';

// Shared fields that persist across both form types
const SHARED_FIELDS = [
    'leadSource',
    'customerAccountId',
    'partnerAccountId',
    'firstName',
    'lastName',
    'streetAddress',
    'city',
    'state',
    'zipCode',
    'country',
    'email',
    'phone',
];

export default class Ri_accountCreationContainer extends LightningElement {
    // =========================================================================
    // PUBLIC API PROPERTIES
    // =========================================================================

    /**
     * Sets the initial active tab
     * @type {string}
     */
    @api
    get initialTab() {
        return this._activeTab;
    }
    set initialTab(value) {
        if (value === TAB_PERSONAL || value === TAB_COMMERCIAL) {
            this._activeTab = value;
        }
    }

    /**
     * Search data from the lookup step to prefill form fields.
     * Expected shape: { searchText, accountName, firstName, lastName }
     * @type {Object}
     */
    @api initialData;

    // =========================================================================
    // TRACKED STATE PROPERTIES
    // =========================================================================

    @track _activeTab = TAB_PERSONAL;
    @track _personalFormState = null;
    @track _commercialFormState = null;

    // Upload state (shared across both form tabs)
    @track uploadState = 'rest';
    @track parsingProgress = 0;
    @track parsingError = null;
    @track isDragOver = false;
    _parsedFileName = '';
    _pendingParsedData = null;
    @track _activePrefillData = null; // reactive property passed to active child form

    // =========================================================================
    // COMPUTED PROPERTIES
    // =========================================================================

    get isPersonalTab() {
        return this._activeTab === TAB_PERSONAL;
    }

    get isCommercialTab() {
        return this._activeTab === TAB_COMMERCIAL;
    }

    get personalFormData() {
        // Saved state takes priority over initial data
        if (this._personalFormState) {
            return { ...this._personalFormState };
        }
        if (!this.initialData) {
            return null;
        }
        const { firstName, lastName } = this._deriveNames();
        return {
            insuredName: this.initialData.accountName || '',
            firstName,
            lastName,
            _isFromSearch: true,
        };
    }

    get commercialFormData() {
        // Saved state takes priority over initial data
        if (this._commercialFormState) {
            return { ...this._commercialFormState };
        }
        if (!this.initialData) {
            return null;
        }
        const { firstName, lastName } = this._deriveNames();
        return {
            businessName: this.initialData.accountName || '',
            firstName,
            lastName,
            _isFromSearch: true,
        };
    }

    get personalPrefillData() {
        if (this._activePrefillData && this._pendingParsedData) {
            return {
                ...this._pendingParsedData.personal,
                _prefillId: this._activePrefillData.timestamp,
            };
        }
        return null;
    }

    get commercialPrefillData() {
        if (this._activePrefillData && this._pendingParsedData) {
            return {
                ...this._pendingParsedData.commercial,
                _prefillId: this._activePrefillData.timestamp,
            };
        }
        return null;
    }

    get personalTabClass() {
        return this._activeTab === TAB_PERSONAL
            ? 'tab-segment tab-segment-active'
            : 'tab-segment tab-segment-inactive';
    }

    get commercialTabClass() {
        return this._activeTab === TAB_COMMERCIAL
            ? 'tab-segment tab-segment-active'
            : 'tab-segment tab-segment-inactive';
    }

    // =========================================================================
    // COMPUTED PROPERTIES - UPLOAD STATE
    // =========================================================================

    get isUploadRest() {
        return this.uploadState === 'rest';
    }
    get isUploadUploading() {
        return this.uploadState === 'uploading';
    }
    get isUploadParsing() {
        return this.uploadState === 'parsing';
    }
    get isUploadCompleting() {
        return this.uploadState === 'completing';
    }
    get isUploadCompleted() {
        return this.uploadState === 'completed';
    }
    get isUploadParsed() {
        return this.uploadState === 'parsed';
    }
    get isUploadFailed() {
        return this.uploadState === 'failed';
    }
    get isUploadPrefilled() {
        return this.uploadState === 'prefilled';
    }

    get parsingProgressStyle() {
        return `width: ${this.parsingProgress}%`;
    }

    get parsingProgressText() {
        return `${this.parsingProgress}%`;
    }

    get parsingStatusMessage() {
        if (this.parsingProgress <= 20) return 'Scanning your document...';
        if (this.parsingProgress <= 50) return 'Organizing the data...';
        return 'Cleaning the results...';
    }

    get parsedFileName() {
        return this._parsedFileName;
    }

    get dropzoneClass() {
        return this.isDragOver
            ? 'upload-dropzone drag-over'
            : 'upload-dropzone';
    }

    // =========================================================================
    // PUBLIC API METHODS
    // =========================================================================

    @api
    getActiveTab() {
        return this._activeTab;
    }

    @api
    switchTab(tabName) {
        if (tabName === TAB_PERSONAL || tabName === TAB_COMMERCIAL) {
            this.saveCurrentFormState();
            this._activeTab = tabName;
            this.dispatchTabChangeEvent(tabName);
        }
    }

    @api
    reset() {
        this._activeTab = TAB_PERSONAL;
        this._personalFormState = null;
        this._commercialFormState = null;
        this.uploadState = 'rest';
        this.parsingProgress = 0;
        this.parsingError = null;
        this._parsedFileName = '';
        this._pendingParsedData = null;
        this._activePrefillData = null;
    }

    // =========================================================================
    // EVENT HANDLERS
    // =========================================================================

    handleTabClick(event) {
        const selectedTab = event.currentTarget.dataset.tab;
        if (selectedTab !== this._activeTab) {
            this.saveCurrentFormState();
            this.transferSharedFields(this._activeTab, selectedTab);
            this._activeTab = selectedTab;
            this.dispatchTabChangeEvent(selectedTab);
        }
    }

    handleAccountCreated(event) {
        event.stopPropagation();
        const detail = { ...event.detail };
        // Include parsed policy data if a document was parsed
        if (this._pendingParsedData) {
            detail.parsedPolicyData = this._pendingParsedData.policy || {};
            detail.hasDocumentParsed = true;
        }
        this.dispatchEvent(
            new CustomEvent('accountcreated', {
                detail,
                bubbles: true,
                composed: true,
            })
        );
    }

    handleFormCancelled(event) {
        event.stopPropagation();
        this.dispatchEvent(
            new CustomEvent('formcancelled', {
                detail: event.detail,
                bubbles: true,
                composed: true,
            })
        );
    }

    // =========================================================================
    // FILE UPLOAD HANDLERS
    // =========================================================================

    handleFileUpload(event) {
        const file = event.target.files[0];
        if (file) {
            const validation = validateFileFormat(file);
            if (validation.isValid) {
                this.parseAndPrefill(file);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    handleDragOver(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = true;
    }

    handleDragLeave(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;
    }

    handleFileDrop(event) {
        event.preventDefault();
        event.stopPropagation();
        this.isDragOver = false;
        const files = event.dataTransfer.files;
        if (files && files.length > 0) {
            const validation = validateFileFormat(files[0]);
            if (validation.isValid) {
                this.parseAndPrefill(files[0]);
            } else {
                this.showFileError(validation.message);
            }
        }
    }

    handleBrowseClick() {
        const fileInput = this.template.querySelector('.file-input');
        if (fileInput) {
            fileInput.click();
        }
    }

    async parseAndPrefill(file) {
        this.parsingError = null;
        this.uploadState = 'uploading';
        this._parsedFileName = file.name;
        this.parsingProgress = 0;
        this._activePrefillData = null;

        // Phase 1: Start simulated progress (0% → random 60-90%)
        const targetHold = Math.floor(Math.random() * 31) + 60; // 60-90
        const holdDuration = Math.random() * 5000 + 3000; // 3s-8s
        this._startSimulatedProgress(targetHold, holdDuration);

        // Actual API call runs in parallel
        const result = await parseDocument(file, (state) => {
            if (state.error) {
                this.parsingError = state.error;
            }
        });

        // Stop simulated progress
        this._stopSimulatedProgress();

        if (!result) {
            this.uploadState = 'failed';
            if (!this.parsingError) {
                this.parsingError = 'Unable to process the document';
            }
            return;
        }

        // Store BOTH personal and commercial data
        this._pendingParsedData = result;

        // Phase 2: Animate from held value → 100% over 1.2s
        await this._animateToComplete();

        // Show checkmark + "Parsing complete" for 800ms
        this.uploadState = 'completed';
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        await new Promise((resolve) => setTimeout(resolve, 800));

        // Now show "Pre-Fill Details" CTA
        this.uploadState = 'parsed';
    }

    _startSimulatedProgress(targetPercent, duration) {
        this.uploadState = 'parsing';
        this.parsingProgress = 0;

        // Build random waypoints for organic, non-uniform progress
        const waypointCount = 5 + Math.floor(Math.random() * 4); // 5-8
        const waypoints = [{ t: 0, v: 0 }];
        for (let i = 1; i < waypointCount; i++) {
            const t = i / waypointCount;
            // Random progress at this time fraction — generally increasing
            // but with varying speed (sometimes fast, sometimes slow)
            const idealV = (t * targetPercent) / 100;
            const jitter = (Math.random() - 0.5) * 0.15;
            const v = Math.max(
                waypoints[i - 1].v + 0.02,
                Math.min(idealV + jitter, 0.95)
            );
            waypoints.push({ t, v });
        }
        waypoints.push({ t: 1, v: 1 });

        const startTime = Date.now();
        const tick = () => {
            const elapsed = Date.now() - startTime;
            const fraction = Math.min(elapsed / duration, 1);

            // Interpolate between waypoints
            let prev = waypoints[0];
            let next = waypoints[waypoints.length - 1];
            for (let i = 1; i < waypoints.length; i++) {
                if (waypoints[i].t >= fraction) {
                    prev = waypoints[i - 1];
                    next = waypoints[i];
                    break;
                }
            }
            const segFraction =
                next.t === prev.t ? 1 : (fraction - prev.t) / (next.t - prev.t);
            const value = prev.v + (next.v - prev.v) * segFraction;

            this.parsingProgress = Math.round(value * targetPercent);
            if (fraction < 1) {
                // eslint-disable-next-line @lwc/lwc/no-async-operation
                this._progressRaf = requestAnimationFrame(tick);
            }
        };
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._progressRaf = requestAnimationFrame(tick);
    }

    _stopSimulatedProgress() {
        if (this._progressRaf) {
            cancelAnimationFrame(this._progressRaf);
            this._progressRaf = null;
        }
    }

    _animateToComplete() {
        return new Promise((resolve) => {
            this.uploadState = 'completing';
            const startValue = this.parsingProgress;
            const startTime = Date.now();
            const duration = 1200; // exactly 1.2s
            const tick = () => {
                const elapsed = Date.now() - startTime;
                const fraction = Math.min(elapsed / duration, 1);
                this.parsingProgress = Math.round(
                    startValue + (100 - startValue) * fraction
                );
                if (fraction < 1) {
                    // eslint-disable-next-line @lwc/lwc/no-async-operation
                    requestAnimationFrame(tick);
                } else {
                    resolve();
                }
            };
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            requestAnimationFrame(tick);
        });
    }

    handlePreFillClick() {
        if (!this._pendingParsedData) return;

        // Setting this triggers reactivity — the child form's
        // documentPrefillData setter will fire and prefill fields
        this._activePrefillData = { timestamp: Date.now() };
        this.uploadState = 'prefilled';
    }

    showFileError(message) {
        this.parsingError = message;
        this.uploadState = 'failed';
    }

    // =========================================================================
    // PRIVATE METHODS
    // =========================================================================

    saveCurrentFormState() {
        if (this._activeTab === TAB_PERSONAL) {
            const form = this.template.querySelector(
                'c-ri_personal-account-form'
            );
            if (form) {
                this._personalFormState = form.getFormData();
            }
        } else if (this._activeTab === TAB_COMMERCIAL) {
            const form = this.template.querySelector(
                'c-ri_commercial-account-form'
            );
            if (form) {
                this._commercialFormState = form.getFormData();
            }
        }
    }

    transferSharedFields(fromTab, toTab) {
        const sourceState =
            fromTab === TAB_PERSONAL
                ? this._personalFormState
                : this._commercialFormState;
        if (!sourceState) {
            return;
        }
        const existingTarget =
            toTab === TAB_PERSONAL
                ? this._personalFormState
                : this._commercialFormState;
        const isFirstSwitch = !existingTarget;
        const targetState = existingTarget || {};

        // Don't carry over firstName/lastName to commercial if they are
        // still search-prefilled (i.e. the user hasn't edited them).
        // Once the user changes them, they drop out of _searchPrefilledFields
        // and will transfer normally.
        const sourceSearchPrefilled = sourceState._searchPrefilledFields || [];
        const sourcePrefilled = sourceState._prefilledFields || [];
        const targetSearchPrefilled = targetState._searchPrefilledFields
            ? [...targetState._searchPrefilledFields]
            : [];
        const targetPrefilled = targetState._prefilledFields
            ? [...targetState._prefilledFields]
            : [];

        // Current form's shared fields always override the target
        SHARED_FIELDS.forEach((field) => {
            if (
                toTab === TAB_COMMERCIAL &&
                (field === 'firstName' || field === 'lastName') &&
                sourceSearchPrefilled.includes(field)
            ) {
                return;
            }
            if (sourceState[field]) {
                targetState[field] = sourceState[field];
                // If source field was edited (no longer prefilled), clear
                // the target's stale prefill indicator for that field
                if (
                    !sourceSearchPrefilled.includes(field) &&
                    !sourcePrefilled.includes(field)
                ) {
                    const sIdx = targetSearchPrefilled.indexOf(field);
                    if (sIdx !== -1) targetSearchPrefilled.splice(sIdx, 1);
                    const pIdx = targetPrefilled.indexOf(field);
                    if (pIdx !== -1) targetPrefilled.splice(pIdx, 1);
                }
            }
        });

        // Sync compound 'address' prefill indicator.
        // Address subfields are transferred individually above, but
        // the prefill indicator is tracked as a single 'address' key.
        if (
            !sourceSearchPrefilled.includes('address') &&
            !sourcePrefilled.includes('address')
        ) {
            const sIdx = targetSearchPrefilled.indexOf('address');
            if (sIdx !== -1) targetSearchPrefilled.splice(sIdx, 1);
            const pIdx = targetPrefilled.indexOf('address');
            if (pIdx !== -1) targetPrefilled.splice(pIdx, 1);
        }

        // Map insuredName (personal) ↔ businessName (commercial)
        if (
            fromTab === TAB_PERSONAL &&
            toTab === TAB_COMMERCIAL &&
            sourceState.insuredName
        ) {
            targetState.businessName = sourceState.insuredName;
            // If insuredName was edited, clear businessName prefill on target
            if (
                !sourceSearchPrefilled.includes('insuredName') &&
                !sourcePrefilled.includes('insuredName')
            ) {
                const sIdx = targetSearchPrefilled.indexOf('businessName');
                if (sIdx !== -1) targetSearchPrefilled.splice(sIdx, 1);
                const pIdx = targetPrefilled.indexOf('businessName');
                if (pIdx !== -1) targetPrefilled.splice(pIdx, 1);
            }
        } else if (
            fromTab === TAB_COMMERCIAL &&
            toTab === TAB_PERSONAL &&
            sourceState.businessName
        ) {
            targetState.insuredName = sourceState.businessName;
            // If businessName was edited, clear insuredName prefill on target
            if (
                !sourceSearchPrefilled.includes('businessName') &&
                !sourcePrefilled.includes('businessName')
            ) {
                const sIdx = targetSearchPrefilled.indexOf('insuredName');
                if (sIdx !== -1) targetSearchPrefilled.splice(sIdx, 1);
                const pIdx = targetPrefilled.indexOf('insuredName');
                if (pIdx !== -1) targetPrefilled.splice(pIdx, 1);
            }
        }

        // Persist updated prefill arrays back to target state
        targetState._searchPrefilledFields = targetSearchPrefilled;
        targetState._prefilledFields = targetPrefilled;

        // On first switch, carry search prefill flag so the target form
        // shows "Prefilled from the search text" styling
        if (isFirstSwitch && this.initialData) {
            targetState._isFromSearch = true;
        }

        if (toTab === TAB_PERSONAL) {
            this._personalFormState = { ...targetState };
        } else {
            this._commercialFormState = { ...targetState };
        }
    }

    /**
     * Derives firstName and lastName from the search text (accountName).
     * Splits on first space: everything before is firstName, remainder is lastName.
     * Falls back to explicit initialData.firstName / lastName if accountName has no space.
     */
    _deriveNames() {
        const accountName = (this.initialData.accountName || '').trim();
        const spaceIdx = accountName.indexOf(' ');
        if (spaceIdx > 0) {
            return {
                firstName: accountName.substring(0, spaceIdx),
                lastName: accountName.substring(spaceIdx + 1).trim(),
            };
        }
        return {
            firstName: this.initialData.firstName || accountName,
            lastName: this.initialData.lastName || '',
        };
    }

    dispatchTabChangeEvent(tabName) {
        this.dispatchEvent(
            new CustomEvent('tabchange', {
                detail: {
                    tab: tabName,
                    isPersonal: tabName === TAB_PERSONAL,
                    isCommercial: tabName === TAB_COMMERCIAL,
                },
            })
        );
    }
}
