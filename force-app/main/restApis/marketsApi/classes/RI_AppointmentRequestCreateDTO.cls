/**
 * @description POST /api/v1/markets/appointment-requests request body.
 *
 * Mirrors the §2 contract of appointment-request-api.md. All fields except
 * `externalRequestId` are required; validation lives in
 * `RI_AppointmentRequestValidator` (shape/business rules) and
 * `RI_AppointmentRequestService` (agent/carrier resolution → 404).
 *
 * The DTO is intentionally a flat bag of raw inputs — no defaulting or
 * normalization happens here so the idempotency body hash is computed over the
 * partner's verbatim payload.
 */
public with sharing class RI_AppointmentRequestCreateDTO {
    public String source;
    public String agentId;
    public String carrierId;
    public List<String> statesAppliedFor;
    public List<String> targetLOBs;
    public String whyDoYouNeedThisCarrier;
    public String typeOfTargetClient;
    public String targetingSpecificAreas;
    public Integer expectedPoliciesBoundPerMonth;
    public String statusCallbackUrl;
    public String externalRequestId;

    /**
     * @description Deserialize a raw JSON body into a create request DTO.
     *              Blank/null body returns an empty DTO so the endpoint can apply its
     *              required-field validation and surface a consistent 400.
     * @param body  Raw request body text.
     * @return      Populated DTO; never null.
     * @throws System.JSONException  When the body is non-blank and not valid JSON or does
     *                               not match the DTO shape. The endpoint catches this and
     *                               translates it into HTTP 400.
     */
    public static RI_AppointmentRequestCreateDTO parse(String body) {
        if (String.isBlank(body)) {
            Logger.debug('Appointment request body is blank; returning empty DTO');
            return new RI_AppointmentRequestCreateDTO();
        }
        Logger.debug('Parsing appointment request body (' + body.length() + ' chars)');
        return (RI_AppointmentRequestCreateDTO) JSON.deserialize(body, RI_AppointmentRequestCreateDTO.class);
    }
}
