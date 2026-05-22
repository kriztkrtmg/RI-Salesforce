/**
 * Input validation for the Markets REST API.
 *
 * Each validator throws RI_ApiRequestValidator.ValidationException carrying the
 * HTTP code to return. Endpoint classes catch it and translate into the
 * { code, message } envelope.
 */
public with sharing class RI_ApiRequestValidator {
    public static final String SOURCE_RENEGADE = 'Renegade';
    public static final String SOURCE_AGENCY_HEIGHT = 'Agency Height';

    public static final String SCOPE_AVAILABLE = 'available';
    public static final String SCOPE_MINE = 'mine';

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

    public class ValidationException extends Exception {
        public Integer httpCode;
        public ValidationException(Integer code, String message) {
            this.setMessage(message);
            this.httpCode = code;
        }
    }

    public static void requireParam(String value, String paramName) {
        if (String.isBlank(value)) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Missing required parameter: ' + paramName);
        }
    }

    public static void validateSource(String source) {
        requireParam(source, 'source');
        if (!ALLOWED_SOURCES.contains(source)) {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid source: ' + source + '. Allowed values: Renegade, Agency Height'
            );
        }
    }

    public static void validateStateCode(String state) {
        if (state == null)
            return;
        if (!US_STATES.contains(state.toUpperCase())) {
            throw new ValidationException(RI_ApiErrorCode.BAD_REQUEST, 'Invalid state code: ' + state);
        }
    }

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
     * Normalize the optional `scope` query param. Blank/null collapses to
     * 'available' (back-compat default). Accepted values are case-insensitive;
     * the canonical lowercase form is returned for the service layer to switch on.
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

    public static void validateAppointmentType(String appointmentType) {
        if (appointmentType == null)
            return;
        if (appointmentType != 'Wholesale' && appointmentType != 'Direct' && appointmentType != 'JustInTime') {
            throw new ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Invalid appointmentType: ' + appointmentType + '. Allowed values: Wholesale, Direct, JustInTime'
            );
        }
    }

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
     * Per-source authorization stub. Will be wired to a custom permission
     * (e.g. RNG_MarketsAPI_AgencyHeight) in a follow-up. Allows everything today.
     */
    public static void assertAuthorizedForSource(String source) {
        return;
    }
}
