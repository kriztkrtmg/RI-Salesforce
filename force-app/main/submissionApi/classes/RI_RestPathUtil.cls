/**
 * @description Helpers for parsing REST URL path segments.
 *              Apex's EncodingUtil.urlDecode follows form-encoding semantics
 *              ("+" → space), which is wrong for URL path segments per
 *              RFC 3986 (where "+" is a literal). Path segments may contain
 *              "+" verbatim (common in Salesforce usernames) and percent-
 *              encoded sequences like %20, %40, %2B. This helper handles
 *              both correctly.
 */
public class RI_RestPathUtil {
    /**
     * @description Decodes a single URL path segment. Preserves literal "+"
     *              while still decoding %XX escapes.
     */
    public static String decodePathSegment(String segment) {
        if (String.isBlank(segment)) {
            return segment;
        }
        // Escape literal "+" so urlDecode does not turn it into a space,
        // then run the standard decoder for %XX escapes.
        String escaped = segment.replace('+', '%2B');
        return EncodingUtil.urlDecode(escaped, 'UTF-8');
    }

    /**
     * @description Returns the portion of `uri` after `basePath`, with leading
     *              and trailing slashes stripped. Returns null when nothing
     *              remains. Does NOT decode — caller decodes individual segments.
     */
    public static String tailAfter(String uri, String basePath) {
        if (String.isBlank(uri)) {
            return null;
        }
        String tail = uri.substringAfter(basePath);
        if (tail.startsWith('/')) {
            tail = tail.substring(1);
        }
        if (tail.endsWith('/')) {
            tail = tail.substring(0, tail.length() - 1);
        }
        return String.isBlank(tail) ? null : tail;
    }
}
