/**
 * Shared question configuration utilities for ratingMaster LWC components.
 * Extracted from ri_ratingMasterQuestionStep/questionUtils.js so both
 * the question step and form question components can reuse them.
 */

const SUPPORTED_INPUT_TYPES = [
    'list',
    'text',
    'date',
    'form',
    'year',
    'email',
    'phone',
    'integer',
    'boolean',
    'address',
    'currency',
    'PERCENTAGE',
    'typeahead',
];

const QUESTION_INPUT_TYPE_TO_LWC_INPUT_TYPE = new Map([
    ['text', 'text'],
    ['date', 'date'],
    ['phone', 'tel'],
    ['year', 'text'],
    ['email', 'email'],
    ['integer', 'text'],
    ['currency', 'number'],
    ['PERCENTAGE', 'number'],
]);

const NUMBER_INPUT_TYPE_TO_FORMATTER = new Map([
    ['currency', 'currency'],
    ['PERCENTAGE', 'percent-fixed'],
]);

const CURRENCY_FORMATTER = new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: 'USD',
});

// Salesforce-standard currency UX: payload stays numeric, UI shows "$5,000.00".
// Returns '' for null/empty so the input renders blank instead of "$0.00".
const formatCurrency = (raw) => {
    if (raw == null || raw === '') return '';
    const num = typeof raw === 'number' ? raw : Number(raw);
    if (!Number.isFinite(num)) return '';
    return CURRENCY_FORMATTER.format(num);
};

// Strip $ / commas / whitespace before parsing so blur-formatted text can be
// re-edited without first clearing the field.
const parseCurrency = (raw) => {
    if (raw == null) return null;
    const cleaned = String(raw).replace(/[^0-9.\-]/g, '');
    if (cleaned === '' || cleaned === '-' || cleaned === '.') return null;
    const num = parseFloat(cleaned);
    return Number.isNaN(num) ? null : num;
};

