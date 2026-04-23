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

var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, '0')}-${String(DT.getDate()).padStart(2, '0')}`;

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
                            q.lwcInputNumberStep = q.step;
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
                        q.value = q.answer ? q.answer.toString() : null;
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
    q.isPercentage = type === 'percentage';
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

export { configureQuestion, configureListChoices, configureForRatingMaster };