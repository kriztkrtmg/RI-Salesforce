/**
 * Form question component for ratingMaster — inline accordion UI.
 * Manages multi-entry form questions (vehicles, drivers, accident violations).
 * Entries render as expandable accordion rows with inline question forms.
 * Cloned logic from platformQuote/quoteQuestionForm with custom UI.
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { configureForRatingMaster, formatCurrency, parseCurrency } from 'c/ri_ratingMasterQuestionUtils';
import getFollowUpQuestions from '@salesforce/apex/RI_RatingMasterController.getFollowUpQuestions';
import getChoicesForDependentQuestion from '@salesforce/apex/RI_RatingMasterController.getChoicesForDependentQuestion';
import getChoicesForTypeahead from '@salesforce/apex/RI_RatingMasterController.getChoicesForTypeahead';
import getAllAssetsByType from '@salesforce/apex/RI_RatingMasterController.getAllAssetsByType';
import populateQuestionsWithAsset from '@salesforce/apex/RI_RatingMasterController.populateQuestionsWithAsset';
import getPolicyData from '@salesforce/apex/RI_RatingMasterController.getPolicyData';
import lookupAssetDetails from '@salesforce/apex/RI_RatingMasterController.lookupAssetDetails';

const PHONE_INPUT_TYPE = 'phone';
const YEAR_INPUT_TYPE = 'year';
const NUMBER_INPUT_TYPES = ['currency', 'integer'];
const TYPEAHEAD_DELAY = 500;
const TYPEAHEAD_MIN_CHARS = 3;

const VEHICLE_QUESTION_ID = 'SAGE_PLAUTO_00001';
const DRIVER_QUESTION_ID = 'SAGE_PLAUTO_00007';
const ACCIDENT_QUESTION_ID = 'SAGE_PLAUTO_00018';

const ASSET_TYPE_CONFIG = {
    [VEHICLE_QUESTION_ID]: {
        assetType: 'Vehicle',
        addLabel: 'Vehicle',
        lookupLabel: 'Lookup Vehicle',
    },
    [DRIVER_QUESTION_ID]: {
        assetType: 'Driver',
        addLabel: 'Driver',
        lookupLabel: 'Lookup Driver',
    },
    [ACCIDENT_QUESTION_ID]: {
        assetType: 'Accident_Violation',
        addLabel: 'Violation',
        lookupLabel: '',
    },
};

export default class Ri_ratingMasterFormQuestion extends LightningElement {
    @api headerApiName;

    // quoteRequestId is exposed as a getter/setter because LWC doesn't guarantee the order
    // in which @api attributes are applied. When the parent renders this component with both
    // `question` and `quote-request-id`, the `question` setter can fire first with
    // quoteRequestId still undefined — causing _loadAssets to short-circuit.
    // The setter below re-kicks the load once both become available.
    _quoteRequestId;
    @api
    get quoteRequestId() {
        return this._quoteRequestId;
    }
    set quoteRequestId(value) {
        const changed = this._quoteRequestId !== value;
        this._quoteRequestId = value;
        if (changed && value && this._question && this.showAssetCards) {
            this._loadAssets();
            this._loadPolicyData();
        }
    }

    _question;
    _initialQuestionList = [];
    _formEntries = new Map(); // Active entries (for quote)
    _manuallyAddedData = new Map(); // Persistence (survives deselect)
    // Entry ID → Salesforce asset ID (Vehicle__c/Driver__c). Only set when the entry
    // was created from a chip pick. Used to thread selectedAssetId through follow-ups
    // so the same asset's field values flow into dependent questions.
    _entryToAsset = new Map();
    _entryCounter = 0;

    @track entries = []; // Array of entry metadata objects for rendering
    @track activeQuestions = []; // Questions for the currently expanded entry
    @track _expandedEntryId = null;
    @track _followUpLoadingMap = {};
    @track _typeaheadResultsMap = {};
    @track isLoadingAssets = false;
    @track lookupEnabled = true;
    @track _lookupChips = []; // Chips shown after lookup

    _assetTypeConfig = null;
    _fetchedAssets = [];
    _policyId = null;
    _typeaheadTimeout;
    // questionId → setTimeout handle. Defers showing choicesLoadError so transient
    // failures rescued by a subsequent successful cascade step don't flash a stale
    // red message before the dropdown finally populates.
    _choicesErrorTimers = new Map();
    _newBlankEntryId = null; // Track if expanded entry is a fresh "Add New" with no saves
    // Snapshot of the expanded entry's stored answers (questionId -> answer),
    // captured before _expandEntry's top-level filter discards follow-up entries.
    // Used to override Phoenix's /follow-up scratchpad bleed — Phoenix returns
    // the LAST-saved vehicle's Year/Make/Model regardless of which entry the
    // user is editing, which silently corrupts the displayed answers.
    _expandedEntryStoredAnswerMap = null;

    disconnectedCallback() {
        // Cancel any pending deferred-error timers so they don't fire after the
        // component unmounts and try to update state on a detached host.
        for (const handle of this._choicesErrorTimers.values()) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            clearTimeout(handle);
        }
        this._choicesErrorTimers.clear();
    }

    // ── Public API ──

    @api
    set question(value) {
        if (!value) return;
        // The parent step's displayQuestions getter deep-clones every question
        // on each render, so this setter fires on every parent re-render with a
        // fresh reference. Only treat that as a real reset when the underlying
        // questionId changes — otherwise the user's local entry state (Add /
        // Remove / unsaved edits) gets wiped every time the parent re-renders
        // for an unrelated reason (e.g. surfacing a validation banner).
        const isFirstOrNewQuestion =
            !this._question || this._question.questionId !== value.questionId;
        this._question = JSON.parse(JSON.stringify(value));
        this._initialQuestionList = (this._question.formQuestions || []).map(
            (q) => JSON.parse(JSON.stringify(q))
        );
        this._assetTypeConfig =
            ASSET_TYPE_CONFIG[this._question.questionId] || null;
        if (isFirstOrNewQuestion) {
            this._initEntries(this._question);
            if (this.showAssetCards) {
                this._loadAssets();
                this._loadPolicyData();
            }
        }
    }

    get question() {
        return this._question;
    }

    // Save and Exit calls these getters without going through Continue's
    // strict validation, so we filter out Incomplete / New pills here. Continue
    // already rejects those via checkValidity, so by the time it reads these
    // getters every entry is Complete — the filter is a no-op on that path.
    _completeEntryIds() {
        return this.entries
            .filter((e) => this._getEntryStatus(e.id) === 'complete')
            .map((e) => e.id);
    }

    @api
    get response() {
        const completeIds = new Set(this._completeEntryIds());
        const completeEntries = [];
        for (const [id, value] of this._formEntries.entries()) {
            if (completeIds.has(id)) {
                completeEntries.push(value);
            }
        }
        this._question.formEntries = completeEntries;
        return this._question;
    }

    @api
    get formEntryMap() {
        const completeIds = new Set(this._completeEntryIds());
        const map = {};
        for (const [id, value] of this._formEntries.entries()) {
            if (!completeIds.has(id)) continue;
            map[id] = Array.isArray(value)
                ? value.map((q) => ({
                      ...q,
                      answer: q.answer != null ? String(q.answer) : q.answer,
                  }))
                : value;
        }
        return map;
    }

    @api
    checkValidity() {
        if (this._formEntries.size === 0) return false;
        return !this.entries.some((e) => {
            const status = this._getEntryStatus(e.id);
            return status === 'incomplete' || status === 'new';
        });
    }

    // Specific reason the section is invalid — empty vs has incomplete pills.
    // The parent surfaces this in its validation banner so the user knows
    // whether to add an entry or finish filling out a partially-entered one.
    @api
    get validationMessage() {
        const label = (this.addLabel || 'entry').toLowerCase();
        if (this._formEntries.size === 0) {
            return `Please add at least one ${label}.`;
        }
        const hasInvalid = this.entries.some((e) => {
            const status = this._getEntryStatus(e.id);
            return status === 'incomplete' || status === 'new';
        });
        if (hasInvalid) {
            return `Please complete or remove incomplete ${label} entries.`;
        }
        return null;
    }

    @api
    reportValidity() {
        if (!this.checkValidity()) {
            const btn = this.template.querySelector('.add-new-btn');
            if (btn) btn.classList.add('invalid');
            return false;
        }
        return true;
    }

    // Parent step's /validations applies failure messages onto its own
    // this.questions tree, but form entries live in _formEntries here — these
    // hooks let the step push messages into our entry state and read labels
    // back out so the top banner can show "Field Name" instead of question IDs.
    @api
    applyValidationFailedMessages(messageMap) {
        const map = messageMap || {};
        const apply = (list) => {
            if (!Array.isArray(list)) return;
            for (const q of list) {
                if (!q) continue;
                if (q.questionId) {
                    q.validationFailedMessage = map[q.questionId] || null;
                }
                if (q.followUps?.length) apply(q.followUps);
            }
        };
        for (const [, qs] of this._formEntries.entries()) {
            apply(qs);
        }
        if (this.activeQuestions?.length) {
            apply(this.activeQuestions);
            this.activeQuestions = [...this.activeQuestions];
        }
    }

    @api
    collectLabelsForQuestionIds(idSet) {
        const out = new Map();
        if (!idSet) return out;
        const walk = (list) => {
            if (!Array.isArray(list)) return;
            for (const q of list) {
                if (q?.questionId && idSet.has(q.questionId) && !out.has(q.questionId)) {
                    out.set(q.questionId, q.label || q.questionId);
                }
                if (q?.followUps?.length) walk(q.followUps);
            }
        };
        for (const [, qs] of this._formEntries.entries()) {
            walk(qs);
        }
        walk(this.activeQuestions);
        walk(this._initialQuestionList);
        return out;
    }

    // ── Computed ──

    get hasEntries() {
        return this.entries.length > 0;
    }

    get addLabel() {
        return this._assetTypeConfig?.addLabel || 'Entry';
    }

    get showAssetCards() {
        return (
            this._assetTypeConfig != null &&
            this._assetTypeConfig.assetType !== 'Accident_Violation'
        );
    }

    // Hide the Fenris button once the account already has lookup-sourced assets —
    // a fresh Fenris call would re-enrich the same records for no benefit.
    get showLookupButton() {
        if (!this.showAssetCards || !this.lookupEnabled) {
            return false;
        }
        return !this._hasLookupSourcedAssets();
    }

    get lookupButtonLabel() {
        return this._assetTypeConfig?.lookupLabel || 'Lookup';
    }

    get isVehicle() {
        return this._assetTypeConfig?.assetType === 'Vehicle';
    }

    get showLookupBanner() {
        return this._lookupChips.length > 0;
    }

    get lookupBannerMessage() {
        const type = (this._assetTypeConfig?.addLabel || 'entry').toLowerCase();
        if (this._hasLookupSourcedAssets()) {
            return `We have found following ${type}s from the lookup. Do you want to add these?`;
        }
        return `Existing ${type}s on this account. Tap to add.`;
    }

    _hasLookupSourcedAssets() {
        return this._fetchedAssets.some((a) => a && a.Lookup_Source__c);
    }

    get displayActiveQuestions() {
        return this.activeQuestions.map((q) => {
            const mapped = JSON.parse(JSON.stringify(q));
            configureForRatingMaster(mapped);
            this._injectTypeaheadResults(mapped);
            this._injectFollowUpLoading(mapped);

            // Filter follow-ups by sequential visibility using directDependentQuestionId.
            // A follow-up is visible if no sibling has directDependentQuestionId pointing to it,
            // OR if the sibling pointing to it has been answered.
            if (mapped.followUps && mapped.followUps.length > 0) {
                mapped.followUps = this._filterVisibleFollowUps(
                    mapped.followUps
                );
                mapped.displayFollowUps = mapped.followUps;
                mapped.hasFollowUps = mapped.followUps.length > 0;
            }

            return mapped;
        });
    }

    /**
     * Filters follow-up questions for sequential visibility.
     * Two gating signals, either is sufficient:
     *   1. Forward: sibling Y has directDependentQuestionId = X → X hidden until Y answered.
     *      (Upstream only sets this on the journey root, e.g. Year.)
     *   2. Backward: X has Y in dependentQuestionIds and Y is a sibling → X hidden until
     *      Y answered. Covers Model/SubModel when directDependentQuestionId isn't set
     *      on every link in the chain.
     */
    _filterVisibleFollowUps(followUps) {
        const siblingById = new Map(followUps.map((q) => [q.questionId, q]));

        // Forward gates from directDependentQuestionId
        const forwardGateParent = new Map(); // childId -> parent sibling
        for (const q of followUps) {
            if (
                q.directDependentQuestionId &&
                siblingById.has(q.directDependentQuestionId)
            ) {
                forwardGateParent.set(q.directDependentQuestionId, q);
            }
        }

        const hasAnswer = (q) => q && q.answer != null && q.answer !== '';

        const visible = followUps.filter((q) => {
            // Forward: another sibling lists this one as its directDependent
            const fwdParent = forwardGateParent.get(q.questionId);
            if (fwdParent && !hasAnswer(fwdParent)) return false;

            // Backward: this question declares sibling(s) it depends on
            if (Array.isArray(q.dependentQuestionIds)) {
                for (const depId of q.dependentQuestionIds) {
                    const dep = siblingById.get(depId);
                    if (dep && !hasAnswer(dep)) return false;
                }
            }
            return true;
        });

        // Recursively apply to nested follow-ups
        for (const q of visible) {
            if (q.followUps && q.followUps.length > 0) {
                q.followUps = this._filterVisibleFollowUps(q.followUps);
                q.displayFollowUps = q.followUps;
                q.hasFollowUps = q.followUps.length > 0;
            }
        }

        return visible;
    }

    /**
     * Enriches entry list with computed display properties.
     */
    get displayEntries() {
        return this.entries.map((e) => {
            const isExpanded = this._expandedEntryId === e.id;
            const status = this._getEntryStatus(e.id);
            return {
                ...e,
                isExpanded,
                status,
                statusLabel:
                    status === 'complete'
                        ? 'Complete'
                        : status === 'incomplete'
                          ? 'Incomplete'
                          : '',
                statusClass:
                    'status-badge ' +
                    (status === 'complete'
                        ? 'complete'
                        : status === 'incomplete'
                          ? 'incomplete'
                          : ''),
                showStatus: status === 'complete' || status === 'incomplete',
                isNew: status === 'new',
                hasData: status !== 'new',
                chevronClass: 'chevron' + (isExpanded ? ' expanded' : ''),
                rowClass: 'entry-row' + (isExpanded ? ' expanded' : ''),
            };
        });
    }

    // ── Init / Resume ──

    _initEntries(question) {
        this.entries = [];
        this._formEntries = new Map();
        this._manuallyAddedData = new Map();
        this._entryToAsset = new Map();
        this._expandedEntryId = null;
        this._entryCounter = 0;

        if (
            question.formEntryMap != null &&
            typeof question.formEntryMap === 'object'
        ) {
            const keys = Array.isArray(question.formEntryMap)
                ? []
                : Object.keys(question.formEntryMap);
            console.log(
                '[FormQuestion] _initEntries: found',
                keys.length,
                'entries in formEntryMap'
            );
            for (const key of keys) {
                const value = question.formEntryMap[key];
                if (!Array.isArray(value) || value.length === 0) {
                    console.warn(
                        '[FormQuestion] _initEntries: skipping entry',
                        key,
                        '- invalid or empty value'
                    );
                    continue;
                }
                const enriched = this._enrichWithTemplate(value);
                const cloned = JSON.parse(JSON.stringify(enriched));
                this._formEntries.set(key, cloned);
                this._manuallyAddedData.set(key, cloned);
                this._entryCounter++;
                this._addEntryRow(key, cloned);
            }
        }
    }

    /**
     * Enriches restored question objects with full template data from _initialQuestionList.
     * Restored entries from _formEntryData may be lightweight (only questionId + answer + display fields).
     * This merges them with the full template so expanded entries have choices, validation, etc.
     */
    _enrichWithTemplate(restoredQuestions) {
        if (
            !this._initialQuestionList ||
            this._initialQuestionList.length === 0
        ) {
            return restoredQuestions;
        }
        const templateMap = new Map(
            this._initialQuestionList.map((q) => [q.questionId, q])
        );
        return restoredQuestions.map((rq) => {
            const template = templateMap.get(rq.questionId);
            if (template) {
                return {
                    ...JSON.parse(JSON.stringify(template)),
                    answer: rq.answer,
                };
            }
            return rq;
        });
    }

    _addEntryRow(id, questions) {
        const label =
            this._buildDisplayLabel(questions) || `New ${this.addLabel}`;
        const subtitle = this._buildSubtitle(questions);
        this.entries = [...this.entries, { id, label, subtitle }];
    }

    _updateEntryRow(id, questions) {
        const label =
            this._buildDisplayLabel(questions) || `New ${this.addLabel}`;
        const subtitle = this._buildSubtitle(questions);
        this.entries = this.entries.map((e) =>
            e.id === id ? { ...e, label, subtitle } : e
        );
    }

    _removeEntryRow(id) {
        this.entries = this.entries.filter((e) => e.id !== id);
    }

    _getEntryStatus(entryId) {
        if (!this._formEntries.has(entryId)) return 'new';
        const questions = this._formEntries.get(entryId);
        const hasAnyAnswer = questions.some(
            (q) => q.answer != null && q.answer !== ''
        );
        if (!hasAnyAnswer) return 'new';
        const requiredMissing = questions.some(
            (q) => q.isRequired && (q.answer == null || q.answer === '')
        );
        return requiredMissing ? 'incomplete' : 'complete';
    }

    _buildDisplayLabel(questions) {
        if (!Array.isArray(questions) || questions.length === 0) return null;
        const cat = questions[0]?.category || '';
        if (cat.includes('DRIVER')) {
            const first = questions.find(
                (q) => q.label === 'First Name'
            )?.answer;
            const last = questions.find((q) => q.label === 'Last Name')?.answer;
            if (first && last) return `${last}, ${first}`;
        }
        const make = questions.find((q) => q.label === 'Make')?.answer;
        const model = questions.find((q) => q.label === 'Model')?.answer;
        if (make && model) return `${make} ${model}`;
        const vin = questions.find((q) => q.label?.includes('VIN'))?.answer;
        if (vin) return vin;
        return null;
    }

    _buildSubtitle(questions) {
        if (!Array.isArray(questions)) return '';
        const vin = questions.find((q) => q.label?.includes('VIN'))?.answer;
        if (vin) return `VIN: ${vin}`;
        return `Add details to this ${(this.addLabel || 'entry').toLowerCase()}`;
    }

    _cleanDisplayName(name) {
        if (!name || typeof name !== 'string') return name || '';
        return name
            .replace(/VIN:\s*/i, '')
            .replace(/\b\d{4},\s*/g, '')
            .replace(/\s{2,}/g, ' ')
            .trim();
    }

    // ── Asset Loading ──

    async _loadAssets() {
        if (!this._assetTypeConfig || !this.quoteRequestId) return;
        this.isLoadingAssets = true;
        try {
            const assets = await getAllAssetsByType({
                quoteRequestId: this.quoteRequestId,
                assetType: this._assetTypeConfig.assetType,
            });
            this._fetchedAssets = assets || [];
            this._lookupChips = this._fetchedAssets.map((a) => ({
                id: a.Id,
                label: this._buildChipLabel(a)
            }));
        } catch (e) {
            console.error('[FormQuestion] Error loading assets:', e);
        } finally {
            this.isLoadingAssets = false;
        }
    }

    _buildChipLabel(asset) {
        const year = asset.Year__c || asset.VRNA__Year__c || '';
        const make = asset.Make__c || asset.VRNA__Make__c || '';
        const model = asset.Model__c || asset.VRNA__Model__c || '';
        if (make) return `${year} ${make} ${model}`.trim().replace(/\s+/g, ' ');
        const first = asset.First_Name__c || asset.VRNA__First_Name__c || '';
        const last = asset.Last_Name__c || asset.VRNA__Last_Name__c || '';
        if (first || last) return `${first} ${last}`.trim();
        return asset.Name || this.addLabel;
    }

    async _loadPolicyData() {
        try {
            const data = await getPolicyData({
                quoteRequestId: this.quoteRequestId,
            });
            if (data?.policyId) this._policyId = data.policyId;
            if (data?.lookupStatus === 'YES') this.lookupEnabled = false;
        } catch (e) {
            console.error('[FormQuestion] Error loading policy data:', e);
        }
    }

    // ── Entry Actions ──

    handleAddNew() {
        // Collapse current if any
        if (this._expandedEntryId) {
            this._collapseCurrentEntry();
        }
        const id = this._nextEntryId();
        const blankQuestions = JSON.parse(
            JSON.stringify(this._initialQuestionList)
        );
        this._formEntries.set(id, blankQuestions);
        this._manuallyAddedData.set(id, blankQuestions);
        this._addEntryRow(id, blankQuestions);
        this._newBlankEntryId = id;
        this._expandEntry(id);
    }

    // Always return an id not already used by an existing entry. Saved keys can
    // arrive as "Vehicle 2", "Entry 1", etc. (prior deletes, Apex policyData
    // reconstruction), and _entryCounter counts restored entries — so a bare
    // counter++ can collide with an existing key and silently overwrite it.
    _nextEntryId() {
        let id;
        do {
            this._entryCounter++;
            id = `${this.addLabel} ${this._entryCounter}`;
        } while (this._formEntries.has(id));
        return id;
    }

    // Phoenix /follow-up returns answers from the QR's current scratchpad,
    // which holds the LAST entered vehicle/driver. For a fresh "Add New" row
    // we don't want those leaking in (Year/Make/Model copied from the prior
    // entry). Strip answers in the followUps tree; choices/templates stay.
    _stripFollowUpAnswers(questions) {
        for (const q of questions) {
            q.answer = null;
            if (q.followUps && q.followUps.length > 0) {
                this._stripFollowUpAnswers(q.followUps);
            }
        }
    }

    handleToggleExpand(event) {
        const entryId = event.currentTarget.dataset.id;
        if (this._expandedEntryId === entryId) {
            this._collapseCurrentEntry();
        } else {
            if (this._expandedEntryId) this._collapseCurrentEntry();
            this._expandEntry(entryId);
        }
    }

    handleEditEntry(event) {
        const entryId = event.currentTarget.dataset.id;
        if (this._expandedEntryId) this._collapseCurrentEntry();
        this._expandEntry(entryId);
    }

    handleDeleteEntry(event) {
        const entryId = event.currentTarget.dataset.id;
        if (this._expandedEntryId === entryId) {
            this._expandedEntryId = null;
            this._expandedEntryStoredAnswerMap = null;
            this.activeQuestions = [];
        }
        this._formEntries.delete(entryId);
        this._manuallyAddedData.delete(entryId);
        this._entryToAsset.delete(entryId);
        this._removeEntryRow(entryId);
        this._newBlankEntryId = null;
    }

    async saveEntryDetails() {
        // Validate required questions — walk visible follow-ups too so
        // Year / Make / One Way Mileage etc. are caught, not just top-level.
        const missingLabels = this._collectMissingRequiredVisible();
        if (missingLabels.length > 0) {
            this.dispatchEvent(
                new CustomEvent('formvalidation', {
                    detail: {
                        message:
                            'Please answer: ' + missingLabels.join(', '),
                    },
                    bubbles: true,
                    composed: true,
                })
            );
            return;
        }

        // Stage the entry into _formEntries before asking the parent to run
        // Phoenix validation — _collectAllCurrentAnswers reads formEntryMap from
        // this getter, so the in-progress entry needs to be visible there or
        // /validations won't see the latest follow-up answers.
        const entryId = this._expandedEntryId;
        const answeredQuestions = this._collectActiveAnswers(
            this.activeQuestions
        );
        const formData = JSON.parse(JSON.stringify(answeredQuestions));
        this._formEntries.set(entryId, formData);

        const ok = await new Promise((resolve) => {
            this.dispatchEvent(
                new CustomEvent('entryvalidate', {
                    detail: { resolve },
                    bubbles: true,
                    composed: true,
                })
            );
        });
        if (!ok) {
            // Parent populated validationFailedMessage on the failed questions
            // (visible via inline qs-field-error). Keep the entry expanded so
            // the user can correct in place.
            return;
        }

        this._manuallyAddedData.set(entryId, formData);
        this._updateEntryRow(entryId, formData);
        this._newBlankEntryId = null;

        this._expandedEntryId = null;
        this._expandedEntryStoredAnswerMap = null;
        this.activeQuestions = [];
        this._followUpLoadingMap = {};
        this._typeaheadResultsMap = {};

        // Clear any prior validation banner now that the pill is saved.
        this.dispatchEvent(
            new CustomEvent('formvalidation', {
                detail: { message: null },
                bubbles: true,
                composed: true,
            })
        );
    }

    _collectMissingRequiredVisible() {
        const missing = [];
        const walk = (questions) => {
            if (!Array.isArray(questions)) return;
            for (const q of questions) {
                if (
                    q.isRequired &&
                    (q.answer == null || q.answer === '')
                ) {
                    missing.push(q.label || q.questionId);
                }
                if (q.followUps && q.followUps.length > 0) {
                    walk(this._filterVisibleFollowUps(q.followUps));
                }
            }
        };
        walk(this.activeQuestions);
        return missing;
    }

    cancelEntry() {
        const entryId = this._expandedEntryId;
        // If it was a brand new blank entry with no saved data, remove it
        if (this._newBlankEntryId === entryId) {
            this._formEntries.delete(entryId);
            this._manuallyAddedData.delete(entryId);
            this._removeEntryRow(entryId);
            this._newBlankEntryId = null;
        }
        this._expandedEntryId = null;
        this._expandedEntryStoredAnswerMap = null;
        this.activeQuestions = [];
        this._followUpLoadingMap = {};
        this._typeaheadResultsMap = {};
    }

    // ── Expand / Collapse Helpers ──

    async _expandEntry(entryId) {
        this._expandedEntryId = entryId;
        this._followUpLoadingMap = {};
        this._typeaheadResultsMap = {};
        this._expandedEntryStoredAnswerMap = null;

        if (this._formEntries.has(entryId)) {
            const stored = this._formEntries.get(entryId);

            // Snapshot every stored answer (including follow-up answers stored
            // as flat extraQ items by Apex restoreFormEntryMap) BEFORE the
            // top-level filter drops them. Used downstream to overwrite
            // Phoenix-scratchpad bleed in _fetchActiveFollowUps.
            const answerMap = new Map();
            const collectAnswers = (list) => {
                if (!Array.isArray(list)) return;
                for (const q of list) {
                    if (q && q.questionId && q.answer != null && q.answer !== '') {
                        answerMap.set(q.questionId, q.answer);
                    }
                    if (q && q.followUps?.length) collectAnswers(q.followUps);
                }
            };
            collectAnswers(stored);
            if (answerMap.size > 0) {
                this._expandedEntryStoredAnswerMap = answerMap;
            }

            this.activeQuestions = JSON.parse(JSON.stringify(stored))
                .filter((q) =>
                    this._initialQuestionList.some(
                        (iq) => iq.questionId === q.questionId
                    )
                )
                .sort(
                    (a, b) =>
                        (a.questionDisplayOrder || 1) -
                        (b.questionDisplayOrder || 1)
                );
        } else {
            this.activeQuestions = JSON.parse(
                JSON.stringify(this._initialQuestionList)
            );
        }

        // Fetch choices for top-level list questions that arrived without inline choices
        await this._fetchMissingChoices(this.activeQuestions);
        // Re-assign to trigger reactivity after in-place choice mutations
        this.activeQuestions = [...this.activeQuestions];

        // Typeahead inputs are uncontrolled — restore their display value from
        // the persisted label (or resolve via code → name) so revisiting an
        // entry doesn't show an empty "Type to search..." field.
        await this._restoreTypeaheadDisplay();

        this._autoLoadActiveFollowUps();
    }

    async _restoreTypeaheadDisplay() {
        const flat = [];
        const collect = (list) => {
            if (!Array.isArray(list)) return;
            for (const q of list) {
                flat.push(q);
                if (q.followUps?.length) collect(q.followUps);
            }
        };
        collect(this.activeQuestions);

        for (const q of flat) {
            if (!q.isTypeAhead || !q.answer) continue;
            if (q.typeaheadDisplay || q.answerLabel) continue;
            try {
                const choices = await getChoicesForTypeahead({
                    quoteRequestId: this.quoteRequestId,
                    questionId: q.questionId,
                    valueTyped: q.answer,
                    useCode: true,
                });
                if (choices && choices.length > 0) {
                    q.typeaheadDisplay = choices[0].name;
                    q.answerLabel = choices[0].name;
                }
            } catch (e) {
                console.error(
                    '[FormQuestion] Failed to resolve typeahead label for',
                    q.questionId,
                    e
                );
            }
        }

        // Defer to next tick so the inputs are mounted before we write .value.
        setTimeout(() => {
            for (const q of flat) {
                if (!q.isTypeAhead) continue;
                const display = q.typeaheadDisplay || q.answerLabel;
                if (!display) continue;
                const input = this.template.querySelector(
                    `input.qs-typeahead-input[data-id="${q.questionId}"]`
                );
                if (input && !input.value) input.value = display;
            }
        }, 0);
    }

    /**
     * Pre-loads choices for dependent questions in a list that already have
     * a controlling parent with an answer (edit/resume scenario).
     * Mirrors quoteFollowupQuestion._preloadFollowupChoices.
     */
    /**
     * Fetches choices from the dedicated choices API for list-type follow-up questions
     * that arrived from the follow-up API with empty choices.
     * Year (root of chain) gets choices with no parent answers.
     * Questions with existing answers get choices based on parent chain.
     */
    async _fetchMissingChoices(questions) {
        if (!questions || questions.length === 0) return;

        // Build set of question IDs gated by directDependentQuestionId.
        // If sibling A has directDependentQuestionId = B, then B is gated —
        // B's choices are fetched via the journey mechanism when A is answered.
        const gatedIds = new Set(
            questions
                .filter((q) => q.directDependentQuestionId)
                .map((q) => q.directDependentQuestionId)
        );

        for (const q of questions) {
            // Skip non-list questions, questions that already have choices, and typeahead
            const isList =
                q.inputType === 'list' ||
                (q.inputType && q.inputType.toLowerCase() === 'list');
            if (!isList || q.isTypeAhead) {
                console.log('[FormQuestion] SKIP (not list or typeahead):', q.questionId, q.inputType);
                continue;
            }
            if (q.choices && q.choices.length > 0 && !q.choicesRequireAPI) {
                console.log('[FormQuestion] SKIP (has choices, no API needed):', q.questionId, q.choices.length);
                continue;
            }

            // Skip questions gated by directDependentQuestionId chain.
            // e.g., Make is gated by Year (Year.directDependentQuestionId = Make),
            // so Make's choices come via _handleActiveJourneyAnswer when Year is answered.
            // Note: dependentQuestionIds is for Phoenix API context (carrier filtering),
            // NOT for UI gating — it should not block fetching.
            if (gatedIds.has(q.questionId)) {
                console.log('[FormQuestion] SKIP (gated by directDependent):', q.questionId);
                continue;
            }

            console.log('[FormQuestion] FETCHING choices for:', q.questionId, q.label);
            try {
                const choices = await getChoicesForDependentQuestion({
                    quoteRequestId: this.quoteRequestId,
                    questionToGetChoicesFor: q.questionId,
                    answeredQuestions: [],
                });
                console.log('[FormQuestion] GOT choices for', q.questionId, ':', choices?.length, choices);
                if (choices && choices.length > 0) {
                    q.choices = choices.map((c) => ({
                        code: c.code,
                        name: c.name,
                    }));
                }
            } catch (e) {
                console.error(
                    '[FormQuestion] Fetch missing choices error for',
                    q.questionId,
                    e
                );
            }
        }
    }

    _collapseCurrentEntry() {
        // Auto-save active questions to preserve partial progress
        if (this._expandedEntryId && this.activeQuestions.length > 0) {
            const formData = JSON.parse(
                JSON.stringify(this._collectActiveAnswers(this.activeQuestions))
            );
            this._formEntries.set(this._expandedEntryId, formData);
            this._manuallyAddedData.set(this._expandedEntryId, formData);
            this._updateEntryRow(this._expandedEntryId, formData);
            this._newBlankEntryId = null;
        }
        this._expandedEntryId = null;
        this._expandedEntryStoredAnswerMap = null;
        this.activeQuestions = [];
    }

    _collectActiveAnswers(questions) {
        const answers = [];
        for (const q of questions) {
            answers.push(q);
            if (q.followUps?.length > 0) {
                answers.push(...this._collectActiveAnswers(q.followUps));
            }
        }
        return answers;
    }

    // ── Fenris Lookup ──

    async handleLookup() {
        this.isLoadingAssets = true;
        try {
            let policyId = this._policyId;
            if (!policyId) {
                const data = await getPolicyData({
                    quoteRequestId: this.quoteRequestId,
                });
                policyId = data?.policyId;
                if (data?.lookupStatus === 'YES') {
                    this.lookupEnabled = false;
                    this.isLoadingAssets = false;
                    return;
                }
            }
            if (policyId) {
                const success = await lookupAssetDetails({ policyId });
                if (success) {
                    await this._loadAssets();
                    this._showToast(
                        'Success',
                        'Lookup completed successfully.',
                        'success'
                    );
                } else {
                    this._showToast(
                        'Notice',
                        'No data found on lookup.',
                        'info'
                    );
                }
            }
        } catch (e) {
            console.error('[FormQuestion] Lookup error:', e);
            this._showToast('Error', 'Lookup failed.', 'error');
        } finally {
            this.lookupEnabled = false;
            this.isLoadingAssets = false;
        }
    }

    async handleAddFromChip(event) {
        const chipId = event.currentTarget.dataset.id;
        if (this._expandedEntryId) this._collapseCurrentEntry();
        this.isLoadingAssets = true;
        try {
            // Apex signature: populateQuestionsWithAsset(quoteRequestId, assetId, questions).
            // Pass a fresh clone of the form template so fillupAnswerToQuestions fills its answers.
            // Returns a wrapper {nickname, displayName, questions} — read .questions from it.
            const templateQuestions = JSON.parse(JSON.stringify(this._initialQuestionList));
            const result = await populateQuestionsWithAsset({
                quoteRequestId: this.quoteRequestId,
                assetId: chipId,
                questions: templateQuestions
            });
            const id = this._nextEntryId();
            const prefilledQuestions = result && Array.isArray(result.questions) ? result.questions : null;
            const questions =
                prefilledQuestions && prefilledQuestions.length > 0
                    ? JSON.parse(JSON.stringify(prefilledQuestions))
                    : templateQuestions;
            this._formEntries.set(id, questions);
            this._manuallyAddedData.set(id, questions);
            this._entryToAsset.set(id, chipId);
            this._addEntryRow(id, questions);
            this._lookupChips = this._lookupChips.filter((c) => c.id !== chipId);
            this._expandEntry(id);
        } catch (e) {
            console.error('[FormQuestion] Error adding from chip:', e);
            this._showToast('Error', 'Failed to pre-fill entry.', 'error');
        } finally {
            this.isLoadingAssets = false;
        }
    }

    // ── Question Input Handlers (inside expanded entry) ──

    /**
     * Native <input type="date"> only opens the picker on the trailing icon.
     * Triggering showPicker() on click makes the whole field clickable to open
     * the calendar — matches the questionnaire UX. Guard for unsupported
     * browsers and disabled inputs.
     */
    handleDateInputClick(event) {
        const input = event.currentTarget;
        if (typeof input?.showPicker !== 'function') return;
        try {
            input.showPicker();
        } catch (e) {
            // Silent — native icon-click still works as fallback.
        }
    }

    handleEntryAnswerChange(event) {
        const questionId = event.currentTarget.dataset.id;
        const value = event.detail?.value ?? event.target.value;
        const question = this._findActiveQuestion(questionId);
        if (question && question.inputType === PHONE_INPUT_TYPE) {
            event.target.value = this._formatPhoneNumber(value);
        }
        if (question && question.inputType === YEAR_INPUT_TYPE) {
            if (!isFinite(value)) {
                event.target.value = value.toString().slice(0, -1);
                return;
            }
        }
        let answer = value;
        if (question && question.inputType === 'currency') {
            // Strip $ / commas before parsing so the user can edit a blur-formatted value.
            answer = parseCurrency(value);
        } else if (question && NUMBER_INPUT_TYPES.includes(question.inputType)) {
            answer = parseFloat(value);
        }
        this._updateActiveQuestionAnswer(questionId, answer);
    }

    // Salesforce-standard currency UX: blurred state shows "$5,000.00"; focused
    // state drops to the raw number so the user can edit without fighting the
    // formatter. We mutate event.target.value directly (instead of going through
    // _updateActiveQuestionAnswer) because the underlying answer hasn't changed yet.
    handleEntryCurrencyFocus(event) {
        const questionId = event.currentTarget.dataset.id;
        const question = this._findActiveQuestion(questionId);
        if (!question) return;
        event.target.value = question.answer != null ? String(question.answer) : '';
    }

    handleEntryCurrencyBlur(event) {
        const questionId = event.currentTarget.dataset.id;
        const question = this._findActiveQuestion(questionId);
        if (!question) return;
        event.target.value = formatCurrency(question.answer);
    }

    stopPropagation(event) {
        event.stopPropagation();
    }

    handleEntryBooleanClick(event) {
        const questionId = event.currentTarget.dataset.id;
        const value = event.currentTarget.dataset.value;
        this._updateActiveQuestionAnswer(questionId, value === 'true');
    }

    handleEntrySelectChange(event) {
        const questionId = event.currentTarget.dataset.id;
        this._updateActiveQuestionAnswer(questionId, event.target.value);
    }

    handleEntryBlur(event) {
        const questionId = event.currentTarget.dataset.id;
        const value = event.target.value;
        const question = this._findActiveQuestion(questionId);
        if (question && question.hasFollowUp && value) {
            this._fetchActiveFollowUps(questionId);
        }
    }

    handleEntryTypeaheadInput(event) {
        const questionId = event.currentTarget.dataset.id;
        const value = event.target.value;
        clearTimeout(this._typeaheadTimeout);
        if (!value || value.length < TYPEAHEAD_MIN_CHARS) {
            this._typeaheadResultsMap = {
                ...this._typeaheadResultsMap,
                [questionId]: [],
            };
            return;
        }
        this._typeaheadTimeout = setTimeout(async () => {
            try {
                const choices = await getChoicesForTypeahead({
                    quoteRequestId: this.quoteRequestId,
                    questionId,
                    valueTyped: value,
                    useCode: false,
                });
                this._typeaheadResultsMap = {
                    ...this._typeaheadResultsMap,
                    [questionId]: (choices || []).map((c) => ({
                        value: c.code,
                        label: c.name,
                    })),
                };
            } catch (e) {
                console.error('[FormQuestion] Typeahead error:', e);
            }
        }, TYPEAHEAD_DELAY);
    }

    handleEntryTypeaheadSelect(event) {
        const questionId = event.currentTarget.dataset.id;
        const value = event.currentTarget.dataset.value;
        const label = event.currentTarget.dataset.label;
        this._typeaheadResultsMap = {
            ...this._typeaheadResultsMap,
            [questionId]: [],
        };
        const input = this.template.querySelector(
            `input.qs-typeahead-input[data-id="${questionId}"]`
        );
        if (input) input.value = label;
        // Persist the display label on the question so re-expanding the pill
        // re-populates the (uncontrolled) input. Without this only the answer
        // code is stored and the input renders blank after a round-trip.
        this._updateActiveQuestionAnswer(questionId, value, {
            answerLabel: label,
            typeaheadDisplay: label,
        });
    }

    // ── Active Question State Management ──

    async _updateActiveQuestionAnswer(questionId, value, extras = {}) {
        let parentWithFollowUp = null;

        this.activeQuestions = this.activeQuestions.map((q) => {
            if (q.questionId === questionId) {
                const updated = q.hasFollowUp
                    ? { ...q, answer: value, validationFailedMessage: null, followUps: [], ...extras }
                    : { ...q, answer: value, validationFailedMessage: null, ...extras };
                if (q.hasFollowUp) parentWithFollowUp = updated;
                return updated;
            }
            if (q.followUps?.length > 0) {
                let fParent = null;
                const updatedFollowUps = q.followUps.map((fq) => {
                    if (fq.questionId === questionId) {
                        const updated = fq.hasFollowUp
                            ? { ...fq, answer: value, validationFailedMessage: null, followUps: [], ...extras }
                            : { ...fq, answer: value, validationFailedMessage: null, ...extras };
                        if (fq.hasFollowUp) fParent = updated;
                        return updated;
                    }
                    if (fq.followUps?.length > 0) {
                        return {
                            ...fq,
                            followUps: fq.followUps.map((fq2) =>
                                fq2.questionId === questionId
                                    ? { ...fq2, answer: value, validationFailedMessage: null, ...extras }
                                    : fq2
                            ),
                        };
                    }
                    return fq;
                });
                if (fParent) parentWithFollowUp = fParent;
                return { ...q, followUps: updatedFollowUps };
            }
            return q;
        });

        // Run follow-up fetch and journey choice fetch SEQUENTIALLY.
        // Both modify this.activeQuestions — running them concurrently causes a race condition.
        if (parentWithFollowUp && value != null && value !== '') {
            await this._fetchActiveFollowUps(parentWithFollowUp.questionId);
        }
        // Always check for journey dependents — uses dependentQuestionIds lookup, not flags
        if (value != null && value !== '') {
            await this._handleActiveJourneyAnswer(questionId);
        }
    }

    _findActiveQuestion(questionId) {
        return this._findInList(this.activeQuestions, questionId);
    }

    _findInList(questions, questionId) {
        for (const q of questions) {
            if (q.questionId === questionId) return q;
            if (q.followUps?.length > 0) {
                const found = this._findInList(q.followUps, questionId);
                if (found) return found;
            }
        }
        return null;
    }

    // ── Follow-up Fetching ──

    async _fetchActiveFollowUps(parentQuestionId, options = {}) {
        const { applyStoredAnswers = false } = options;
        const parent = this._findActiveQuestion(parentQuestionId);
        if (!parent) return;
        this._followUpLoadingMap = {
            ...this._followUpLoadingMap,
            [parentQuestionId]: true,
        };
        try {
            const triggeringQuestion = {
                questionId: parent.questionId,
                answer: parent.answer,
                acordPath: parent.acordPath,
                inputType: parent.inputType,
                hasFormQuestions: false,
                isMultiSelect: parent.isMultiSelect || false,
            };
            const selectedAssetId = this._entryToAsset.get(this._expandedEntryId) || null;
            const followUps = await getFollowUpQuestions({
                quoteRequestId: this.quoteRequestId,
                category: this.headerApiName,
                triggeringQuestionsJson: JSON.stringify([triggeringQuestion]),
                selectedAssetId: selectedAssetId,
            });

            // Sort follow-ups by display order
            const sorted = (followUps || []).sort(
                (a, b) =>
                    (a.questionDisplayOrder || 1) -
                    (b.questionDisplayOrder || 1)
            );

            if (this._newBlankEntryId === this._expandedEntryId) {
                this._stripFollowUpAnswers(sorted);
            } else if (applyStoredAnswers && this._expandedEntryStoredAnswerMap) {
                // Phoenix /follow-up returns answers from its scratchpad (the
                // last-saved vehicle), which is the wrong source of truth when
                // re-expanding an existing entry. Overwrite with the entry's
                // own stored answers captured at expand time so a saved BMW
                // entry stops showing AUDI's Year/Make/Model.
                this._overrideAnswersFromStored(sorted, this._expandedEntryStoredAnswerMap);
            }

            // Fetch missing choices for root-only questions (no dependencies, like Year)
            await this._fetchMissingChoices(sorted);

            // Attach follow-ups with choices populated
            this.activeQuestions = this._attachFollowUps(
                this.activeQuestions,
                parentQuestionId,
                sorted
            );
            this._followUpLoadingMap = {
                ...this._followUpLoadingMap,
                [parentQuestionId]: false,
            };

            if (sorted.length > 0) {
                const preAnswered = sorted.filter(
                    (fq) =>
                        fq.hasFollowUp && fq.answer != null && fq.answer !== ''
                );
                for (const pa of preAnswered) {
                    await this._fetchActiveFollowUps(pa.questionId, { applyStoredAnswers });
                }

                // Cascade choices for prefilled journey parents (directDependentQuestionId
                // chain, e.g. Year→Make→Model→SubModel). Without this, switching method
                // keeps the prefilled Year but leaves Make empty until the user reselects.
                // Preserve existing downstream answers so resume/edit isn't wiped.
                const journeyPreAnswered = sorted.filter(
                    (fq) =>
                        fq.directDependentQuestionId &&
                        fq.answer != null &&
                        fq.answer !== ''
                );
                for (const pa of journeyPreAnswered) {
                    await this._handleActiveJourneyAnswer(pa.questionId, {
                        preserveAnswers: true,
                    });
                }
            }
        } catch (e) {
            console.error('[FormQuestion] Follow-up fetch failed:', e);
            this._followUpLoadingMap = {
                ...this._followUpLoadingMap,
                [parentQuestionId]: false,
            };
        }
    }

    _overrideAnswersFromStored(questions, storedMap) {
        if (!Array.isArray(questions) || !storedMap) return;
        for (const q of questions) {
            if (q && q.questionId && storedMap.has(q.questionId)) {
                q.answer = storedMap.get(q.questionId);
            }
            if (q && q.followUps?.length) {
                this._overrideAnswersFromStored(q.followUps, storedMap);
            }
        }
    }

    _attachFollowUps(questions, parentId, followUps) {
        return questions.map((q) => {
            if (q.questionId === parentId) return { ...q, followUps };
            if (q.followUps?.length > 0)
                return {
                    ...q,
                    followUps: this._attachFollowUps(
                        q.followUps,
                        parentId,
                        followUps
                    ),
                };
            return q;
        });
    }

    async _autoLoadActiveFollowUps() {
        const parentsWithAnswers = this.activeQuestions.filter(
            (q) =>
                q.hasFollowUp &&
                q.answer != null &&
                q.answer !== '' &&
                (!q.followUps || q.followUps.length === 0)
        );
        for (const parent of parentsWithAnswers) {
            await this._fetchActiveFollowUps(parent.questionId, { applyStoredAnswers: true });
        }
    }

    /**
     * Defers setting choicesLoadError on a question. If choices populate (or the
     * question is wiped) before the delay elapses, the error never shows — avoids
     * a red-message flash when EZLynx is slow but ultimately recovers.
     */
    _scheduleChoicesLoadError(questionId, message, retryable = false, delayMs = 2500) {
        if (this._choicesErrorTimers.has(questionId)) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            clearTimeout(this._choicesErrorTimers.get(questionId));
        }
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        const handle = setTimeout(() => {
            this._choicesErrorTimers.delete(questionId);
            // Re-check current state before showing — choices may have populated
            // via another path (typeahead restore, sibling cascade) in the interim.
            const q = this._flattenAllQuestions(this.activeQuestions).find(
                (qx) => qx.questionId === questionId
            );
            const stillEmpty = q && (!q.choices || q.choices.length === 0);
            const stillHasAnswer = q && q.answer != null && q.answer !== '';
            if (stillEmpty && stillHasAnswer) {
                // retryable=true (rater didn't respond) renders a Retry button; false
                // (no matching options) is informational text only — re-calling won't help.
                this.activeQuestions = this._updateQuestionDeep(
                    this.activeQuestions,
                    questionId,
                    (qq) => ({ ...qq, choicesLoadError: message, choicesLoadRetryable: retryable })
                );
            }
        }, delayMs);
        this._choicesErrorTimers.set(questionId, handle);
    }

    // Retry button for a field whose choices failed to load because the rater didn't
    // respond (the retryable case). Replays the dependent-choice fetch via the parent
    // that drives this child, preserving the saved answer so a transient rater outage
    // can recover without losing the value.
    async handleRetryChoices(event) {
        const childId = event.currentTarget?.dataset?.questionId;
        if (!childId) {
            return;
        }
        this._cancelChoicesLoadError(childId);
        this.activeQuestions = this._updateQuestionDeep(
            this.activeQuestions,
            childId,
            (q) => ({ ...q, choicesLoadError: null, choicesLoadRetryable: false })
        );
        const parent = this._flattenAllQuestions(this.activeQuestions).find(
            (q) => q.directDependentQuestionId === childId
        );
        if (parent) {
            await this._handleActiveJourneyAnswer(parent.questionId, { preserveAnswers: true });
        }
    }

    _cancelChoicesLoadError(questionId) {
        if (this._choicesErrorTimers.has(questionId)) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            clearTimeout(this._choicesErrorTimers.get(questionId));
            this._choicesErrorTimers.delete(questionId);
        }
    }

    // ── Journey / Dependent Questions (directDependentQuestionId) ──

    /**
     * When a question with directDependentQuestionId is answered, fetches choices
     * for the NEXT question in the sequence from the choices API.
     *
     * Flow: Year answered → fetch Make choices. Make answered → fetch Model choices. etc.
     *
     * Also clears all downstream questions when a parent answer changes (re-select Year
     * clears Make, Model, SubModel).
     */
    async _handleActiveJourneyAnswer(questionId, { preserveAnswers = false } = {}) {
        const allQuestions = this._flattenAllQuestions(this.activeQuestions);
        const changedQuestion = allQuestions.find(
            (q) => q.questionId === questionId
        );
        if (!changedQuestion || !changedQuestion.directDependentQuestionId)
            return;

        const childId = changedQuestion.directDependentQuestionId;

        // Clear child and all downstream (follow the directDependentQuestionId chain).
        // Skipped when preserveAnswers=true (prefill cascade on resume/method switch)
        // so existing downstream answers aren't wiped.
        if (!preserveAnswers) {
            const idsToClear = new Set();
            let walkId = childId;
            while (walkId) {
                const q = allQuestions.find((aq) => aq.questionId === walkId);
                if (!q || idsToClear.has(walkId)) break;
                idsToClear.add(walkId);
                walkId = q.directDependentQuestionId;
            }
            if (idsToClear.size > 0) {
                // Drop any pending deferred error for each cleared question — its
                // state is about to be reset, so a stale timer would surface the
                // wrong message after the parent change.
                for (const id of idsToClear) {
                    this._cancelChoicesLoadError(id);
                }
                this.activeQuestions = this._updateQuestionsDeep(
                    this.activeQuestions,
                    idsToClear,
                    (q) => ({ ...q, answer: null, choices: [], choicesLoadError: null, choicesLoadRetryable: false })
                );
            }
        }

        // Build answered parents from dependentQuestionIds of the CHILD question.
        // The child's dependentQuestionIds tells us which parent answers the API needs.
        const childQuestion = allQuestions.find(
            (q) => q.questionId === childId
        );
        const answeredParents = [];
        if (childQuestion?.dependentQuestionIds) {
            for (const depId of childQuestion.dependentQuestionIds) {
                const depQ = allQuestions.find((q) => q.questionId === depId);
                if (depQ && depQ.answer != null && depQ.answer !== '') {
                    answeredParents.push({
                        questionId: depQ.questionId,
                        answer: depQ.answer,
                        acordPath: depQ.acordPath,
                        inputType: depQ.inputType,
                    });
                }
            }
        }
        // Also include the changed question itself if not already in the list
        if (!answeredParents.some((p) => p.questionId === questionId)) {
            answeredParents.push({
                questionId: changedQuestion.questionId,
                answer: changedQuestion.answer,
                acordPath: changedQuestion.acordPath,
                inputType: changedQuestion.inputType,
            });
        }

        // Fetch choices for the direct child
        console.log(
            '[FormQuestion] Fetching journey choices for', childId,
            '| triggered by:', changedQuestion?.questionId, '=', changedQuestion?.answer,
            '| child.dependentQuestionIds:', JSON.stringify(childQuestion?.dependentQuestionIds || []),
            '| parents being sent:', answeredParents.map((p) => ({ id: p.questionId, answer: p.answer }))
        );
        try {
            const choices = await getChoicesForDependentQuestion({
                quoteRequestId: this.quoteRequestId,
                questionToGetChoicesFor: childId,
                answeredQuestions: answeredParents,
            });
            const newChoices = (choices || []).map((c) => ({
                code: c.code,
                name: c.name,
            }));
            console.log(
                '[FormQuestion] Journey choices returned for',
                childId,
                '— count:',
                newChoices.length,
                newChoices.length === 0 ? '(empty — Phoenix/EZLynx had no data; see Apex debug log)' : ''
            );
            // Detect "empty result for a saved answer" — the dropdown can't render
            // the stored value because no matching choice came back.
            const childQ = this._flattenAllQuestions(this.activeQuestions).find(
                (q) => q.questionId === childId
            );
            const hasStoredAnswer = childQ && childQ.answer != null && childQ.answer !== '';
            const softFail = newChoices.length === 0 && hasStoredAnswer;
            // Update choices immediately; defer the error so a subsequent successful
            // load (often a sibling cascade step that arrives a moment later) can
            // cancel it before the user ever sees the red message.
            this.activeQuestions = this._updateQuestionDeep(
                this.activeQuestions,
                childId,
                (q) => ({ ...q, choices: newChoices, choicesLoadError: null, choicesLoadRetryable: false })
            );
            if (softFail) {
                // Empty result (not an error) — the rater responded but had no options for
                // the parent value. Informational only; a retry with the same value can't help.
                this._scheduleChoicesLoadError(
                    childId,
                    'No options found for your saved value — recheck the selection above or reload the page.',
                    false
                );
            } else {
                this._cancelChoicesLoadError(childId);
            }
        } catch (e) {
            const msg = e?.body?.message || e?.message || '';
            console.error(
                '[FormQuestion] Journey choices error for',
                childId,
                e
            );
            // Defer the error — if a follow-up retry/cascade succeeds first, no flash.
            this.activeQuestions = this._updateQuestionDeep(
                this.activeQuestions,
                childId,
                (q) => ({ ...q, choices: [] })
            );
            this._scheduleChoicesLoadError(
                childId,
                "Couldn't load options — the rater didn't respond.",
                true
            );
            // Surface the raw Apex error to the console so devs can see retry-exhaustion details.
            if (msg) console.warn('[FormQuestion] Underlying Apex error:', msg);
        }
    }

    /**
     * Flattens the entire question tree (active questions + all nested follow-ups)
     * into a single flat array for dependency lookups.
     */
    _flattenAllQuestions(questions) {
        const result = [];
        const walk = (list) => {
            for (const q of list) {
                result.push(q);
                if (q.followUps?.length > 0) walk(q.followUps);
            }
        };
        walk(questions);
        return result;
    }

    /**
     * Recursively updates a single question at any depth (top-level or follow-up).
     */
    _updateQuestionDeep(questions, targetId, updater) {
        return questions.map((q) => {
            if (q.questionId === targetId) return updater(q);
            if (q.followUps?.length > 0) {
                return {
                    ...q,
                    followUps: this._updateQuestionDeep(
                        q.followUps,
                        targetId,
                        updater
                    ),
                };
            }
            return q;
        });
    }

    /**
     * Recursively updates multiple questions by ID set at any depth.
     */
    _updateQuestionsDeep(questions, targetIds, updater) {
        return questions.map((q) => {
            const updated = targetIds.has(q.questionId) ? updater(q) : q;
            if (updated.followUps?.length > 0) {
                return {
                    ...updated,
                    followUps: this._updateQuestionsDeep(
                        updated.followUps,
                        targetIds,
                        updater
                    ),
                };
            }
            return updated;
        });
    }

    // ── Helpers ──

    _injectTypeaheadResults(q) {
        if (q.isTypeaheadQuestion && this._typeaheadResultsMap[q.questionId]) {
            q.typeaheadResults = this._typeaheadResultsMap[q.questionId];
        }
        if (q.displayFollowUps) {
            q.displayFollowUps.forEach((fq) =>
                this._injectTypeaheadResults(fq)
            );
        }
    }

    _injectFollowUpLoading(q) {
        q.isFollowUpLoading = !!this._followUpLoadingMap[q.questionId];
        if (q.displayFollowUps) {
            q.displayFollowUps.forEach((fq) => this._injectFollowUpLoading(fq));
        }
    }

    _formatPhoneNumber(phoneNumberString) {
        if (!phoneNumberString || typeof phoneNumberString !== 'string')
            return phoneNumberString || '';
        const x = phoneNumberString
            .replace(/\D+/g, '')
            .match(/(\d{0,3})(\d{0,3})(\d{0,4})/);
        return !x[2] ? x[1] : `(${x[1]}) ${x[2]}` + (x[3] ? `-${x[3]}` : ``);
    }

    _showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant, mode: 'dismissable' })
        );
    }
}