var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, '0')}-${String(DT.getDate()).padStart(2, '0')}`;

const NEXT_YEAR_DATE = (() => {
    const d = new Date();
    d.setFullYear(d.getFullYear() + 1);
    return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
})();

// Phoenix's validationCondition.constantValue may be a sentinel string instead
// of a literal — resolve known sentinels to a concrete YYYY-MM-DD string.
const resolveDateSentinel = (raw) => {
    if (raw == null) return null;
    const s = String(raw).toUpperCase();
    if (s === 'TODAY' || s === 'NOW') return TODAY_DATE;
    if (s === 'NEXT_FULL_DATE') return NEXT_YEAR_DATE;
    return raw;
};

// Map Phoenix's validationCondition (operator + constantValue) to native
// lightning-input validators where the operator translates cleanly. Phoenix's
// rule reads as `<constant> <op> <answer>`, e.g. GREATER_THAN_EQUAL with
// constant=NEXT_FULL_DATE means constant >= answer ⇒ answer ≤ constant ⇒ MAX.
// Operators that don't map cleanly (IN, NOT_IN, NOT_EQUAL) are skipped here
// and rely on the server-side /validations call instead.
const applyPhoenixValidationHints = (q) => {
    if (!q || !q.validationOperator) return;
    const constants = q.validationConstantValues || [];
    if (constants.length === 0) return;
    const constant = constants[0];
    const op = q.validationOperator;
    const isDate = q.lwcInputType === 'date' || q.inputType === 'date';

    if (op === 'GREATER_THAN_EQUAL' || op === 'GREATER_THAN') {
        const resolved = isDate ? resolveDateSentinel(constant) : constant;
        if (resolved != null) q.lwcInputMax = resolved;
    } else if (op === 'LESS_THAN_EQUAL' || op === 'LESS_THAN') {
        const resolved = isDate ? resolveDateSentinel(constant) : constant;
        if (resolved != null) q.lwcInputMin = resolved;
    } else if (op === 'MATCHES_REGEX' || op === 'REGEX') {
        q.lwcInputPattern = constant;
    }

    if (q.validationMessage) {
        q.lwcInputMismatchPatternMessage = q.validationMessage;
    }
};

/**
 * Configures a Phoenix question wrapper for LWC rendering.
 * Sets input types, validation, choices, recursively configures follow-ups.
 */
const configureQuestion = (q) => {
    if (Object.isFrozen(q)) {
        q = Object.assign({}, q);
    }

    q.questionDisplayOrder = q.questionDisplayOrder
        ? q.questionDisplayOrder
        : 1;

    if (SUPPORTED_INPUT_TYPES.includes(q.inputType)) {
        q.useLwcInputAddress = false;
        q.useLwcInput = QUESTION_INPUT_TYPE_TO_LWC_INPUT_TYPE.has(q.inputType);

        if (q.useLwcInput) {
            q.value = q.answer != null ? q.answer : null;
            q.lwcInputType = QUESTION_INPUT_TYPE_TO_LWC_INPUT_TYPE.get(
                q.inputType
            );

            switch (q.lwcInputType) {
                case 'number':
                    switch (q.inputType) {
                        case 'currency':
                            q.lwcInputFormat =
                                NUMBER_INPUT_TYPE_TO_FORMATTER.get('currency');
                            q.lwcInputNumberStep = '0.01';
                            q.placeholder = '$0.00';
                            q.lwcInputMin = 0.01;
                            break;
                        case 'PERCENTAGE':
                            q.lwcInputMin = q.minValue;
                            q.lwcInputMax = q.maxValue;
                            q.lwcInputNumberStep = 10;
                            q.lwcInputFormat =
                                NUMBER_INPUT_TYPE_TO_FORMATTER.get(
                                    'PERCENTAGE'
                                );
                            break;
                    }
                    break;
                case 'tel':
                    q.placeholder = '(###) ###-####';
                    q.lwcInputMismatchPatternMessage =
                        'Please enter a valid 10 digit phone number.';
                    break;
                case 'text':
                    if (q.inputType === 'year') {
                        q.lwcInputPattern = '[0-9]{4}';
                        q.placeholder = '####';
                        q.lwcInputMismatchPatternMessage =
                            'Required Format => ####';
                    }
                    if (q.isSSN) {
                        q.lwcInputPattern = '[0-9]{9}';
                        q.placeholder = '#########';
                        q.lwcInputMismatchPatternMessage =
                            'Please input a 9 digit number';
                    }
                    if (q.inputType === 'integer') {
                        q.lwcInputPattern = '[0-9]*';
                        // Use null-check (not falsy) — 0 is a legitimate integer
                        // answer (e.g. Number of Apartments=0). The previous
                        // q.answer ? truthy-check stripped it back to null on
                        // every re-configure, which fired whenever a sibling
                        // hasFollowUp question caused a re-fetch.
                        q.value = q.answer != null ? q.answer.toString() : null;
                    }
                    break;
                case 'date':
                    if (q.hasValidation && q.allowPastDate && q.maxDate) {
                        q.lwcInputMax = q.maxDate;
                    } else if (q.hasValidation && q.allowPastDate) {
                        q.lwcInputMax = TODAY_DATE;
                    }
                    break;
            }
        }

        if (q.inputType === 'list' || q.isTypeAhead) {
            q.isListInputType = !q.isTypeAhead;
            q.placeholder = q.isTypeAhead
                ? 'Type to search...'
                : 'Select an option';
            q.value = q.answer != null ? q.answer : null;
            if (q.choices && q.choices.length) {
                configureListChoices(q.choices);
            } else if (q.value !== null && q.value !== undefined) {
                q.choices = [{ value: q.value, label: q.value }];
            }
        }

        if (q.inputType === 'address') {
            q.useLwcInputAddress = true;
        }

        if (q.inputType === 'boolean') {
            if (q.answer === true || q.answer === 'true') {
                q.value = 'true';
            } else if (q.answer === false || q.answer === 'false') {
                q.value = 'false';
            }
        }

        // Phoenix-driven validation hints — must run after the input-type defaults
        // so it can override hardcoded patterns/messages with what Phoenix sent.
        applyPhoenixValidationHints(q);

        if (q.hasFormQuestions && q.formQuestions) {
            for (let formQuestion of q.formQuestions) {
                formQuestion.parentQuestionId = q.questionId;
                configureQuestion(formQuestion);
            }
        }

        if (q.dependentQuestionIds || q.hasDependentQuestion) {
            q.isJourneyQuestion = true;
        }

        if (!(q.hasFormQuestions || q.isJourneyQuestion)) {
            q.isRegularQuestion = true;
        }

        if (q.followUps && q.followUps.length) {
            for (let followUp of q.followUps) {
                configureQuestion(followUp);
            }
        }
    }
};

const configureListChoices = (choices) => {
    for (let choice of choices) {
        choice.value = choice.code;
        choice.label = choice.name;
    }
};

/**
 * Adds ratingMaster-specific template flags on top of configureQuestion.
 * These flags drive the `lwc:if` conditions in the HTML template.
 */
const configureForRatingMaster = (q) => {
    configureQuestion(q);

    const type = (q.inputType || 'text').toLowerCase();
    const val =
        q.value != null && q.value !== 'undefined' ? String(q.value) : '';

    // Template rendering flags — order matters: typeahead/form/list take priority over text
    q.isTypeaheadQuestion = !!q.isTypeAhead;
    q.isForm = !!q.hasFormQuestions;
    // Multi-select questions (e.g. MULTI_SELECT_CARDS) render as a checkbox
    // dropdown; pull them out of the single-select branch so the template
    // renders the right picker.
    q.isMultiSelectList = !!q.isListInputType && !q.isTypeAhead && !!q.isMultiSelect;
    q.isList = !!q.isListInputType && !q.isTypeAhead && !q.isMultiSelect;
    q.isBoolean = (q.isBoolean || type === 'boolean') && !q.isTypeAhead;
    q.isDate = q.lwcInputType === 'date';
    q.isPhone = q.lwcInputType === 'tel';
    q.isEmail = q.lwcInputType === 'email';
    q.isCurrency = type === 'currency';
    if (q.isCurrency) {
        q.currencyDisplay = formatCurrency(q.value);
    }
    q.isPercentage = type === 'percentage';
    if (q.isPercentage) {
        const sliderVal = val !== '' ? Number(val) : Number(q.lwcInputMin);
        q.percentSliderValue = Number.isFinite(sliderVal) ? sliderVal : Number(q.lwcInputMin);
        // Snap to nearest 10 for legacy values that pre-date the slider step
        q.percentSliderValue = Math.round(q.percentSliderValue / 10) * 10;
        const min = Number(q.lwcInputMin);
        const max = Number(q.lwcInputMax);
        const range = max - min;
        // Inline gradient so the filled portion left of the thumb tracks the value
        const filled = range > 0
            ? ((q.percentSliderValue - min) / range) * 100
            : 0;
        q.percentSliderFillStyle =
            `background: linear-gradient(to right, #57b9ff 0%, #57b9ff ${filled}%, #e6e9f0 ${filled}%, #e6e9f0 100%);`;
        // Interior tick checkpoints at every 10% step — skip endpoints (they
        // sit right under the static end labels).
        const ticks = [];
        const labels = [];
        if (range > 0) {
            for (let v = min; v <= max; v += 10) {
                const isFilled = v <= q.percentSliderValue;
                labels.push({
                    value: v,
                    cls: 'qs-percent-label' + (isFilled ? ' qs-percent-label--filled' : ''),
                });
                if (v > min && v < max) {
                    const left = ((v - min) / range) * 100;
                    ticks.push({
                        value: v,
                        style: `left: ${left}%;`,
                        cls: 'qs-percent-tick' + (isFilled ? ' qs-percent-tick--filled' : ''),
                    });
                }
            }
        }
        q.percentSliderTicks = ticks;
        q.percentSliderLabels = labels;
    }
    q.isAddress = !!q.useLwcInputAddress;
    q.isText =
        q.useLwcInput &&
        !['date', 'tel', 'email', 'number'].includes(q.lwcInputType) &&
        !q.isTypeaheadQuestion &&
        !q.isList &&
        !q.isForm;
    q.typeaheadDisplay = (q.isTypeAhead && q.answerLabel) ? q.answerLabel : (val || '');
    q.typeaheadResults = [];
    q.isJourney = !!q.isJourneyQuestion;

    // Boolean button classes
    q.yesBtnClass = 'qs-bool-btn' + (val === 'true' ? ' selected' : '');
    q.noBtnClass = 'qs-bool-btn' + (val === 'false' ? ' selected' : '');

    // Select options for list types. For multi-select, `val` is a comma-joined
    // string (e.g. "DEADBOLTS,FIREEXTINGUISHERS") — each option is selected if
    // its value is in that set. For single-select, `val` is a single value.
    const selectedSet = q.isMultiSelectList
        ? new Set((val || '').split(',').map((s) => s.trim()).filter(Boolean))
        : null;
    q.selectOptions = (q.choices || []).map((c) => {
        const optValue = c.value || c.code;
        return {
            label: c.label || c.name,
            value: optValue,
            isSelected: selectedSet ? selectedSet.has(optValue) : optValue === val,
        };
    });

    // For <lightning-dual-listbox>: the options list (all values), plus the
    // current value as an array of selected codes. Handler converts the array
    // back to the comma-joined string we store on the wrapper.
    if (q.isMultiSelectList) {
        q.dualListboxOptions = q.selectOptions.map((o) => ({
            label: o.label,
            value: o.value,
        }));
        q.dualListboxValue = Array.from(selectedSet || []);
    }

    // Recursively configure follow-ups
    if (q.followUps && q.followUps.length) {
        q.followUps.forEach((fq) => configureForRatingMaster(fq));
    }

    // Has displayable follow-ups
    q.hasFollowUps = q.followUps && q.followUps.length > 0;
    q.displayFollowUps = q.followUps || [];
};

export {
    configureQuestion,
    configureListChoices,
    configureForRatingMaster,
    formatCurrency,
    parseCurrency,
};