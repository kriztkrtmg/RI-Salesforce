/**
 * @description Canonical { code, message, data } JSON envelope for the Markets REST API.
 *
 * Serialization suppresses null fields recursively, which lets nested DTOs
 * (e.g. CarrierSummary.appointments) be omitted when not populated. Error
 * responses therefore emit { code, message } without a data key.
 */
public with sharing class RI_ApiResponseEnvelope {
    public Integer code;
    public String message;
    public Object data;

    /**
     * @description Build an envelope explicitly. Prefer `success(...)` / `error(...)` for the common shapes.
     * @param code     HTTP status code mirrored from `RI_ApiErrorCode`.
     * @param message  Human-readable status message.
     * @param data     Response payload (typed DTO) or null for error responses.
     */
    public RI_ApiResponseEnvelope(Integer code, String message, Object data) {
        this.code = code;
        this.message = message;
        this.data = data;
    }

    /**
     * @description Build a 200 envelope wrapping the given payload.
     * @param data  Response payload (typed DTO).
     * @return      Envelope with code=200, message='Success', data=payload.
     */
    public static RI_ApiResponseEnvelope success(Object data) {
        return new RI_ApiResponseEnvelope(RI_ApiErrorCode.OK, RI_ApiErrorCode.MSG_OK, data);
    }

    /**
     * @description Build a 201 envelope wrapping a newly created resource. Used by write
     *              endpoints (e.g. the Appointment Request API) to distinguish a fresh
     *              create from an idempotent replay (which uses `success(...)` → 200).
     * @param data  Response payload (typed DTO) representing the created resource.
     * @return      Envelope with code=201, message='Created', data=payload.
     */
    public static RI_ApiResponseEnvelope created(Object data) {
        return new RI_ApiResponseEnvelope(RI_ApiErrorCode.CREATED, RI_ApiErrorCode.MSG_CREATED, data);
    }

    /**
     * @description Build an error envelope with no payload. The null `data` is stripped at serialization.
     * @param code     HTTP status code from `RI_ApiErrorCode`.
     * @param message  Caller-supplied error description.
     * @return         Envelope with the given code/message and data=null.
     */
    public static RI_ApiResponseEnvelope error(Integer code, String message) {
        return new RI_ApiResponseEnvelope(code, message, null);
    }

    /**
     * @description Build a 500 envelope that surfaces the underlying exception detail in `data`
     *              (type, message, line, and the Nebula transaction id for log correlation) so a
     *              caller can see *why* the request failed instead of a bare "Internal Server Error".
     *
     *              SECURITY: this intentionally exposes internal error detail to the API caller.
     *              That is useful for trusted-partner debugging but can leak object/field/class
     *              names. Gate it behind a config flag before GA if internal detail must not leak
     *              to external consumers.
     * @param e  The unhandled exception caught by the endpoint.
     * @return   Envelope with code=500, the generic status message, and a `data` detail object.
     */
    public static RI_ApiResponseEnvelope serverError(Exception e) {
        Map<String, Object> detail = new Map<String, Object>{
            'type' => e.getTypeName(),
            'detail' => e.getMessage(),
            'line' => e.getLineNumber(),
            'transactionId' => Logger.getTransactionId()
        };
        return new RI_ApiResponseEnvelope(RI_ApiErrorCode.SERVER_ERROR, RI_ApiErrorCode.MSG_SERVER_ERROR, detail);
    }

    /**
     * @description Serialize this envelope and write it to the given REST response.
     *              Sets the response status code from `this.code`, the Content-Type
     *              header to `application/json`, and the body to the JSON of this
     *              envelope with null fields suppressed.
     * @param res  Salesforce REST response to mutate. Caller owns the lifecycle; this
     *             method does not flush or terminate.
     */
    public void writeTo(RestResponse res) {
        res.statusCode = this.code;
        res.addHeader('Content-Type', 'application/json');
        res.responseBody = Blob.valueOf(JSON.serialize(this, true));
        Logger.debug('Writing API response: code=' + this.code + ', message=' + this.message);
    }
}
