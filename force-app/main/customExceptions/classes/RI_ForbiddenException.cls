/**
 * @description Thrown when the caller is authenticated but lacks the
 *              authorization required for the requested action. REST handlers
 *              map this to HTTP 403.
 */
public class RI_ForbiddenException extends Exception {
}
