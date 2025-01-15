const SUPPORTED_INPUT_TYPES = [
    "list",
    "text",
    "date",
    "form",
    "year",
    "email",
    "phone",
    "integer",
    "boolean",
    "address",
    "currency",
    "PERCENTAGE",
    "typeahead"
];
const QUESTION_INPUT_TYPE_TO_LWC_INPUT_TYPE = new Map([
    ["text", "text"],
    ["date", "date"],
    ["phone", "tel"],
    ["year", "text"],
    ["email", "email"],
    ["integer", "text"],
    ["currency", "number"],
    ["PERCENTAGE", "number"]
]);
const NUMBER_INPUT_TYPE_TO_FORMATTER = new Map([
    ["currency", "currency"],
    ["PERCENTAGE", "percent-fixed"],
])

var DT = new Date();
const TODAY_DATE = `${DT.getFullYear()}-${String(DT.getMonth() + 1).padStart(2, "0")}-${String(DT.getDate()).padStart(2, "0")}`;

const configureQuestion = (q) => {

    if (Object.isFrozen(q)) {
        q = Object.assign({}, q);
    }
        
    q.questionDisplayOrder = (q.questionDisplayOrder) ? q.questionDisplayOrder : 1;
    if (SUPPORTED_INPUT_TYPES.includes(q.inputType)) {
        q.useLwcInputAddress = false; //default
        q.useLwcInput = QUESTION_INPUT_TYPE_TO_LWC_INPUT_TYPE.has(q.inputType);
        if (q.useLwcInput) {
            q.value = (q.answer) ? q.answer : null;
            q.lwcInputType = QUESTION_INPUT_TYPE_TO_LWC_INPUT_TYPE.get(q.inputType);
            switch (q.lwcInputType) {
                case "number":
                    switch (q.inputType) {
                        case "currency":
                            q.lwcInputFormat = NUMBER_INPUT_TYPE_TO_FORMATTER.get("currency");
                            q.lwcInputNumberStep = "0.01";
                            q.placeholder = "$0.00";
                            q.lwcInputMin = 0.01;
                            break;
                        case "PERCENTAGE":
                            q.lwcInputMin= q.minValue;
                            q.lwcInputMax= q.maxValue;
                            q.lwcInputNumberStep = q.step;
                            q.lwcInputFormat = NUMBER_INPUT_TYPE_TO_FORMATTER.get("PERCENTAGE");
                            break;
                    }
                    break;
                case "tel":
                    q.placeholder = "(###) ###-####";
                    q.lwcInputMismatchPatternMessage = "Please enter a valid 10 digit phone number.";
                    break;
                case "text":
                    if (q.inputType === "year") {
                        q.lwcInputPattern = "[0-9]{4}";
                        q.placeholder = "####";
                        q.lwcInputMismatchPatternMessage = "Required Format => ####";
                    }
                    if (q.isSSN) {
                        q.lwcInputPattern = "[0-9]{9}";
                        q.placeholder = "#########";
                        q.lwcInputMismatchPatternMessage = "Please input a 9 digit number";
                    }
                    if (q.inputType === "integer") {
                        q.lwcInputPattern = "[0-9]*";
                        // Converting value to String so we can pull in '0' values for prefill
                        q.value = (q.answer) ? q.answer.toString() : null;
                    }
                    break;
                case "date":
                    if (q.hasValidation && q.allowPastDate && q.maxDate) {
                        q.lwcInputMax = q.maxDate;
                    } else if (q.hasValidation && q.allowPastDate) {
                        q.lwcInputMax = TODAY_DATE;
                    }
                    break;
            }
        }
        if (q.inputType === "list") {
            q.isListInputType = !q.isTypeAhead; //If typeahead, input should not be a list type
            q.placeholder = "Select an option";
            q.value = (q.answer) ? q.answer : null;
            if (q.choices && q.choices.length) {
                configureListChoices(q.choices);
            }else if(q.value !== null && q.value !== undefined){
                q.choices = [{
                    value: q.value,
                    label: q.value
                }];
            }
        }
        if(q.inputType === "address"){
            q.useLwcInputAddress = true;
        }
        if(q.inputType === "boolean"){
            if (q.answer === true){
                q.value = "true";
            }else if (q.answer === false){
                q.value = "false";
            }
        }
        if (q.hasFormQuestions) {
            for (let formQuestion of q.formQuestions) {
                formQuestion.parentQuestionId = q.questionId;
                configureQuestion(formQuestion);
            } 
        }
        if(q.dependendQuestionIds || q.hasDependentQuestion){
            q.isJourneyQuestion = true;
        }
        if(!(q.hasFormQuestions || q.isJourneyQuestion)) {
            q.isRegularQuestion = true;
        }
        if(q.followUps && q.followUps.length){
            for (let followUp of q.followUps){
                configureQuestion(followUp);
            }
        }
    }
}

const configureListChoices = (choices) => {
    for (let choice of choices) {
        choice.value = choice.code;
        choice.label = choice.name;
    }
}
export {configureQuestion, configureListChoices};