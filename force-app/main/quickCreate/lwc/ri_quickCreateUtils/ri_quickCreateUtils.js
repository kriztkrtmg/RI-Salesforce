/**
 * Shared utilities for Quick Create LWC components.
 *
 * Centralizes validation, formatting, constants, and DOM helpers
 * used by both Personal and Commercial account forms.
 *
 * @module ri_quickCreateUtils
 */

// =========================================================================
// REGEX PATTERNS
// =========================================================================

export const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
export const PHONE_REGEX = /^[2-9]\d{2}-[2-9]\d{2}-\d{4}$/;
export const FEIN_REGEX = /^\d{2}-\d{7}$/;

// =========================================================================
// FILE UPLOAD CONSTANTS
// =========================================================================

export const MAX_FILE_SIZE_MB = 50;
export const MAX_FILE_SIZE_BYTES = MAX_FILE_SIZE_MB * 1024 * 1024;
export const ALLOWED_FILE_TYPES = [
    'application/pdf',
    'image/jpeg',
    'image/jpg',
];
export const ALLOWED_EXTENSIONS = ['.pdf', '.jpeg', '.jpg'];

// =========================================================================
// RECORD PICKER FILTERS
// =========================================================================

export const CUSTOMER_ACCOUNT_FILTER = {
    criteria: [
        { fieldPath: 'Type', operator: 'eq', value: 'Customer' },
        { fieldPath: 'Type', operator: 'eq', value: 'Former Customer' },
    ],
    filterLogic: '1 OR 2',
};

export const PARTNER_ACCOUNT_FILTER = {
    criteria: [
        { fieldPath: 'Claim_Status__c', operator: 'eq', value: 'Claimed' },
    ],
    filterLogic: '1',
};

// =========================================================================
// VALIDATION FUNCTIONS
// =========================================================================

/**
 * Validates an email address format.
 * @param {string} email
 * @returns {boolean}
 */
export function isValidEmail(email) {
    return EMAIL_REGEX.test(email);
}

/**
 * Validates a phone number in NXX-NXX-XXXX format.
 * @param {string} phone
 * @returns {boolean}
 */
export function isValidPhone(phone) {
    return PHONE_REGEX.test(phone);
}

/**
 * Validates a FEIN in XX-XXXXXXX format.
 * @param {string} fein
 * @returns {boolean}
 */
export function isValidFein(fein) {
    return FEIN_REGEX.test(fein);
}

/**
 * Validates required fields against form data.
 * @param {Object} formData - The form data object
 * @param {Array<{field: string, message: string}>} requiredFields - Fields to validate
 * @returns {{isValid: boolean, errors: Object}}
 */
export function validateRequired(formData, requiredFields) {
    const errors = {};
    let isValid = true;
    requiredFields.forEach(({ field, message }) => {
        if (!formData[field] || formData[field].trim() === '') {
            errors[field] = message;
            isValid = false;
        }
    });
    return { isValid, errors };
}

/**
 * Validates conditional lead-source-dependent fields.
 * @param {Object} formData
 * @returns {{isValid: boolean, errors: Object}}
 */
export function validateConditionalFields(formData) {
    const errors = {};
    let isValid = true;
    if (
        formData.leadSource === 'Customer Referral' &&
        !formData.customerAccountId
    ) {
        errors.customerAccountId = 'Please select a customer account';
        isValid = false;
    }
    if (
        formData.leadSource === 'Referral Partner' &&
        !formData.partnerAccountId
    ) {
        errors.partnerAccountId = 'Please select a referral partner';
        isValid = false;
    }
    return { isValid, errors };
}

/**
 * Validates a file's type and size.
 * @param {File} file
 * @returns {{isValid: boolean, message: string}}
 */
export function validateFileFormat(file) {
    const fileType = file.type.toLowerCase();
    const fileName = file.name.toLowerCase();
    const extension = '.' + fileName.split('.').pop();
    const isValidType =
        ALLOWED_FILE_TYPES.includes(fileType) ||
        ALLOWED_EXTENSIONS.includes(extension);
    if (!isValidType) {
        return {
            isValid: false,
            message: `Invalid file type. Allowed formats: ${ALLOWED_EXTENSIONS.join(', ')}`,
        };
    }
    if (file.size > MAX_FILE_SIZE_BYTES) {
        return {
            isValid: false,
            message: `File size exceeds ${MAX_FILE_SIZE_MB}MB limit`,
        };
    }
    return { isValid: true, message: '' };
}

// =========================================================================
// FORMATTING FUNCTIONS
// =========================================================================

/**
 * Formats a raw phone input value to NXX-NXX-XXXX.
 * @param {string} value
 * @returns {string}
 */
export function formatPhone(value) {
    const digits = value.replace(/\D/g, '').slice(0, 10);
    if (digits.length === 10) {
        return `${digits.slice(0, 3)}-${digits.slice(3, 6)}-${digits.slice(6)}`;
    }
    return digits;
}

/**
 * Returns the cursor position in the formatted phone string that corresponds
 * to the same digit offset the cursor had in the previous value.
 * @param {string} prevValue - value before formatting
 * @param {string} formatted - value after formatting
 * @param {number} cursorPos - cursor position in prevValue
 * @returns {number}
 */
