import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { configureForRatingMaster, formatCurrency, parseCurrency } from './questionUtils';
import getQuestionsForCategory from '@salesforce/apex/RI_RatingMasterController.getQuestionsForCategory';
import saveAnswers from '@salesforce/apex/RI_RatingMasterController.saveAnswers';
import getFollowUpQuestions from '@salesforce/apex/RI_RatingMasterController.getFollowUpQuestions';
import getChoicesForDependentQuestion from '@salesforce/apex/RI_RatingMasterController.getChoicesForDependentQuestion';
import getChoicesForTypeahead from '@salesforce/apex/RI_RatingMasterController.getChoicesForTypeahead';
import validateAllHeaders from '@salesforce/apex/RI_RatingMasterController.validateAllHeaders';
import validateAnswers from '@salesforce/apex/RI_RatingMasterController.validateAnswers';

const TYPEAHEAD_DELAY = 500;
const TYPEAHEAD_MIN_CHARS = 3;
const PHONE_INPUT_TYPE = 'phone';
const YEAR_INPUT_TYPE = 'year';
const NUMBER_INPUT_TYPES = ['currency', 'integer'];

export default class Ri_ratingMasterQuestionStep extends LightningElement {
    @api quoteRequestId;
    @api headers = [];
    @api initialHeaderIndex = 0;
    @api isLastPolicy = false;
    // The address the user confirmed for the active policy in the multi-confirmation
    // step. Address-type questions are read-only here, so we render this instead of
    // letting the user re-enter it.
    @api confirmedAddress;

    get submitButtonLabel() {
        return this.isLastPolicy ? 'Submit' : 'Go to Next Policy';
    }

    @track currentHeaderIndex = 0;
    @track questions = [];
    @track isLoading = false;
    @track loadingMessage = 'Loading questions...';
    @track error;

    _typeaheadTimeout;
    _uidCounter = 0;
    @track _typeaheadResultsMap = {}; // _uid → [{value, label}]
    @track _followUpLoadingMap = {}; // _uid → boolean

