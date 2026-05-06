/**
 * Document Parser Service for Quick Create
 *
 * Reuses the DocuParser API (same as Smart Submission) to extract
 * account details from uploaded policy documents and map them
 * to Quick Create form fields.
 *
 * @module ri_documentParserService
 */
import getBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.getBearerToken';
import refreshBearerToken from '@salesforce/apex/RI_SmartProposalTokenService.refreshBearerToken';
import getBaseUrl from '@salesforce/apex/RI_SmartProposalTokenService.getBaseUrl';

// =========================================================================
// PUBLIC API
// =========================================================================

/**
 * Parses an uploaded file via DocuParser and returns form-ready data.
 * @param {File} file - The uploaded file object
 * @param {Function} onStateChange - Callback for state updates: (state) => void
 *   state: { isParsing: boolean, error: string|null }
 * @returns {Promise<Object|null>} Parsed prefill data or null on failure
 */
export async function parseDocument(file, onStateChange) {
    const notify = (state) => {
        if (typeof onStateChange === 'function') {
            onStateChange(state);
        }
    };

    notify({ isParsing: true, error: null });

    try {
        const [initialToken, baseUrl] = await Promise.all([
            getBearerToken(),
            getBaseUrl(),
        ]);
        const tokenRef = { current: initialToken };

        const apiUrl = constructApiUrl(baseUrl, 'api/v1/docuparser/analyze');

        const buildAnalyzeRequest = (bearer) => {
            const formData = new FormData();
            formData.append('files', file);
            formData.append('doc_type', 'POLICY_DOC');
            formData.append('user', bearer);
            return {
                method: 'POST',
                headers: { Authorization: `Bearer ${bearer}` },
                body: formData,
            };
        };

        const analyzeResponse = await fetchWithAuthRetry(
            apiUrl,
            buildAnalyzeRequest,
            tokenRef,
            'Unable to process the document. Please ensure it is a valid policy document.'
        );

        const analyzeResult = await analyzeResponse.json();
        const resultId = analyzeResult?.data?.[0]?.result_id;

        if (!resultId) {
            throw new Error(
                'Unable to parse the document. Please try again with a different file.'
            );
        }

        // Wait based on file size before fetching results
        const timeoutMs = calculateTimeout(file.size);
        await delay(timeoutMs);

        const resultUrl = constructApiUrl(baseUrl, 'api/v1/docuparser/result');
        const buildResultRequest = (bearer) => ({
            method: 'POST',
            headers: {
                Authorization: `Bearer ${bearer}`,
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({ result_ids: [resultId] }),
        });

        const resultResponse = await fetchWithAuthRetry(
            resultUrl,
            buildResultRequest,
            tokenRef,
            'Document parsing could not be completed. Please try again.'
        );

        const resultJson = await resultResponse.json();
        const payload = resultJson?.data?.results?.[0];

        if (!payload || !payload.normalized_json) {
            throw new Error('No data could be extracted from the document.');
        }

        const prefillData = extractPrefillData(payload);
        notify({ isParsing: false, error: null });
        return prefillData;
    } catch (error) {
        const message =
            error.message ||
            'Document parsing failed. Please fill the form manually.';
        notify({ isParsing: false, error: message });
        return null;
    }
}

// =========================================================================
// DATA EXTRACTION
// =========================================================================

/**
 * Extracts account data from the parser payload into a form-friendly shape.
 * @param {Object} payload - The raw parser result (normalized_json + gpt_response)
 * @returns {Object} { personal: {...}, commercial: {...}, policy: {...} }
 */
function extractPrefillData(payload) {
    const norm = payload.normalized_json || {};
    const gpt = payload.gpt_response || {};

    // --- Shared fields ---
    const namedInsured = str(norm.namedInsured) || gptGet(gpt, 'Named Insured');
    const email = str(norm.email) || gptGet(gpt, 'Email');
    const mailingAddress =
        gptGet(gpt, 'Property Location') ||
        str(norm.mailingAddress) ||
        gptGet(gpt, 'Mailing Address');
    const address = parseAddress(mailingAddress);

    // --- Personal-specific: name = insured name ---
    const personalName = namedInsured;
    const personalParts = personalName.split(' ').filter(Boolean);
    const personalFirst = personalParts[0] || '';
    const personalLast = personalParts.slice(1).join(' ') || '';
    const personalPhone = normalizePhone(
        str(norm.phone) ||
            gptGet(gpt, 'Home Number') ||
            gptGet(gpt, 'Mobile Number') ||
            gptGet(gpt, 'Phone')
    );

    const personal = {
        insuredName: personalName,
        firstName: personalFirst,
        lastName: personalLast,
        email,
        phone: personalPhone,
        address,
    };

    // --- Commercial-specific fields from gpt_response ---
    const contactName = gptGet(gpt, 'Contact Name') || namedInsured;
    const contactParts = contactName.split(' ').filter(Boolean);
    const commercialFirst = contactParts[0] || '';
    const commercialLast = contactParts.slice(1).join(' ') || '';

    const businessPhone = normalizePhone(
        gptGet(gpt, 'Business Number') ||
            str(norm.phone) ||
            gptGet(gpt, 'Phone')
    );
    const mobilePhone = normalizePhone(
        gptGet(gpt, 'Mobile Number') || gptGet(gpt, 'Phone')
    );

    const businessStartDate = gptGet(gpt, 'Date Business Started');
    const naicsCode = gptGet(gpt, 'NAICS') || gptGet(gpt, 'NAICS Code');
    const fein = gptGet(gpt, 'FEIN') || gptGet(gpt, 'EIN');

    const commercial = {
        businessName: namedInsured,
        dateBusinessStarted: formatDateForInput(businessStartDate),
        firstName: commercialFirst,
        lastName: commercialLast,
        email,
        phone: mobilePhone,
        businessPhone,
        naicsCode,
        fein: formatFeinValue(fein),
        address,
    };

    // --- Policy-specific fields from normalized_json ---
    const policyType = str(norm.policyType);
    const policyNumber = str(norm.policyNumber);
    const carrierName = str(norm.carrierName);
    const effectiveDate = formatDateForInput(
        str(norm.policyStartDate) || gptGet(gpt, 'Effective Date')
    );
    const expirationDate = formatDateForInput(
        str(norm.policyExpirationDate) || gptGet(gpt, 'Expiration Date')
    );
    const rawPremium =
        (norm.premiums &&
            (norm.premiums['Total Premium'] || norm.premiums.totalPremium)) ||
        gptGet(gpt, 'Premium') ||
        gptGet(gpt, 'Total Premium');
    const premiumAmount = cleanPremium(rawPremium);

    const policy = {
        policyType,
        policyNumber,
        carrierName,
        effectiveDate,
        expirationDate,
        premiumAmount,
    };

    return { personal, commercial, policy };
}

// =========================================================================
// ADDRESS PARSING (reused from quick-submission prefillUtils)
// =========================================================================

/**
 * Parses a comma-separated address string into components.
 * Supports US (State ZIP) and Canadian (Province PostalCode) formats.
 * @param {string} addressString
 * @returns {{ street: string, city: string, state: string, zipCode: string, country: string }}
 */
function parseAddress(addressString) {
    const empty = {
        street: '',
        city: '',
        state: '',
        zipCode: '',
        country: 'US',
    };
    if (!addressString) return empty;

    const parts = addressString.split(',').map((p) => p.trim());
    let street = parts[0] || '';
    let city = '';
    let state = '';
    let zipCode = '';
    let country = 'US';

    if (parts.length >= 2) {
        const part = parts[1];
        const canadianMatch = part.match(
            /^([A-Z]{2})\s+([A-Z]\d[A-Z]\s?\d[A-Z]\d)$/
        );
        if (canadianMatch) {
            state = canadianMatch[1];
            zipCode = canadianMatch[2];
            country = 'CA';
        } else {
            city = part;
        }
    }

    if (parts.length >= 3) {
        const stateZip = parts[2].trim();
        const usMatch = stateZip.match(/^([A-Z]{2})\s+(.+)$/);
        if (usMatch) {
            state = usMatch[1];
            zipCode = usMatch[2];
        } else if (stateZip.length === 2 && /^[A-Z]{2}$/.test(stateZip)) {
            state = stateZip;
        } else {
            zipCode = stateZip;
        }
    }

    if (parts.length >= 4) {
        const lastPart = parts[parts.length - 1].trim();
        if (/^\d{5}(-\d{4})?$/.test(lastPart)) {
            zipCode = lastPart;
        }
    }

    // Detect Canada by postal code pattern
    if (zipCode && /^[A-Z]\d[A-Z]\s?\d[A-Z]\d$/.test(zipCode)) {
        country = 'CA';
    }

    return { street, city, state, zipCode, country };
}

// =========================================================================
// HELPERS
// =========================================================================

/**
 * Issues a fetch and, if Kaleidoscope responds with 401, refreshes the bearer token
 * once and retries the same request. Any non-OK response after the (optional) retry
 * is converted into an Error using `errorMessage`.
 *
 * @param {string} url - Endpoint to call.
 * @param {(token: string) => RequestInit} buildRequest - Builds the fetch options for a token.
 *   Called once initially and again on retry with the refreshed token, since FormData/body
 *   streams cannot be reused across fetch calls.
 * @param {{ current: string }} tokenRef - Mutable holder so the refreshed token is shared
 *   across subsequent calls in the same parse session.
 * @param {string} errorMessage - User-facing message when the request ultimately fails.
 * @returns {Promise<Response>}
 */
async function fetchWithAuthRetry(url, buildRequest, tokenRef, errorMessage) {
    let response = await fetch(url, buildRequest(tokenRef.current));

    if (response.status === 401) {
        tokenRef.current = await refreshBearerToken();
        response = await fetch(url, buildRequest(tokenRef.current));
    }

    if (!response.ok) {
        throw new Error(errorMessage);
    }
    return response;
}

function constructApiUrl(baseUrl, endpoint) {
    const cleanBase = baseUrl.endsWith('/') ? baseUrl.slice(0, -1) : baseUrl;
    const cleanEndpoint = endpoint.startsWith('/')
        ? endpoint.slice(1)
        : endpoint;
    return `${cleanBase}/${cleanEndpoint}`;
}

function calculateTimeout(fileSizeBytes) {
    const mb = fileSizeBytes / (1024 * 1024);
    if (mb < 4) return 15000;
    if (mb < 10) return 35000;
    if (mb <= 15) return 60000;
    return 90000;
}

function delay(ms) {
    return new Promise((resolve) => {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(resolve, ms);
    });
}

function normalizePhone(raw) {
    if (!raw) return '';
    const digits = raw.replace(/\D/g, '');
    if (digits.length >= 10) {
        const d = digits.slice(-10);
        return `${d.slice(0, 3)}-${d.slice(3, 6)}-${d.slice(6)}`;
    }
    return raw;
}

function str(val) {
    if (val === null || val === undefined) return '';
    return String(val);
}

/**
 * Safely gets a value from the gpt_response object by key name.
 * @param {Object} gpt - The gpt_response object
 * @param {string} key - The key to look up
 * @returns {string}
 */
function gptGet(gpt, key) {
    if (!gpt || !key) return '';
    const val = gpt[key];
    if (val === null || val === undefined) return '';
    return String(val);
}

/**
 * Converts various date formats to YYYY-MM-DD for date inputs.
 * Handles: "MM/DD/YYYY", "M/D/YYYY", "YYYY-MM-DD", "MM/DD/YYYY HH:MMam"
 * @param {string} dateStr
 * @returns {string} YYYY-MM-DD or empty string
 */
function formatDateForInput(dateStr) {
    if (!dateStr) return '';
    // Strip time portion if present
    const cleaned = dateStr.split(' ')[0];
    // Already ISO format
    if (/^\d{4}-\d{2}-\d{2}$/.test(cleaned)) return cleaned;
    // MM/DD/YYYY or M/D/YYYY
    const match = cleaned.match(/^(\d{1,2})\/(\d{1,2})\/(\d{4})$/);
    if (match) {
        const month = match[1].padStart(2, '0');
        const day = match[2].padStart(2, '0');
        return `${match[3]}-${month}-${day}`;
    }
    return '';
}

/**
 * Formats a raw FEIN string to XX-XXXXXXX.
 * @param {string} fein
 * @returns {string}
 */
/**
 * Strips currency symbols and commas from a premium string.
 * @param {string} val
 * @returns {string} plain number string or empty
 */
function cleanPremium(val) {
    if (!val) return '';
    const cleaned = String(val).replace(/[$,\s]/g, '');
    return isNaN(Number(cleaned)) ? '' : cleaned;
}

function formatFeinValue(fein) {
    if (!fein) return '';
    const digits = fein.replace(/\D/g, '');
    if (digits.length >= 9) {
        return `${digits.slice(0, 2)}-${digits.slice(2, 9)}`;
    }
    return fein;
}
