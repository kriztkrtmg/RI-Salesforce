/**
 * @description Input validation for the Markets REST API.
 *
 * Each validator throws `RI_ApiRequestValidator.ValidationException` carrying the
 * HTTP code to return. Endpoint classes catch it and translate into the
 * `{ code, message }` envelope produced by `RI_ApiResponseEnvelope`.
 *
 * Validators that accept an optional value (state, naics, regulation,
 * appointmentType, scope) treat null/blank as "no constraint" and return
 * without throwing; required-value validators (source, carrierId) throw on
 * missing input.
 */
public with sharing class RI_ApiRequestValidator {
    public static final String SOURCE_RENEGADE = 'Renegade';
    public static final String SOURCE_AGENCY_HEIGHT = 'Agency Height';

    public static final String SCOPE_AVAILABLE = 'available';
    public static final String SCOPE_MINE = 'mine';

    public static final Integer SEARCH_TEXT_MAX_LENGTH = 255;

    private static final Set<String> ALLOWED_SOURCES = new Set<String>{ SOURCE_RENEGADE, SOURCE_AGENCY_HEIGHT };

    private static final Set<String> ALLOWED_SCOPES = new Set<String>{ SCOPE_AVAILABLE, SCOPE_MINE };

    private static final Set<String> US_STATES = new Set<String>{
        'AK',
        'AL',
        'AR',
        'AZ',
        'CA',
        'CO',
        'CT',
        'DC',
        'DE',
        'FL',
        'GA',
        'HI',
        'IA',
        'ID',
        'IL',
        'IN',
        'KS',
        'KY',
        'LA',
        'MA',
        'MD',
        'ME',
        'MI',
        'MN',
        'MO',
        'MS',
        'MT',
        'NC',
        'ND',
        'NE',
        'NH',
        'NJ',
        'NM',
        'NV',
        'NY',
        'OH',
        'OK',
        'OR',
        'PA',
        'RI',
        'SC',
        'SD',
        'TN',
        'TX',
        'UT',
        'VA',
        'VT',
        'WA',
        'WI',
        'WV',
        'WY'
    };

    private static final Pattern NAICS_PATTERN = Pattern.compile('^[0-9]{3,6}$');

    /**
     * @description Validation failure carrying the HTTP code the endpoint should return.
     *              Catch this in an endpoint and forward to `RI_ApiResponseEnvelope.error(...)`.
     */
    public class ValidationException extends Exception {
        public Integer httpCode;

        /**
         * @description Construct a ValidationException carrying the HTTP status to return and a caller-facing message.
         * @param code     HTTP status code to return (typically `RI_ApiErrorCode.BAD_REQUEST`).
         * @param message  Caller-facing description of the validation failure.
         */
        public ValidationException(Integer code, String message) {
            this.setMessage(message);
            this.httpCode = code;
        }
    }

    /**
     * @description Assert that a required parameter is present (non-null and not blank).
     * @param value      Raw value pulled from the query string or request body.
     * @param paramName  Public-facing name surfaced in the error message.
     * @throws ValidationException  HTTP 400 when the value is null or blank.
     */
    public static void requireParam(String value, String paramName) {
        if (String.isBlank(value)) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Missing required parameter: ' + paramName);
        }
    }

    /**
     * @description Validate the required `source` query/body param.
     *              Match is case-sensitive against the canonical strings 'Renegade' and 'Agency Height'.
     * @param source  Raw source value (case-sensitive).
     * @throws ValidationException  HTTP 400 when the value is missing or not one of the allowed sources.
     */
    public static void validateSource(String source) {
        requireParam(source, 'source');
        if (!ALLOWED_SOURCES.contains(source)) {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid source: ' + source + '. Allowed values: Renegade, Agency Height'
            );
        }
    }

    /**
     * @description Validate an optional 2-character US state code. Match is case-insensitive.
     * @param state  Raw state code; null is a no-op (filter not supplied).
     * @throws ValidationException  HTTP 400 when the value is non-null and not a recognized US state.
     */
    public static void validateStateCode(String state) {
        if (state == null)
            return;
        if (!US_STATES.contains(state.toUpperCase())) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Invalid state code: ' + state);
        }
    }

    /**
     * @description Validate a required, non-empty list of 2-character US state codes. Each code is
     *              matched case-insensitively against the canonical US_STATES set. Shared by the
     *              Appointment Request API (`RI_AppointmentRequestValidator`) so the state set is
     *              defined in exactly one place.
     * @param states     State codes to validate. null/empty throws (the caller requires ≥1 state).
     * @param paramName  Public-facing field name surfaced in the error message.
     * @throws ValidationException  HTTP 400 when the list is null/empty or any code is not a US state.
     */
    public static void validateStateCodes(List<String> states, String paramName) {
        if (states == null || states.isEmpty()) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Missing required parameter: ' + paramName);
        }
        for (String state : states) {
            if (String.isBlank(state) || !US_STATES.contains(state.toUpperCase())) {
                throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Invalid state code: ' + state);
            }
        }
    }

    /**
     * @description Validate an optional NAICS code. Allowed shape is 3–6 digits.
     * @param naics  Raw NAICS code; null is a no-op (filter not supplied).
     * @throws ValidationException  HTTP 400 when the value is non-null and does not match `^[0-9]{3,6}$`.
     */
    public static void validateNaics(String naics) {
        if (naics == null)
            return;
        if (!NAICS_PATTERN.matcher(naics).matches()) {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid NAICS code: ' + naics + '. Expected 3-6 digits.'
            );
        }
    }

    /**
     * @description Validate an optional regulation filter. Accepts 'Admitted' or 'Non-Admitted' (case-sensitive).
     * @param regulation  Raw regulation value; null is a no-op (filter not supplied).
     * @throws ValidationException  HTTP 400 when the value is non-null and not one of the allowed regulations.
     */
    public static void validateRegulation(String regulation) {
        if (regulation == null)
            return;
        if (regulation != 'Admitted' && regulation != 'Non-Admitted') {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid regulation: ' + regulation + '. Allowed values: Admitted, Non-Admitted'
            );
        }
    }

    /**
     * @description Normalize the optional `scope` query param. Blank/null collapses to
     *              'available' (back-compat default). Accepted values are case-insensitive;
     *              the canonical lowercase form is returned for the service layer to switch on.
     * @param scope  Raw scope value from the query string. null/blank → 'available'.
     * @return       Canonical lowercase scope, either 'available' or 'mine'.
     * @throws ValidationException  HTTP 400 when the value is non-blank and not 'available' or 'mine'
     *                              (case-insensitive).
     */
    public static String validateScope(String scope) {
        if (String.isBlank(scope)) {
            return SCOPE_AVAILABLE;
        }
        String normalized = scope.toLowerCase();
        if (!ALLOWED_SCOPES.contains(normalized)) {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid scope: ' + scope + '. Allowed values: available, mine'
            );
        }
        return normalized;
    }

    /**
     * @description Normalize the optional free-text `searchText` filter. Blank/null collapses to
     *              null ("no filter"); otherwise the value is trimmed. Enforces a max length so an
     *              oversized term can't drive a pathological LIKE scan.
     * @param searchText  Raw search term from the query string or request body.
     * @return            Trimmed term, or null when blank.
     * @throws ValidationException  HTTP 400 when the trimmed term exceeds `SEARCH_TEXT_MAX_LENGTH`.
     */
    public static String normalizeSearchText(String searchText) {
        if (String.isBlank(searchText)) {
            return null;
        }
        String trimmed = searchText.trim();
        if (trimmed.length() > SEARCH_TEXT_MAX_LENGTH) {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'searchText exceeds maximum length of ' + SEARCH_TEXT_MAX_LENGTH + ' characters'
            );
        }
        return trimmed;
    }

    /**
     * @description Validate an optional appointment-type filter. Accepts 'Wholesale', 'Direct', or 'Just In Time'.
     * @param appointmentType  Raw value; null is a no-op (filter not supplied).
     * @throws ValidationException  HTTP 400 when the value is non-null and not one of the allowed types.
     */
    public static void validateAppointmentType(String appointmentType) {
        if (appointmentType == null)
            return;
        if (appointmentType != 'Wholesale' && appointmentType != 'Direct' && appointmentType != 'Just In Time') {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid appointmentType: ' + appointmentType + '. Allowed values: Wholesale, Direct, Just In Time'
            );
        }
    }

    /**
     * @description Validate and parse a required carrier Id path segment. The Id must be 15 or 18
     *              characters and resolve to the `Account` SObject type.
     * @param carrierId  Raw Id captured from `/carriers/{carrierId}`.
     * @return           Parsed `Id` value, guaranteed to be an Account Id.
     * @throws ValidationException  HTTP 400 when the value is missing, wrong length, malformed,
     *                              or refers to a non-Account SObject type.
     */
    public static Id validateCarrierId(String carrierId) {
        requireParam(carrierId, 'carrierId');
        if (carrierId.length() != 15 && carrierId.length() != 18) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Invalid carrier Id: ' + carrierId);
        }
        try {
            Id parsed = Id.valueOf(carrierId);
            if (parsed.getSObjectType() != Account.SObjectType) {
                throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Invalid carrier Id: ' + carrierId);
            }
            return parsed;
        } catch (ValidationException ve) {
            throw ve;
        } catch (Exception e) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Invalid carrier Id: ' + carrierId);
        }
    }

    /**
     * @description Per-source authorization hook. Stub today — allows every request.
     *              Will be wired to a custom permission (e.g. `RNG_MarketsAPI_AgencyHeight`)
     *              in a follow-up; endpoints already invoke this hook so the wiring is
     *              localized to this method.
     * @param source  Validated source string (call `validateSource` first).
     */
    public static void assertAuthorizedForSource(String source) {
        // Stub authorization hook — log for traceability of which source was authorized.
        Logger.debug('assertAuthorizedForSource (stub - allow) for source: ' + source);
        return;
    }
}