export function getPhoneCursorPosition(prevValue, formatted, cursorPos) {
    // Count digits before cursor in the old value
    let digitCount = 0;
    for (let i = 0; i < cursorPos && i < prevValue.length; i++) {
        if (/\d/.test(prevValue[i])) {
            digitCount++;
        }
    }
    // Find the position in the formatted string where the same number of digits have passed
    let pos = 0;
    let found = 0;
    for (pos = 0; pos < formatted.length; pos++) {
        if (found === digitCount) break;
        if (/\d/.test(formatted[pos])) {
            found++;
        }
    }
    return pos;
}

/**
 * Formats a raw FEIN input value to XX-XXXXXXX.
 * @param {string} value
 * @returns {string}
 */
export function formatFein(value) {
    const digitsOnly = value.replace(/\D/g, '').slice(0, 9);
    if (digitsOnly.length === 9) {
        return digitsOnly.slice(0, 2) + '-' + digitsOnly.slice(2);
    }
    return digitsOnly;
}

// =========================================================================
// DUPLICATE ACCOUNT UTILITIES
// =========================================================================

/**
 * Transforms a raw Apex DuplicateAccountResult into a UI-friendly object.
 * @param {Object} dupResult - The Apex duplicate check result
 * @returns {Object|null}
 */
export function transformDuplicateAccount(dupResult) {
    const acct = dupResult.duplicateAccount;
    if (!acct) {
        return null;
    }
    const devName = acct.RecordType
        ? (acct.RecordType.DeveloperName || '').toLowerCase()
        : '';
    let lineOfBusiness = '';
    if (devName.includes('individual') || devName.includes('personal')) {
        lineOfBusiness = 'Personal';
    } else if (devName.includes('business') || devName.includes('commercial')) {
        lineOfBusiness = 'Commercial';
    }
    const EMPTY = '-';
    const address = [
        acct.ShippingStreet,
        acct.ShippingCity,
        acct.ShippingStateCode,
        acct.ShippingPostalCode,
    ]
        .filter(Boolean)
        .join(', ');
    return {
        id: acct.Id,
        name: acct.Name || EMPTY,
        recordType: acct.RecordType ? acct.RecordType.Name : EMPTY,
        lineOfBusiness: lineOfBusiness || EMPTY,
        phone: acct.Phone || EMPTY,
        email: acct.VRNA__Email__c || EMPTY,
        formattedAddress: address || EMPTY,
        accountManager: acct.VRNA__Account_Manager__r
            ? acct.VRNA__Account_Manager__r.Name
            : EMPTY,
        producer: acct.VRNA__Primary_Producer__r
            ? acct.VRNA__Primary_Producer__r.Name
            : EMPTY,
    };
}

// =========================================================================
// DOM & SCROLL UTILITIES
// =========================================================================

/**
 * Scrolls to the first error element in the template.
 * Checks banners, inline error messages, and address component validity.
 * @param {ShadowRoot} template - The component's template reference
 */
export function scrollToFirstError(template) {
    const candidates = [];

    const banner = template.querySelector('.submit-banner-error');
    if (banner) candidates.push(banner);

    template
        .querySelectorAll('.error-message')
        .forEach((el) => candidates.push(el));

    const addressCmp = template.querySelector('lightning-input-address');
    if (addressCmp && !addressCmp.checkValidity()) {
        const addressAnchor = template.querySelector(
            '[data-error-anchor="address"]'
        );
        if (addressAnchor) candidates.push(addressAnchor);
    }

    if (candidates.length === 0) return;

    const topmost = candidates.reduce((a, b) =>
        a.getBoundingClientRect().top <= b.getBoundingClientRect().top ? a : b
    );
    topmost.scrollIntoView({ behavior: 'smooth', block: 'center' });
}

/**
 * Scrolls to the success banner.
 * @param {ShadowRoot} template
 */
export function scrollToSuccessBanner(template) {
    const banner = template.querySelector('.submit-banner-success');
    if (banner) {
        banner.scrollIntoView({ behavior: 'smooth', block: 'center' });
    }
}

/**
 * Extracts a user-friendly error message from an Apex error response.
 * @param {Error} error
 * @returns {string}
 */
export function extractAuraError(error) {
    return (
        error?.body?.message ||
        error?.message ||
        'An unexpected error occurred. Please try again.'
    );
}

/**
 * Returns a CSS class string with optional error state.
 * @param {boolean} hasAttemptedSave
 * @param {Object} errors
 * @param {string} field
 * @param {string} [baseClass='form-input']
 * @returns {string}
 */
export function getInputClass(
    hasAttemptedSave,
    errors,
    field,
    baseClass = 'form-input',
    prefilled = false
) {
    let cls = baseClass;
    if (prefilled) cls += ' prefilled';
    if (hasAttemptedSave && errors[field]) cls += ' error';
    return cls;
}

// =========================================================================
// COUNTRY CODE MAPPING
// =========================================================================

const COUNTRY_CODE_MAP = {
    US: 'United States',
    CA: 'Canada',
    MX: 'Mexico',
    UK: 'United Kingdom',
};

/**
 * Converts a country code (e.g. "US") to its full name (e.g. "United States").
 * Returns the original value if no mapping is found.
 * @param {string} country
 * @returns {string}
 */
export function normalizeCountry(country) {
    if (!country) return '';
    const upper = country.trim().toUpperCase();
    return COUNTRY_CODE_MAP[upper] || country;
}

// =========================================================================
// DOCUMENT PARSER (re-exported from ri_documentParserService)
// =========================================================================

export { parseDocument } from './ri_documentParserService';
