/**
 * Canonical { code, message, data } JSON envelope for the Markets REST API.
 *
 * Serialization suppresses null fields recursively, which lets nested DTOs
 * (e.g. CarrierSummary.appointments) be omitted when not populated. Error
 * responses therefore emit { code, message } without a data key.
 */
public with sharing class RI_ApiResponseEnvelope {
    public Integer code;
    public String message;
    public Object data;

    public RI_ApiResponseEnvelope(Integer code, String message, Object data) {
        this.code = code;
        this.message = message;
        this.data = data;
    }

    public static RI_ApiResponseEnvelope success(Object data) {
        return new RI_ApiResponseEnvelope(RI_ApiErrorCode.OK, RI_ApiErrorCode.MSG_OK, data);
    }

    public static RI_ApiResponseEnvelope error(Integer code, String message) {
        return new RI_ApiResponseEnvelope(code, message, null);
    }

    public void writeTo(RestResponse res) {
        res.statusCode = this.code;
        res.addHeader('Content-Type', 'application/json');
        res.responseBody = Blob.valueOf(JSON.serialize(this, true));
    }
}
