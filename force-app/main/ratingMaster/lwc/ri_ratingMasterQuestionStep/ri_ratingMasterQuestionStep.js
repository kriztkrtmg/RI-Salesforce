import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { configureForRatingMaster } from './questionUtils';
import getQuestionsForCategory from '@salesforce/apex/RI_RatingMasterController.getQuestionsForCategory';
import saveAnswers from '@salesforce/apex/RI_RatingMasterController.saveAnswers';
import getFollowUpQuestions from '@salesforce/apex/RI_RatingMasterController.getFollowUpQuestions';
import getChoicesForDependentQuestion from '@salesforce/apex/RI_RatingMasterController.getChoicesForDependentQuestion';
import getChoicesForTypeahead from '@salesforce/apex/RI_RatingMasterController.getChoicesForTypeahead';
import validateAllHeaders from '@salesforce/apex/RI_RatingMasterController.validateAllHeaders';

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

    get submitButtonLabel() {
        return this.isLastPolicy ? 'Submit' : 'Go to Next Policy';
    }

    @track currentHeaderIndex = 0;
    @track questions = [];
    @track isLoading = false;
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
        return this.questions.map((q) => {
            const mapped = JSON.parse(JSON.stringify(q));
            configureForRatingMaster(mapped);
            this._injectTypeaheadResults(mapped);
            return mapped;
        });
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
        if (question && NUMBER_INPUT_TYPES.includes(question.inputType)) {
            answer = parseFloat(value);
        }
        this._updateQuestionAnswer(uid, answer);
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

        try {
            const choices = await getChoicesForDependentQuestion({
                quoteRequestId: this.quoteRequestId,
                questionToGetChoicesFor: question.childQuestionId,
                answeredQuestions: answeredDependents,
            });
            // Update child question's choices
            this.questions = this.questions.map((q) => {
                if (q.questionId === question.childQuestionId) {
                    return {
                        ...q,
                        choices: (choices || []).map((c) => ({
                            code: c.code,
                            name: c.name,
                        })),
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
                    ? { ...q, answer: value, followUps: [] }
                    : { ...q, answer: value };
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
                            ? { ...fq, answer: value, followUps: [] }
                            : { ...fq, answer: value };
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
                                    ? { ...fq2, answer: value }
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

        // Collect form entries from form question components
        const formComponents = this.template.querySelectorAll(
            'c-ri_rating-master-form-question'
        );
        for (const formComp of formComponents) {
            const response = formComp.response;
            if (
                response &&
                response.formEntries &&
                response.formEntries.length > 0
            ) {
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
            if (q.answer != null && q.answer !== '') {
                answers.push({
                    questionId: q.questionId,
                    answer: q.answer,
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
        this.isLoading = true;
        this.error = null;
        try {
            // Save final answers
            const answeredQuestions = this._collectAllCurrentAnswers();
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
        } finally {
            this.isLoading = false;
        }
    }

    // ── Validation ──

    validateRequired() {
        const skipTypes = new Set(['address', 'form']);
        const missing = [];
        this._findMissingRequired(this.questions, skipTypes, missing);

        // Validate form question components have at least one entry
        const formComponents = this.template.querySelectorAll(
            'c-ri_rating-master-form-question'
        );
        let formValid = true;
        for (const formComp of formComponents) {
            if (!formComp.checkValidity()) {
                formComp.reportValidity();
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
                    'Please add at least one entry for each form section.'
                );
            }
            this.error = parts.join(' ');
            return false;
        }
        this.error = null;
        return true;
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