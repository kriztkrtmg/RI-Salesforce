/**
 * Constants
 * BRIZA_PAGE_URL: URL of the Briza Questionnaire Salesforce Visualforce page
 * WORKERS_COMP_DB_NAME: Name of the IndexedDB for Workers Compensation
 * WORKERS_COMP_DB_VERSION: Version of the IndexedDB for Workers Compensation (Required for IndexedDB)
 * WORKERS_COMP_STORE_NAME: Name of the object store in the IndexedDB for Workers Compensation (Required for IndexedDB)
 * WORKERS_KEY: Key of the object store in the IndexedDB for Workers Compensation (Required for IndexedDB)
 * WORKERS_COMP_S3_URL: URL of the S3 bucket for Workers Compensation
 * BASE_URL: Base URL of the Salesforce instance (Used for navigation)
 * ERROR_TOAST_TIMEOUT: Timeout for the error toast (5 seconds, by default can be overridden) 
 */

export const CONSTANTS = {
    BRIZA_PAGE_URL: '/apex/Briza_Questionnaire',
    WORKERS_COMP_DB_NAME: 'BrizaWorkersCompDB',
    WORKERS_COMP_DB_VERSION: 1,
    WORKERS_COMP_STORE_NAME: 'workersCompensationClasses',
    WORKERS_KEY: 'stateCode',
    S3_URL: 'https://s3.us-east-1.amazonaws.com/ri.sage-image/briza',
    WORKERS_COMP_S3_URL: 'https://s3.us-east-1.amazonaws.com/ri.sage-image/briza/wcClassCodes.zip',
    BASE_URL: window.location.origin,
    ERROR_TOAST_TIMEOUT: 5000
  }
  
export const EVENT_TYPES = {
    BRIZA_IFRAME_READY: 'briza-iframe-ready',
    WORKERS_COMP_READY: 'workers-comp-ready'
}
  
export const PROCESS_TYPES = {
    PRE_APPLICATION: 'pre-application',
    APPLICATION: 'application',
    QUOTE: 'quote',
    COVERAGE: 'coverage'
}
  
export const POLICY_TYPES = {
    WORKERS_COMPENSATION: 'wc'
}

/**
 * Helper function for formatting error messages received from Briza/Apex/LWC
 * @param {Object} error - The error object
 * @returns {string} The formatted error message
 */
export function formatErrorMessage(error) {
    if (!error) return '';
    // If error is a string, just return it
    if (typeof error === 'string') return error;

    // Prefer error.body.message, then error.message
    const rawMessage = error.body?.message || error.message;


    if (typeof rawMessage === 'object' && rawMessage !== null) {
        let msg = '';
        if (rawMessage.message) {
            msg += rawMessage.message;
            return msg.trim();
        }
        if (rawMessage.code) {
            msg += `[${rawMessage.code}] `;
        }
        if (rawMessage.meta) {
            msg += '\nDetails: ';
            if (typeof rawMessage.meta === 'string') {
                msg += rawMessage.meta;
            } else if (Array.isArray(rawMessage.meta)) {
                msg += rawMessage.meta.join(', ');
            } else if (typeof rawMessage.meta === 'object') {
                msg += Object.entries(rawMessage.meta)
                    .map(([k, v]) => `${k}: ${v}`)
                    .join(', ');
            }
        }
        return msg.trim();
    }

    // Try to parse JSON error messages
    if (typeof rawMessage === 'string') {
        try {
            const parsed = JSON.parse(rawMessage);
            let msg = '';

            if (parsed.message && parsed.message.length > 0) {
                msg += parsed.message;
                return msg.trim();
            }
            if (parsed.code && parsed.code.length > 0) {
                msg += `[${parsed.code}] `;
            }
        
            if (parsed.meta) {
                msg += '\nDetails: ';
                if (typeof parsed.meta === 'string') {
                    msg += parsed.meta;
                } else if (Array.isArray(parsed.meta)) {
                    msg += parsed.meta.join(', ');
                } else if (typeof parsed.meta === 'object') {
                    // Flatten meta object for display
                    msg += Object.entries(parsed.meta)
                        .map(([k, v]) => `${k}: ${v}`)
                        .join(', ');
                }
            }
            return msg.trim();
        } catch {
            // Not JSON, just return the string
            return rawMessage;
        }
    }

    // Fallback: JSON stringify
    try {
        return JSON.stringify(error);
    } catch {
        return 'An error occurred';
    }
}
  
/**
 * ValidationError class for validation errors for client side validation
 * @param {string} message - The error message
 */
export class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = 'ValidationError';
    }
}

/**
 * PreApplicationHelperService class for helper functions for pre-application 
 * normalizeAllLocationAddresses: Normalize all Location{i}Address fields in answers (ensures all address fields are present, even if empty)
 * validatePreApplicationFields: Validate required fields for answers
 * validateWorkersCompensationCodesForLocation: Validate all WC codes for a given location index
 * validateLocationAddress: Validate individual location address fields
 * transformCoverageAndAcknowledgementAnswers: Filters out answers for questions of type 'Void', then splits into coverage and acknowledgement answers
 */
export class PreApplicationHelperService {

    normalizeAndValidatePreApplicationFields(answers) {
        const normalizedAnswers = this._normalizeAllLocationAddresses(answers);
        this._validatePreApplicationFields(normalizedAnswers);
        return normalizedAnswers;
    }