    connectedCallback() {
        this.currentHeaderIndex = this.initialHeaderIndex || 0;
        if (this.currentHeader) {
            this.loadQuestions();
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: this.currentHeaderIndex } }));
        }
    }

    // ── Computed ──

    get currentHeader() {
        return this.headers[this.currentHeaderIndex] || null;
    }
    get headerLabel() {
        return this.currentHeader?.label || '';
    }
    get headerSubtitle() {
        return (
            'Step ' +
            (this.currentHeaderIndex + 1) +
            ' of ' +
            this.headers.length
        );
    }
    get hasQuestions() {
        return this.questions.length > 0;
    }
    get hasPrevious() {
        return this.currentHeaderIndex > 0;
    }
    get hasNext() {
        return this.currentHeaderIndex < this.headers.length - 1;
    }
    get isLastHeader() {
        return this.currentHeaderIndex === this.headers.length - 1;
    }
    get hasError() {
        return !!this.error;
    }
    get currentHeaderApiName() {
        return this.currentHeader?.apiName || '';
    }

    get displayQuestions() {
        const addressText = this._formatConfirmedAddress();
        return this.questions.map((q) => {
            const mapped = JSON.parse(JSON.stringify(q));
            configureForRatingMaster(mapped);
            this._injectTypeaheadResults(mapped);
            this._injectAddressDisplay(mapped, addressText);
            return mapped;
        });
    }

    _injectAddressDisplay(q, addressText) {
        if (q.isAddress) {
            // Prefer the confirmed address from the multi-confirmation step. On resume
            // (e.g. Flood) confirmedAddress is absent, so format the stored JSON answer
            // instead of dumping the raw object string into the UI (VRNA-12416).
            q.addressDisplayText =
                addressText || this._formatAnswerAddress(q.answer) || q.answer || '';
        }
        if (q.displayFollowUps) {
            q.displayFollowUps.forEach((fq) => this._injectAddressDisplay(fq, addressText));
        }
    }

    _formatConfirmedAddress() {
        return this._formatAddressParts(this.confirmedAddress);
    }

    // Formats an address answer persisted as a JSON string. Accepts both the answer-shape
    // (street/stateCode) and ACORD payload-shape (line1/stateOrProvinceCode) keys.
    _formatAnswerAddress(answer) {
        if (!answer || typeof answer !== 'string') {
            return '';
        }
        let parsed;
        try {
            parsed = JSON.parse(answer);
        } catch (e) {
            return '';
        }
        if (!parsed || typeof parsed !== 'object') {
            return '';
        }
        return this._formatAddressParts({
            street: parsed.street || parsed.line1,
            city: parsed.city,
            state: parsed.state || parsed.stateCode || parsed.stateOrProvinceCode,
            postalCode: parsed.postalCode,
            county: parsed.county
        });
    }

    _formatAddressParts(a) {
        if (!a) {
            return '';
        }
        const cityStateZip = [a.city, [a.state, a.postalCode].filter(Boolean).join(' ').trim()]
            .filter(Boolean)
            .join(', ');
        const county = a.county ? a.county.replace(/county/i, '').trim() : '';
        const countySuffix = county ? `${county} County` : '';
        return [a.street, cityStateZip, countySuffix].filter(Boolean).join(', ');
    }

    _injectTypeaheadResults(q) {
        if (q.isTypeaheadQuestion && this._typeaheadResultsMap[q._uid]) {
            q.typeaheadResults = this._typeaheadResultsMap[q._uid];
        }
        // Inject follow-up loading state — only for questions that can have follow-ups
        q.isFollowUpLoading = !!q.hasFollowUp && !!this._followUpLoadingMap[q._uid];
        if (q.displayFollowUps) {
            q.displayFollowUps.forEach((fq) =>
                this._injectTypeaheadResults(fq)
            );
        }
    }

    // ── Data Loading ──

    async loadQuestions() {
        if (!this.quoteRequestId || !this.currentHeader) {
            return;
        }
        this.isLoading = true;
        this.error = null;
        const headerApiName = this.currentHeader.apiName;
        console.log('[QuestionStep] Loading questions for header:', headerApiName);
        try {
            // Prime: mirror what saveAndNavigate does before fetching questions.
            // saveAnswers with no new answers normalizes JSON_Payload__c (strips any
            // leftover prism-next shape from a prior submit and stamps Last_Stage__c).
            // Without this, direct-resume to a header sometimes shows blank fields that
            // do prefill once the user navigates away and back — Phoenix returns the
            // prefills only after the QR is in canonical shape.
            try {
                await saveAnswers({
                    quoteRequestId: this.quoteRequestId,
                    answeredQuestionsJson: JSON.stringify([]),
                    currentHeaderApiName: headerApiName,
                });
            } catch (primeErr) {
                console.warn('[QuestionStep] Prime saveAnswers failed (non-fatal):', primeErr);
            }
            const result = await getQuestionsForCategory({
                quoteRequestId: this.quoteRequestId,
                category: headerApiName,
            });
            this.questions = this._deduplicateQuestions(result || []);
            this._assignUids(this.questions);
            this._followUpLoadingMap = {};
            console.log(
                '[QuestionStep]',
                headerApiName,
                '— Phoenix returned',
                (result || []).length,
                'questions (after dedupe:',
                this.questions.length,
                '):',
                this.questions.map((q) => ({
                    id: q.questionId,
                    label: q.presentationLabel || q.label,
                    input: q.inputType,
                    answer: q.answer
                }))
            );
        } catch (e) {
            this.error = e.body?.message || e.message;
            this.questions = [];
            console.error('[QuestionStep]', headerApiName, '— question fetch failed:', this.error, e);
        } finally {
            this.isLoading = false;
            this.autoLoadFollowUps()
                .then(() => this._resolveTypeaheadLabels())
                .then(() => this.autoFetchMissingChoices());
        }
    }

    handleRetryLoad() {
        if (this.isLoading) return;
        this.loadQuestions();
    }

    _setTypeaheadDisplayValues() {
        // Run after DOM renders to set initial typeahead input values imperatively
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const inputs = this.template.querySelectorAll('input.qs-typeahead-input');
            inputs.forEach(input => {
                const qId = input.dataset.id;
                const question = this._findQuestion(qId);
                if (question && question.typeaheadDisplay) {
                    input.value = question.typeaheadDisplay;
                }
            });
        }, 0);
    }

    async _resolveTypeaheadLabels() {
        const allQuestions = this._getAllQuestions(this.questions);
        for (const q of allQuestions) {
            if (q.isTypeAhead && q.answer && !q.answerLabel) {
                try {
                    const choices = await getChoicesForTypeahead({
                        quoteRequestId: this.quoteRequestId,
                        questionId: q.questionId,
                        valueTyped: q.answer,
                        useCode: true,
                    });
                    if (choices && choices.length > 0) {
                        q.answerLabel = choices[0].name;
                        q.typeaheadDisplay = choices[0].name;
                    }
                } catch (e) {
                    console.error('[QuestionStep] Failed to resolve typeahead label for', q.questionId, e);
                }
            }
        }
        this._setTypeaheadDisplayValues();
    }

    _getAllQuestions(questions) {
        const result = [];
        for (const q of questions) {
            result.push(q);
            if (q.followUps?.length > 0) {
                result.push(...this._getAllQuestions(q.followUps));
            }
        }
        return result;
    }

    async autoLoadFollowUps() {
        const parentsWithAnswers = this.questions.filter(
            (q) =>
                q.hasFollowUp &&
                q.answer != null &&
                q.answer !== '' &&
                (!q.followUps || q.followUps.length === 0)
        );
        for (const parent of parentsWithAnswers) {
            await this.fetchFollowUps(parent._uid, false);
        }
    }

    /**
     * Fetches choices from the Phoenix choices API for list-type questions
     * that arrived without inline choices from the category endpoint.
     */
    async autoFetchMissingChoices() {
        const allQuestions = this._getAllQuestions(this.questions);
        const needsChoices = allQuestions.filter(
            (q) =>
                q.inputType === 'list' &&
                !q.isTypeAhead &&
                (!q.choices || q.choices.length === 0) &&
                q.questionId
        );
        for (const q of needsChoices) {
            try {
                const choices = await getChoicesForDependentQuestion({
                    quoteRequestId: this.quoteRequestId,
                    questionToGetChoicesFor: q.questionId,
                    answeredQuestions: [],
                });
                if (choices && choices.length > 0) {
                    this.questions = this._setQuestionPropRecursive(
                        this.questions,
                        q._uid,
                        'choices',
                        choices
                    );
                }
            } catch (e) {
                console.error('[QuestionStep] Failed to fetch choices for', q.questionId, e);
            }
        }
    }

    // ── Handlers ──

    handleBooleanClick(event) {
        const uid = event.currentTarget.dataset.id;
        const value = event.currentTarget.dataset.value;
        this._updateQuestionAnswer(uid, value === 'true');
    }

    // ── Multi-select (MULTI_SELECT_CARDS) ──
    // lightning-dual-listbox emits `event.detail.value` as an array of
    // selected option values. Store it as a comma-joined string on the
    // wrapper — the payload builder wraps it back to a JSON array before
    // sending to Phoenix.
    handleMultiSelectChange(event) {
        const uid = event.currentTarget.dataset.id;
        const selected = Array.isArray(event.detail?.value) ? event.detail.value : [];
        this._updateQuestionAnswer(uid, selected.join(','));
    }

    handleAnswerChange(event) {
        const uid = event.currentTarget.dataset.id;
        const value = event.detail?.value ?? event.target.value;

        // Phone formatting
        const question = this._findQuestion(uid);
        if (question && question.inputType === PHONE_INPUT_TYPE) {
            event.target.value = this._formatPhoneNumber(value);
        }
        // Year validation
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
            // Empty / unparseable inputs must become null, not NaN — `validateRequired`
            // checks `answer == null || answer === ''`, and NaN passes both, letting a
            // cleared required number field navigate past the required-field gate.
            if (value === '' || value == null) {
                answer = null;
            } else {
                const parsed = parseFloat(value);
                answer = Number.isNaN(parsed) ? null : parsed;
            }
        }
        this._updateQuestionAnswer(uid, answer);
    }

    // Salesforce-standard currency UX: blurred state shows "$5,000.00"; focused
    // state drops to the raw number so the user can edit without fighting the
    // formatter. We mutate event.target.value directly (instead of going through
    // _updateQuestionAnswer) because the underlying answer hasn't changed yet.
    handleCurrencyFocus(event) {
        const uid = event.currentTarget.dataset.id;
        const question = this._findQuestion(uid);
        if (!question) return;
        event.target.value = question.answer != null ? String(question.answer) : '';
    }

    handleCurrencyBlur(event) {
        const uid = event.currentTarget.dataset.id;
        const question = this._findQuestion(uid);
        if (!question) return;
        event.target.value = formatCurrency(question.answer);
    }

    /**
     * Native <input type="date"> only opens the picker when the user clicks the
     * trailing calendar icon. Anywhere-clickable behavior maps better to the
     * questionnaire UX, so we trigger showPicker() on every input click.
     * showPicker() requires a user gesture (a click qualifies) and is supported
     * in Chrome/Edge 99+, Firefox 101+, Safari 16.4+ — covers all LEX-supported
     * browsers. Guard against unsupported runtimes and disabled inputs.
     */
    handleDateInputClick(event) {
        const input = event.currentTarget;
        if (typeof input?.showPicker !== 'function') return;
        try {
            input.showPicker();
        } catch (e) {
            // showPicker can throw on disabled inputs or outside a user gesture;
            // silent fallback to native icon-click behavior is fine.
        }
    }

    handleAnswerBlur(event) {
        const uid = event.currentTarget.dataset.id;
        const value = event.target.value;
        const question = this._findQuestion(uid);
        if (question && question.hasFollowUp && value) {
            this.fetchFollowUps(question._uid);
        }
    }

    /**
     * Typeahead: debounced search when user types 3+ characters.
     */
    handleTypeaheadInput(event) {
        const uid = event.currentTarget.dataset.id;
        const value = event.target.value;

        // Clear answer when input is emptied
        if (!value) {
            this._updateQuestionAnswer(uid, '');
            const question = this._findQuestion(uid);
            if (question) {
                question.answerLabel = '';
            }
        }

        clearTimeout(this._typeaheadTimeout);
        if (!value || value.length < TYPEAHEAD_MIN_CHARS) {
            this._typeaheadResultsMap = {
                ...this._typeaheadResultsMap,
                [uid]: [],
            };
            return;
        }

        const question = this._findQuestion(uid);
        const apiQuestionId = question?.questionId || uid;
        this._typeaheadTimeout = setTimeout(async () => {
            try {
                const choices = await getChoicesForTypeahead({
                    quoteRequestId: this.quoteRequestId,
                    questionId: apiQuestionId,
                    valueTyped: value,
                    useCode: false,
                });
                this._typeaheadResultsMap = {
                    ...this._typeaheadResultsMap,
                    [uid]: (choices || []).map((c) => ({
                        value: c.code,
                        label: c.name,
                    })),
                };
            } catch (e) {
                console.error('[QuestionStep] Typeahead error:', e);
            }
        }, TYPEAHEAD_DELAY);
    }

    handleTypeaheadSelect(event) {
        const uid = event.currentTarget.dataset.id;
        const value = event.currentTarget.dataset.value;
        const label = event.currentTarget.dataset.label;

        // Clear results
        this._typeaheadResultsMap = {
            ...this._typeaheadResultsMap,
            [uid]: [],
        };
        // Set the input's DOM value directly (uncontrolled input)
        const input = this.template.querySelector(
            `input.qs-typeahead-input[data-id="${uid}"]`
        );
        if (input) {
            input.value = label;
        }
        this._updateQuestionAnswer(uid, value);
        // Store the display label for typeahead persistence
        const question = this._findQuestion(uid);
        if (question) {
            question.answerLabel = label;
            question.typeaheadDisplay = label;
        }
    }

    /**
     * Journey: when a dependent question's answer changes, fetch choices for child.
     */
    async handleJourneyAnswer(uid) {
        const question = this._findQuestion(uid);
        if (!question || !question.childQuestionId) {
            return;
        }

        // Build dependency chain going up
        const answeredDependents = [];
        let trackingQuestion = question;
        while (trackingQuestion) {
            if (trackingQuestion.answer != null) {
                answeredDependents.push({
                    questionId: trackingQuestion.questionId,
                    answer: trackingQuestion.answer,
                    acordPath: trackingQuestion.acordPath,
                    inputType: trackingQuestion.inputType,
                });
            }
            if (trackingQuestion.parentQuestionId) {
                trackingQuestion = this._findByQuestionId(
                    trackingQuestion.parentQuestionId
                );
            } else {
                break;
            }
        }

        console.log(
            '[QuestionStep] Fetching journey choices for',
            question.childQuestionId,
            'with parents:',
            answeredDependents.map((p) => ({ id: p.questionId, answer: p.answer }))
        );
        try {
            const choices = await getChoicesForDependentQuestion({
                quoteRequestId: this.quoteRequestId,
                questionToGetChoicesFor: question.childQuestionId,
                answeredQuestions: answeredDependents,
            });
            const mappedChoices = (choices || []).map((c) => ({
                code: c.code,
                name: c.name,
            }));
            console.log(
                '[QuestionStep] Journey choices returned for',
                question.childQuestionId,
                '— count:',
                mappedChoices.length,
                mappedChoices.length === 0 ? '(empty — Phoenix/EZLynx had no data; see Apex debug log)' : ''
            );
            // Update child question's choices
            this.questions = this.questions.map((q) => {
                if (q.questionId === question.childQuestionId) {
                    return {
                        ...q,
                        choices: mappedChoices,
                        answer: null, // Clear stale answer
                    };
                }
                return q;
            });
        } catch (e) {
            console.error('[QuestionStep] Journey choices error:', e);
        }
    }

    // ── Core Question Update ──

    _updateQuestionAnswer(uid, value) {
        let parentWithFollowUp = null;
        let journeyQuestion = null;

        this.questions = this.questions.map((q) => {
            if (q._uid === uid) {
                const updated = q.hasFollowUp
                    ? { ...q, answer: value, validationFailedMessage: null, followUps: [] }
                    : { ...q, answer: value, validationFailedMessage: null };
                if (q.hasFollowUp) parentWithFollowUp = updated;
                if (q.hasDependentQuestion) journeyQuestion = updated;
                return updated;
            }
            // Check nested follow-ups (one level)
            if (q.followUps && q.followUps.length > 0) {
                let followUpParent = null;
                let followUpJourney = null;
                const updatedFollowUps = q.followUps.map((fq) => {
                    if (fq._uid === uid) {
                        const updated = fq.hasFollowUp
                            ? { ...fq, answer: value, validationFailedMessage: null, followUps: [] }
                            : { ...fq, answer: value, validationFailedMessage: null };
                        if (fq.hasFollowUp) followUpParent = updated;
                        if (fq.hasDependentQuestion) followUpJourney = updated;
                        return updated;
                    }
                    // Check 2nd-level follow-ups
                    if (fq.followUps && fq.followUps.length > 0) {
                        return {
                            ...fq,
                            followUps: fq.followUps.map((fq2) =>
                                fq2._uid === uid
                                    ? { ...fq2, answer: value, validationFailedMessage: null }
                                    : fq2
                            ),
                        };
                    }
                    return fq;
                });
                if (followUpParent) parentWithFollowUp = followUpParent;
                if (followUpJourney) journeyQuestion = followUpJourney;
                return { ...q, followUps: updatedFollowUps };
            }
            return q;
        });

        if (parentWithFollowUp && value != null && value !== '') {
            this.fetchFollowUps(parentWithFollowUp._uid);
        }
        if (journeyQuestion && value != null && value !== '') {
            this.handleJourneyAnswer(journeyQuestion._uid);
        }
    }

    // ── Follow-up Fetching ──

    async fetchFollowUps(parentUid, saveFirst = true) {
        const parent = this._findQuestion(parentUid);
        if (!parent) return;

        this._followUpLoadingMap = {
            ...this._followUpLoadingMap,
            [parentUid]: true,
        };

        try {
            if (saveFirst) {
                const allAnswers = this._collectAllCurrentAnswers();
                await saveAnswers({
                    quoteRequestId: this.quoteRequestId,
                    answeredQuestionsJson: JSON.stringify(allAnswers),
                    currentHeaderApiName: this.currentHeader.apiName,
                });
            }

            // Send triggering question as RI_RMQuestionWrapper to Apex (uses questionId for API)
            const triggeringQuestion = {
                questionId: parent.questionId,
                answer: parent.answer,
                acordPath: parent.acordPath,
                inputType: parent.inputType,
                hasFormQuestions: false,
                isMultiSelect: parent.isMultiSelect || false,
            };

            const followUps = await getFollowUpQuestions({
                quoteRequestId: this.quoteRequestId,
                category: this.currentHeader.apiName,
                triggeringQuestionsJson: JSON.stringify([triggeringQuestion]),
                selectedAssetId: null,
            });

            // Exclude questions already displayed in the question tree to prevent
            // duplicates. The Phoenix follow-up API may return all visible questions
            // for the category, not just the new follow-ups for the triggering question.
            const existingIds = new Set();
            for (const q of this._getAllQuestions(this.questions)) {
                if (q.questionId) existingIds.add(q.questionId);
            }
            const filtered = (followUps || []).filter(
                (fq) => !existingIds.has(fq.questionId)
            );

            // Assign UIDs to newly fetched follow-ups
            this._assignUids(filtered);

            // Attach follow-ups — works at any nesting level
            this.questions = this._attachFollowUps(
                this.questions,
                parentUid,
                filtered
            );
            this._followUpLoadingMap = {
                ...this._followUpLoadingMap,
                [parentUid]: false,
            };

            // Auto-load follow-ups of follow-ups that already have answers
            if (filtered.length > 0) {
                const preAnswered = filtered.filter(
                    (fq) =>
                        fq.hasFollowUp && fq.answer != null && fq.answer !== ''
                );
                for (const pa of preAnswered) {
                    await this.fetchFollowUps(pa._uid, false);
                }
            }
        } catch (e) {
            console.error('[QuestionStep] Follow-up fetch failed:', e);
            this._followUpLoadingMap = {
                ...this._followUpLoadingMap,
                [parentUid]: false,
            };
        }
    }

    _attachFollowUps(questions, parentUid, followUps) {
        return questions.map((q) => {
            if (q._uid === parentUid) {
                return { ...q, followUps: followUps };
            }
            if (q.followUps && q.followUps.length > 0) {
                return {
                    ...q,
                    followUps: this._attachFollowUps(
                        q.followUps,
                        parentUid,
                        followUps
                    ),
                };
            }
            return q;
        });
    }

    // ── Answer Collection (recursive) ──

    _collectAllCurrentAnswers() {
        const answers = this._collectAnswersFromList(this.questions);

        // Collect form entries from form question components. Always include
        // the form question — even when the user has removed every entry — so
        // Apex can clear the section in JSON_Payload__c. Without this, Remove
        // + Save and Exit drops the empty form silently and the deleted pills
        // come back on resume.
        const formComponents = this.template.querySelectorAll(
            'c-ri_rating-master-form-question'
        );
        for (const formComp of formComponents) {
            const response = formComp.response;
            if (response && Array.isArray(response.formEntries)) {
                answers.push({
                    questionId: response.questionId,
                    acordPath: response.acordPath,
                    inputType: response.inputType,
                    hasFormQuestions: true,
                    formEntries: response.formEntries,
                    formEntryMap: formComp.formEntryMap,
                    isMultiSelect: false,
                });
            }
        }

        return answers;
    }

    _collectAnswersFromList(questions) {
        const answers = [];
        for (const q of questions) {
            // Emit every question that has an acordPath so cleared answers reach
            // Apex as an explicit null and can be deleted from JSON_Payload__c.
            // Otherwise the stale value persists and downstream validators
            // (Phoenix /validations, validateAllHeaders) pass against old data.
            if (q.acordPath) {
                let normalized;
                const isAddress =
                    (q.inputType || '').toLowerCase() === 'address';
                if (isAddress && this.confirmedAddress) {
                    // Readonly address: the UI shows confirmedAddress but never
                    // binds it to q.answer, so without this the address gets
                    // emitted as null and Apex clearPath() wipes it from
                    // JSON_Payload__c. Stringify with the keys the Apex address
                    // converter expects.
                    const a = this.confirmedAddress;
                    normalized = JSON.stringify({
                        street: a.street || '',
                        city: a.city || '',
                        stateCode: a.state || a.stateCode || '',
                        postalCode: a.postalCode || '',
                        county: a.county || ''
                    });
                } else {
                    const raw =
                        typeof q.answer === 'string'
                            ? q.answer.trim()
                            : q.answer;
                    normalized =
                        raw === '' || raw === undefined ? null : raw;
                }
                answers.push({
                    questionId: q.questionId,
                    answer: normalized,
                    acordPath: q.acordPath,
                    inputType: q.inputType,
                    hasFormQuestions: false,
                    isMultiSelect: q.isMultiSelect || false,
                    relatedSubheaderCode: q.relatedSubheaderCode || null,
                });
            }
            if (q.followUps?.length > 0) {
                answers.push(...this._collectAnswersFromList(q.followUps));
            }
        }
        return answers;
    }

    // ── Navigation ──

    async handleNext() {
        if (this.hasNext) {
            const nextIndex = this.currentHeaderIndex + 1;
            await this.saveAndNavigate(
                this.headers[nextIndex]?.apiName,
                nextIndex
            );
        }
    }

    async handlePrevious() {
        if (this.hasPrevious) {
            const prevIndex = this.currentHeaderIndex - 1;
            await this.saveAndNavigateWithoutValidation(
                this.headers[prevIndex]?.apiName,
                prevIndex
            );
        }
    }

    @api
    async navigateToHeader(targetIndex) {
        if (this.isLoading || targetIndex < 0 || targetIndex >= this.headers.length || targetIndex === this.currentHeaderIndex) return;
        const isForward = targetIndex > this.currentHeaderIndex;
        if (isForward) {
            await this.saveAndNavigate(this.headers[targetIndex].apiName, targetIndex);
        } else {
            await this.saveAndNavigateWithoutValidation(this.headers[targetIndex].apiName, targetIndex);
        }
    }

    async saveAndNavigateWithoutValidation(nextCategory, nextIndex) {
        this.isLoading = true;
        this.error = null;
        try {
            const answeredQuestions = this._collectAllCurrentAnswers();
            await saveAnswers({
                quoteRequestId: this.quoteRequestId,
                answeredQuestionsJson: JSON.stringify(answeredQuestions),
                currentHeaderApiName: nextCategory,
            });
            const result = await getQuestionsForCategory({
                quoteRequestId: this.quoteRequestId,
                category: nextCategory,
            });
            this.currentHeaderIndex = nextIndex;
            this.questions = this._deduplicateQuestions(result || []);
            this._assignUids(this.questions);
            this._followUpLoadingMap = {};
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: nextIndex } }));
        } catch (e) {
            this.error = e.body?.message || e.message;
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: this.currentHeaderIndex } }));
        } finally {
            this.isLoading = false;
            this.autoLoadFollowUps()
                .then(() => this._resolveTypeaheadLabels())
                .then(() => this.autoFetchMissingChoices());
        }
    }

    async saveAndNavigate(nextCategory, nextIndex) {
        if (!this.validateRequired()) {
            // Revert sidebar to current header
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: this.currentHeaderIndex } }));
            return;
        }

        // Phase 1 — Phoenix-side rule check. Wrapped in its own loading state so
        // the user sees a spinner during the callout, but kept OUT of the navigation
        // try/finally below — that finally calls autoLoadFollowUps(), which would
        // otherwise re-spin the propagation-question loaders for every still-valid
        // answer when validation fails.
        const answeredQuestions = this._collectAllCurrentAnswers();
        this.isLoading = true;
        this.error = null;
        let phoenixOk = false;
        try {
            phoenixOk = await this._validateAnswersWithPhoenix(answeredQuestions, nextCategory);
        } finally {
            // On failure clear the spinner so inline errors are visible. On success
            // we leave it true and Phase 2 takes over — avoids a flicker.
            if (!phoenixOk) this.isLoading = false;
        }
        if (!phoenixOk) {
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: this.currentHeaderIndex } }));
            return;
        }

        // Phase 2 — save + fetch next category. autoLoadFollowUps in the finally
        // is correct here: we're navigating, so the new category's propagation
        // questions legitimately need to load their follow-ups.
        try {
            await saveAnswers({
                quoteRequestId: this.quoteRequestId,
                answeredQuestionsJson: JSON.stringify(answeredQuestions),
                currentHeaderApiName: nextCategory,
            });
            const result = await getQuestionsForCategory({
                quoteRequestId: this.quoteRequestId,
                category: nextCategory,
            });
            this.currentHeaderIndex = nextIndex;
            this.questions = this._deduplicateQuestions(result || []);
            this._assignUids(this.questions);
            this._followUpLoadingMap = {};
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: nextIndex } }));
        } catch (e) {
            this.error = e.body?.message || e.message;
            this._scrollErrorIntoView();
            // Revert sidebar on error
            this.dispatchEvent(new CustomEvent('headerchange', { detail: { index: this.currentHeaderIndex } }));
        } finally {
            this.isLoading = false;
            this.autoLoadFollowUps()
                .then(() => this._resolveTypeaheadLabels())
                .then(() => this.autoFetchMissingChoices());
        }
    }

    handleBackButton() {
        if (this.hasPrevious) {
            this.handlePrevious();
        } else {
            this.dispatchEvent(new CustomEvent('back'));
        }
    }

    async handleSaveAndExit() {
        this.isLoading = true;
        this.error = null;
        try {
            const answeredQuestions = this._collectAllCurrentAnswers();
            await saveAnswers({
                quoteRequestId: this.quoteRequestId,
                answeredQuestionsJson: JSON.stringify(answeredQuestions),
                currentHeaderApiName: this.currentHeader.apiName,
            });
        } catch (e) {
            console.error('[RatingMaster] Save and Exit save failed', e);
        } finally {
            this.isLoading = false;
            this.dispatchEvent(new CustomEvent('saveandexit'));
        }
    }

    async handleSubmit() {
        if (!this.validateRequired()) return;
        // Phase 1 — Phoenix-side rule check before final save+submit. Must precede
        // saveAnswers (DML). Wrapped so the user sees a spinner during the callout.
        const answeredQuestions = this._collectAllCurrentAnswers();
        this.isLoading = true;
        this.error = null;
        let phoenixOk = false;
        try {
            phoenixOk = await this._validateAnswersWithPhoenix(
                answeredQuestions,
                this.currentHeader?.apiName || ''
            );
        } finally {
            if (!phoenixOk) this.isLoading = false;
        }
        if (!phoenixOk) return;

        try {
            // Save final answers (already collected above for the validation call)
            await saveAnswers({
                quoteRequestId: this.quoteRequestId,
                answeredQuestionsJson: JSON.stringify(answeredQuestions),
                currentHeaderApiName: this.currentHeader.apiName,
            });

            // TODO: Re-enable all-headers validation after testing
            // const allApiNames = this.headers.map(h => h.apiName);
            // const incompleteHeaders = await validateAllHeaders({
            //     quoteRequestId: this.quoteRequestId,
            //     headerApiNamesJson: JSON.stringify(allApiNames),
            // });
            //
            // if (incompleteHeaders && incompleteHeaders.length > 0) {
            //     const headerMap = {};
            //     this.headers.forEach(h => { headerMap[h.apiName] = h.label; });
            //     const labels = incompleteHeaders.map(api => headerMap[api] || api);
            //     this.error = 'Please complete all required questions in: ' + labels.join(', ');
            //     return;
            // }

            // Dispatch submit event — parent will handle Prism API call
            this.dispatchEvent(
                new CustomEvent('submit', {
                    detail: { quoteRequestId: this.quoteRequestId },
                })
            );
        } catch (e) {
            this.error = e.body?.message || e.message;
            this._scrollErrorIntoView();
        } finally {
            this.isLoading = false;
        }
    }

    // Handles per-pill Save Details validation bubbled up from the form
    // question component. detail.message null clears the banner once the
    // pill saves cleanly. We reuse the same scroll-to-top affordance as
    // validateRequired() so the user always sees the banner.
    handleFormValidation(event) {
        const msg = event?.detail?.message;
        this.error = msg || null;
        if (msg) {
            this._scrollErrorIntoView();
        }
    }

    // Save Details on a vehicle/driver pill: run Phoenix /validations against
    // the entry's answers before letting the form component collapse the pill.
    // The form component awaits detail.resolve(boolean); on false it keeps the
    // entry expanded so inline qs-field-error messages stay visible.
    handleEntryValidate(event) {
        const resolve = event?.detail?.resolve;
        if (typeof resolve !== 'function') return;
        (async () => {
            this.loadingMessage = 'Validating...';
            this.isLoading = true;
            try {
                const answeredQuestions = this._collectAllCurrentAnswers();
                const category = this.currentHeader?.apiName || '';
                const ok = await this._validateAnswersWithPhoenix(
                    answeredQuestions,
                    category
                );
                resolve(ok);
            } catch (e) {
                console.warn('[RatingMaster] entry validate failed; allowing save', e);
                resolve(true);
            } finally {
                this.isLoading = false;
                this.loadingMessage = 'Loading questions...';
            }
        })();
    }

    // ── Validation ──

    validateRequired() {
        const skipTypes = new Set(['address', 'form']);
        const missing = [];
        this._findMissingRequired(this.questions, skipTypes, missing);

        // Validate form question components — each must have at least one entry
        // and no Incomplete / unsaved-blank pills. The form component reports
        // its own validationMessage so the banner can distinguish "empty" from
        // "incomplete" instead of always saying "add at least one entry".
        const formComponents = this.template.querySelectorAll(
            'c-ri_rating-master-form-question'
        );
        let formValid = true;
        const formMessages = [];
        for (const formComp of formComponents) {
            if (!formComp.checkValidity()) {
                formComp.reportValidity();
                if (formComp.validationMessage) {
                    formMessages.push(formComp.validationMessage);
                }
                formValid = false;
            }
        }

        if (missing.length > 0 || !formValid) {
            const parts = [];
            if (missing.length > 0) {
                parts.push(
                    'Please answer all required fields: ' +
                        missing.map((q) => q.label).join(', ')
                );
            }
            if (!formValid) {
                parts.push(
                    formMessages.length > 0
                        ? formMessages.join(' ')
                        : 'Please add at least one entry for each form section.'
                );
            }
            this.error = parts.join(' ');
            this._scrollErrorIntoView();
            return false;
        }
        this.error = null;
        return true;
    }

    /**
     * Scrolls the actual scrollable ancestor to top so the error banner is visible
     * after the user clicks Continue from deep in the form. We can't rely on
     * scrollIntoView here because Salesforce LEX nests this component inside
     * several parent containers and the browser's auto-scroll-container detection
     * picks the wrong one (often a non-scrolling inner div). Explicit walk-up:
     * find the first ancestor with overflow-y auto/scroll AND actual overflow,
     * then scrollTo({top: 0}) on it. Crosses shadow boundaries via .host.
     * Also fires a composed/bubbling event so a slotting modal (popupModal via
     * ri_ratingMasterFlow) can scroll its own .modal-content — that container
     * lives off our parent chain and the walk-up cannot reach it.
     * setTimeout(0) lets LWC re-render materialize the banner before we measure.
     */
    _scrollErrorIntoView() {
        // Notify any slotting container (e.g. popupModal) to scroll itself.
        this.dispatchEvent(new CustomEvent('scrolltotop', {
            bubbles: true,
            composed: true
        }));
        setTimeout(() => {
            let el = this.template.host;
            while (el) {
                const styles = window.getComputedStyle(el);
                const overflowY = styles.overflowY;
                const isScrollable =
                    (overflowY === 'auto' || overflowY === 'scroll') &&
                    el.scrollHeight > el.clientHeight;
                if (isScrollable) {
                    el.scrollTo({ top: 0, behavior: 'smooth' });
                    return;
                }
                if (el.parentElement) {
                    el = el.parentElement;
                } else if (el.parentNode && el.parentNode.host) {
                    el = el.parentNode.host;
                } else {
                    break;
                }
            }
            // Fallback: window itself is the scroll container
            window.scrollTo({ top: 0, behavior: 'smooth' });
        }, 0);
    }

    _findMissingRequired(questions, skipTypes, missing) {
        for (const q of questions) {
            if (
                q.isRequired &&
                (q.answer == null || q.answer === '') &&
                !skipTypes.has((q.inputType || '').toLowerCase())
            ) {
                missing.push(q);
            }
            if (q.followUps?.length > 0) {
                this._findMissingRequired(q.followUps, skipTypes, missing);
            }
        }
    }

    /**
     * Posts the user's latest answers to Phoenix /validations and decorates
     * this.questions with validationFailedMessage on each failed item. Returns
     * true if all answers passed (caller proceeds), false if any failed (caller
     * aborts). Network failures are non-blocking — log + return true so a flaky
     * /validations doesn't strand the user.
     */
    async _validateAnswersWithPhoenix(answeredQuestions, category) {
        let response;
        try {
            response = await validateAnswers({
                quoteRequestId: this.quoteRequestId,
                category: category || '',
                answeredQuestionsJson: JSON.stringify(answeredQuestions),
            });
        } catch (e) {
            console.warn('[RatingMaster] /validations callout failed; allowing save', e);
            return true;
        }

        const messageMap = {};
        this._collectFailureMessages(response, messageMap);
        this._clearValidationFailedMessages(this.questions);

        const formComponents = this.template.querySelectorAll(
            'c-ri_rating-master-form-question'
        );

        if (Object.keys(messageMap).length === 0) {
            this.questions = [...this.questions]; // re-render to clear stale errors
            for (const formComp of formComponents) {
                formComp.applyValidationFailedMessages({});
            }
            this.error = null;
            return true;
        }

        this._applyValidationFailedMessages(this.questions, messageMap);
        this.questions = [...this.questions];
        for (const formComp of formComponents) {
            formComp.applyValidationFailedMessages(messageMap);
        }

        // Top banner mirrors the required-field summary: short, directive, lists
        // the offending field labels so the user sees what to fix without hunting.
        // Per-field Phoenix messages still render inline below each input.
        const failedIds = new Set(Object.keys(messageMap));
        const labelByQuestionId = new Map();
        this._collectLabelsForQuestionIds(this.questions, failedIds, labelByQuestionId);
        // Form-question entries live inside the child component's private state,
        // so labels for IDs like SAGEPL1019 (a follow-up inside a vehicle entry)
        // aren't reachable from this.questions. Pull from each form component.
        for (const formComp of formComponents) {
            const extra = formComp.collectLabelsForQuestionIds(failedIds);
            if (extra) {
                for (const [id, label] of extra.entries()) {
                    if (!labelByQuestionId.has(id)) labelByQuestionId.set(id, label);
                }
            }
        }
        const labels = [...failedIds].map((id) => labelByQuestionId.get(id) || id);
        this.error = `Please correct: ${labels.join(', ')}`;
        this._scrollErrorIntoView();
        return false;
    }

    _collectLabelsForQuestionIds(questions, ids, out) {
        if (!questions) return;
        for (const q of questions) {
            if (q?.questionId && ids.has(q.questionId) && !out.has(q.questionId)) {
                out.set(q.questionId, q.label || q.questionId);
            }
            if (q?.followUps?.length) {
                this._collectLabelsForQuestionIds(q.followUps, ids, out);
            }
            if (q?.formEntryMap) {
                for (const key in q.formEntryMap) {
                    this._collectLabelsForQuestionIds(q.formEntryMap[key], ids, out);
                }
            }
        }
    }

    _collectFailureMessages(questions, out) {
        if (!questions) return;
        for (const q of questions) {
            if (q?.questionId && q.validationFailedMessage) {
                out[q.questionId] = q.validationFailedMessage;
            }
            if (q?.followUps?.length) this._collectFailureMessages(q.followUps, out);
            if (q?.formEntryMap) {
                for (const key in q.formEntryMap) {
                    this._collectFailureMessages(q.formEntryMap[key], out);
                }
            }
        }
    }

    _applyValidationFailedMessages(questions, messageMap) {
        if (!questions) return;
        for (const q of questions) {
            if (q?.questionId && messageMap[q.questionId]) {
                q.validationFailedMessage = messageMap[q.questionId];
            }
            if (q?.followUps?.length) this._applyValidationFailedMessages(q.followUps, messageMap);
            if (q?.formEntryMap) {
                for (const key in q.formEntryMap) {
                    this._applyValidationFailedMessages(q.formEntryMap[key], messageMap);
                }
            }
        }
    }

    _clearValidationFailedMessages(questions) {
        if (!questions) return;
        for (const q of questions) {
            if (q?.validationFailedMessage) q.validationFailedMessage = null;
            if (q?.followUps?.length) this._clearValidationFailedMessages(q.followUps);
            if (q?.formEntryMap) {
                for (const key in q.formEntryMap) {
                    this._clearValidationFailedMessages(q.formEntryMap[key]);
                }
            }
        }
    }

    // ── Helpers ──

    /**
     * Removes duplicate questions that have the same questionId AND label.
     * Keeps questions with different labels (e.g., "Insured relationship with Driver 1" vs "...Driver 2")
     * since those are intentionally distinct instances of the same question type.
     */
    _deduplicateQuestions(questions) {
        const seen = new Set();
        return questions.filter((q) => {
            const key = (q.questionId || '') + '|' + (q.label || '');
            if (seen.has(key)) return false;
            seen.add(key);
            return true;
        });
    }

    /**
     * Assigns a unique _uid to each question (and nested follow-ups) for DOM identification.
     * Multiple questions can share the same questionId (e.g., "relationship with driver" per driver),
     * so _uid prevents one answer change from overwriting all instances.
     */
    _assignUids(questions) {
        for (const q of questions) {
            if (!q._uid) {
                this._uidCounter++;
                q._uid = 'q_' + this._uidCounter;
            }
            if (q.followUps?.length > 0) {
                this._assignUids(q.followUps);
            }
        }
    }

    _findQuestion(uid) {
        return this._findInList(this.questions, uid);
    }

    _findInList(questions, uid) {
        for (const q of questions) {
            if (q._uid === uid) return q;
            if (q.followUps?.length > 0) {
                const found = this._findInList(q.followUps, uid);
                if (found) return found;
            }
        }
        return null;
    }

    /**
     * Finds a question by its API-level questionId (not _uid).
     * Used for journey chain navigation where parent/child relationships use questionId.
     */
    _findByQuestionId(questionId) {
        return this._findByQIdInList(this.questions, questionId);
    }

    _findByQIdInList(questions, questionId) {
        for (const q of questions) {
            if (q.questionId === questionId) return q;
            if (q.followUps?.length > 0) {
                const found = this._findByQIdInList(
                    q.followUps,
                    questionId
                );
                if (found) return found;
            }
        }
        return null;
    }

    _setQuestionProp(uid, prop, value) {
        this.questions = this._setQuestionPropRecursive(
            this.questions,
            uid,
            prop,
            value
        );
    }

    _setQuestionPropRecursive(questions, uid, prop, value) {
        return questions.map((q) => {
            if (q._uid === uid) {
                return { ...q, [prop]: value };
            }
            if (q.followUps && q.followUps.length > 0) {
                return {
                    ...q,
                    followUps: this._setQuestionPropRecursive(
                        q.followUps,
                        uid,
                        prop,
                        value
                    ),
                };
            }
            return q;
        });
    }

    _formatPhoneNumber(phoneNumberString) {
        if (!phoneNumberString || typeof phoneNumberString !== 'string') {
            return phoneNumberString || '';
        }
        const x = phoneNumberString
            .replace(/\D+/g, '')
            .match(/(\d{0,3})(\d{0,3})(\d{0,4})/);
        return !x[2] ? x[1] : `(${x[1]}) ${x[2]}` + (x[3] ? `-${x[3]}` : ``);
    }

    _showError(error) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'An error has occurred.',
                message: Array.isArray(error) ? error[0] : error,
                variant: 'error',
                mode: 'sticky',
            })
        );
    }
}