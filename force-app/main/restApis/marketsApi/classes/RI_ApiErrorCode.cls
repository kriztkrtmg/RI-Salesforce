/**
 * @description HTTP status code constants and default messages for the Markets REST API.
 *
 * Status codes are reused across `RI_MarketsCarriersListAPI`,
 * `RI_MarketsCarrierDetailAPI`, and `RI_MarketsCarriersSearchAPI` so the
 * envelope `code` is consistent across endpoints.
 */
public with sharing class RI_ApiErrorCode {
    public static final Integer OK = 200;
    public static final Integer CREATED = 201;
    public static final Integer BAD_REQUEST = 400;
    public static final Integer UNAUTHORIZED = 401;
    public static final Integer FORBIDDEN = 403;
    public static final Integer NOT_FOUND = 404;
    public static final Integer CONFLICT = 409;
    public static final Integer UNPROCESSABLE_ENTITY = 422;
    public static final Integer SERVER_ERROR = 500;

    public static final String MSG_OK = 'Success';
    public static final String MSG_CREATED = 'Created';
    public static final String MSG_BAD_REQUEST = 'Bad Request';
    public static final String MSG_UNAUTHORIZED = 'Missing or invalid OAuth token';
    public static final String MSG_FORBIDDEN = 'Forbidden';
    public static final String MSG_NOT_FOUND = 'Not Found';
    public static final String MSG_CONFLICT = 'Conflict';
    public static final String MSG_UNPROCESSABLE_ENTITY = 'Unprocessable Entity';
    public static final String MSG_SERVER_ERROR = 'Internal Server Error';
}