    // Helper function for pre-application: Normalize all Location{i}Address fields in answers (ensures all address fields are present, even if empty)
    _normalizeAllLocationAddresses(answers) {
        for (let i = 1; i <= (answers.NumberOfLocations || 0); i++) {
            const addrKey = `Location${i}Address`;
            const address = answers[addrKey] || {};
            answers[addrKey] = {
                street: address.street || "",
                secondary: address.secondary || "",
                city: address.city || "",
                region: address.region || "",
                postalCode: address.postalCode || "",
                country: address.country || "",
                county: address.county || ""
            };
        }
        return answers;
    }

    // Helper function for pre-application: Validate required fields for answers
    _validatePreApplicationFields(answers, isWorkersCompensationPreApplication = false) {
        const errors = [];

        // Top-level required fields
        if (!answers.BusinessName || typeof answers.BusinessName !== 'string' || !answers.BusinessName.trim()) {
            errors.push('BusinessName is required.');
        }
        if (!Array.isArray(answers.RequestedTypesOfInsurance) || answers.RequestedTypesOfInsurance.length === 0) {
            errors.push('RequestedTypesOfInsurance is required.');
        }
        if (typeof answers.NumberOfLocations !== 'number' || answers.NumberOfLocations < 1) {
            errors.push('NumberOfLocations is required and must be at least 1.');
        }
        // Validate each location
        for (let i = 1; i <= (answers.NumberOfLocations || 0); i++) {
            const addrKey = `Location${i}Address`;
            const classKey = `Location${i}ClassOfBusiness`;
            const address = answers[addrKey];
            if (!address || typeof address !== 'object') {
                errors.push(`Location ${i}: Address information is required and must be valid.`);
                continue;
            }
            // Use helper for address validation
            errors.push(...this._validateLocationAddress(address, i));
            // class of business required
            if (!answers[classKey] || typeof answers[classKey] !== 'string' || !answers[classKey].trim()) {
                errors.push(`Location ${i}: NAICS Code (Class of Business) is required.`);
            }

            // Workers Comp codes validation
            if (isWorkersCompensationPreApplication) {
                errors.push(...this._validateWorkersCompensationCodesForLocation(answers, i));
            }
        }
        if (errors.length > 0) {
            throw new ValidationError('Please correct the following errors before submitting: \n' + errors.join('\n'));
        }
    }

    // Helper: Validate all WC codes for a given location index
    _validateWorkersCompensationCodesForLocation(answers, locationIndex) {
        const errors = [];
        // Find all WC code keys for this location
        const wcCodeKeys = Object.keys(answers).filter(
            key => key.startsWith(`Location${locationIndex}Wc`) && key.endsWith('Code')
        );
        if (wcCodeKeys.length === 0) {
            errors.push(`Location ${locationIndex}: At least one Workers Compensation code is required.`);
        } else {
            wcCodeKeys.forEach((wcKey, idx) => {
                const wcCode = answers[wcKey];
                if (!wcCode || typeof wcCode.code !== 'string' || !wcCode.code.trim()) {
                    errors.push(`Location ${locationIndex}: Workers Comp code #${idx + 1} is missing or invalid.`);
                }
            });
        }
        return errors;
    }

    // Helper function for pre-application: Validate individual location address fields
    _validateLocationAddress(address, locationIndex) {
        const errors = [];
        const prefix = `Location ${locationIndex}`;

        if (!address.street || !address.street.trim()) {
            errors.push(`${prefix}: Street address is required.`);
        }
        if (!address.city || !address.city.trim()) {
            errors.push(`${prefix}: City is required.`);
        }
        if (!address.region || !address.region.trim()) {
            errors.push(`${prefix}: State/Region is required.`);
        }
        if (!address.postalCode || !address.postalCode.trim()) {
            errors.push(`${prefix}: Postal Code is required.`);
        }
        if (!address.country || !address.country.trim()) {
            errors.push(`${prefix}: Country is required.`);
        }
        return errors;
    }

    /**
     * Filters out answers for questions of type 'Void', then splits into coverage and acknowledgement answers.
     * @param {Object} answers - The answers object (from the questionnaire)
     * @param {Array} acknowledgementQuestionIds - Array of acknowledgement question IDs
     * @param {Array} questions - Array of all questions (combined, as passed to the questionnaire)
     * @returns {Object} { coverageAnswers, acknowledgementAnswers }
     */
    transformCoverageAndAcknowledgementAnswers(answers, acknowledgementQuestionIds, questions) {
        // Build a map of questionId -> questionType for fast lookup
        const questionTypeMap = {};
        (questions || []).forEach(q => {
            if (q && q.id) {
                questionTypeMap[q.id] = q.type;
            }
        });

        // Filter out answers for questions of type 'Void'
        const filteredAnswers = {};
        Object.entries(answers).forEach(([key, value]) => {
            if (questionTypeMap[key] !== 'Void') {
                filteredAnswers[key] = value;
            }
        });

        // Now split into coverage and acknowledgement answers
        const coverageAnswers = {};
        const acknowledgementAnswers = {};
        Object.entries(filteredAnswers).forEach(([key, value]) => {
            if (acknowledgementQuestionIds.includes(key)) {
                acknowledgementAnswers[key] = value;
            } else {
                coverageAnswers[key] = value;
            }
        });

        return { coverageAnswers, acknowledgementAnswers };
    }
}
