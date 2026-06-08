/**
 * @description Body validation for the Appointment Request API (POST
 *              /api/v1/markets/appointment-requests).
 *
 * Sibling to `RI_ApiRequestValidator`; throws the SAME
 * `RI_ApiRequestValidator.ValidationException` so the endpoint's existing
 * catch block can forward the carried HTTP code into the envelope.
 *
 * Split of concerns:
 *   - Shape / presence / format errors → 400 BAD_REQUEST.
 *   - Business-rule violations on otherwise well-formed input
 *     (expectedPoliciesBoundPerMonth < 0) → 422 UNPROCESSABLE_ENTITY.
 *   - Agent / carrier resolution (→ 404) is intentionally NOT here; it needs a
 *     query and lives in `RI_AppointmentRequestService`.
 *
 * The US-state set is owned by `RI_ApiRequestValidator.validateStateCodes` so
 * it is defined in exactly one place.
 */
public with sharing class RI_AppointmentRequestValidator {
    private static final Integer MAX_CALLBACK_URL_LENGTH = 255;
    private static final Integer MAX_SHORT_TEXT_LENGTH = 140;

    /**
     * @description Validate the full create request body. Runs source, agent/carrier shape,
     *              states, LOBs, required free-text, the expected-policies floor, and the
     *              callback URL. Field-resolution (agent/carrier existence) is left to the service.
     * @param body  Parsed request DTO (never null; `parse` returns an empty DTO for a blank body).
     * @throws RI_ApiRequestValidator.ValidationException  400 for shape/format issues,
     *                                                      422 for business-rule violations.
     */
    public static void validate(RI_AppointmentRequestCreateDTO body) {
        Logger.debug('Validating appointment request body for source: ' + body.source);
        RI_ApiRequestValidator.validateSource(body.source);
        RI_ApiRequestValidator.requireParam(body.agentId, 'agentId');
        validateCarrierIdShape(body.carrierId);
        RI_ApiRequestValidator.validateStateCodes(body.statesAppliedFor, 'statesAppliedFor');
        validateLobs(body.targetLOBs);
        RI_ApiRequestValidator.requireParam(body.whyDoYouNeedThisCarrier, 'whyDoYouNeedThisCarrier');
        validateRequiredShortText(body.typeOfTargetClient, 'typeOfTargetClient');
        validateRequiredShortText(body.targetingSpecificAreas, 'targetingSpecificAreas');
        validateExpectedPolicies(body.expectedPoliciesBoundPerMonth);
        validateCallbackUrl(body.statusCallbackUrl);
        validateExternalRequestId(body.externalRequestId);
    }

    /**
     * @description Validate that carrierId is present and a syntactically valid 15/18-char Account Id.
     *              Existence / visibility is checked later in the service (→ 404).
     * @param carrierId  Raw carrier Id from the body.
     * @throws RI_ApiRequestValidator.ValidationException  400 when missing or not an Account Id.
     */
    private static void validateCarrierIdShape(String carrierId) {
        RI_ApiRequestValidator.requireParam(carrierId, 'carrierId');
        // Reuse the canonical Id-shape check (length + SObjectType == Account).
        RI_ApiRequestValidator.validateCarrierId(carrierId);
    }

    /**
     * @description Validate the required targetLOBs list: ≥1 entry, none blank.
     * @param lobs  Lines of business from the body.
     * @throws RI_ApiRequestValidator.ValidationException  400 when null/empty or any entry is blank.
     */
    private static void validateLobs(List<String> lobs) {
        if (lobs == null || lobs.isEmpty()) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Missing required parameter: targetLOBs'
            );
        }
        for (String lob : lobs) {
            if (String.isBlank(lob)) {
                throw new RI_ApiRequestValidator.ValidationException(
                    RI_ApiErrorCode.BAD_REQUEST,
                    'targetLOBs must not contain blank values'
                );
            }
        }
    }

    /**
     * @description Validate a required short free-text field: non-blank after trim and ≤140 chars.
     * @param value      Raw value from the body.
     * @param paramName  Public-facing field name for the error message.
     * @throws RI_ApiRequestValidator.ValidationException  400 when blank or over the length cap.
     */
    private static void validateRequiredShortText(String value, String paramName) {
        RI_ApiRequestValidator.requireParam(value, paramName);
        if (value.length() > MAX_SHORT_TEXT_LENGTH) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                paramName + ' exceeds ' + MAX_SHORT_TEXT_LENGTH + ' characters'
            );
        }
    }

    /**
     * @description Validate the required expectedPoliciesBoundPerMonth: present and ≥ 0.
     *              A negative value is a business-rule violation → 422; a missing value → 400.
     * @param value  Integer from the body (null when omitted).
     * @throws RI_ApiRequestValidator.ValidationException  400 when null, 422 when negative.
     */
    private static void validateExpectedPolicies(Integer value) {
        if (value == null) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Missing required parameter: expectedPoliciesBoundPerMonth'
            );
        }
        if (value < 0) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.UNPROCESSABLE_ENTITY,
                'expectedPoliciesBoundPerMonth must be greater than or equal to 0'
            );
        }
    }

    /**
     * @description Validate the required statusCallbackUrl: present, HTTPS, and ≤255 chars.
     *              Host-allowlist enforcement happens at Callback__c insert in the service.
     * @param url  Raw callback URL from the body.
     * @throws RI_ApiRequestValidator.ValidationException  400 when missing, non-HTTPS, or too long.
     */
    private static void validateCallbackUrl(String url) {
        RI_ApiRequestValidator.requireParam(url, 'statusCallbackUrl');
        if (url.length() > MAX_CALLBACK_URL_LENGTH) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'statusCallbackUrl exceeds ' + MAX_CALLBACK_URL_LENGTH + ' characters'
            );
        }
        if (!url.toLowerCase().startsWith('https://')) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'statusCallbackUrl must be an HTTPS URL'
            );
        }
    }

    /**
     * @description Validate the optional externalRequestId: when present, ≤64 chars.
     * @param externalRequestId  Raw idempotency key from the body; blank is allowed (no-op).
     * @throws RI_ApiRequestValidator.ValidationException  400 when present and over 64 chars.
     */
    private static void validateExternalRequestId(String externalRequestId) {
        if (String.isBlank(externalRequestId)) {
            return;
        }
        if (externalRequestId.length() > 64) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'externalRequestId exceeds 64 characters'
            );
        }
    }
}
