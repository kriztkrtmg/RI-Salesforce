/**
 * @description Offset/size pagination request used by GET /api/v1/markets/carriers.
 *
 * Negative offsets and out-of-bounds sizes are clamped silently rather than
 * thrown — callers are exploring with rough URL params, not transacting.
 * The clamped values are surfaced to the response via `RI_MarketsCarrierDTO.PageInfo`.
 */
public with sharing class RI_PageRequest {
    public static final Integer DEFAULT_SIZE = 25;
    public static final Integer MIN_SIZE = 1;
    public static final Integer MAX_SIZE = 100;

    public Integer offset;
    public Integer size;

    /**
     * @description Build a page request with explicit, clamped values.
     * @param offsetInput  Requested offset. null or negative → 0.
     * @param sizeInput    Requested page size. null → DEFAULT_SIZE (25);
     *                     &lt; MIN_SIZE → MIN_SIZE; &gt; MAX_SIZE → MAX_SIZE.
     */
    public RI_PageRequest(Integer offsetInput, Integer sizeInput) {
        this.offset = (offsetInput == null || offsetInput < 0) ? 0 : offsetInput;
        if (sizeInput == null) {
            this.size = DEFAULT_SIZE;
        } else if (sizeInput < MIN_SIZE) {
            this.size = MIN_SIZE;
        } else if (sizeInput > MAX_SIZE) {
            this.size = MAX_SIZE;
        } else {
            this.size = sizeInput;
        }
    }

    /**
     * @description Parse raw query-string values into a clamped page request. Bad numeric input
     *              degrades gracefully to defaults rather than throwing — see the class-level note.
     * @param offsetParam  Raw `offset` query-string value (may be null/blank/non-numeric).
     * @param sizeParam    Raw `size` query-string value (may be null/blank/non-numeric).
     * @return             A page request with offset/size already clamped to legal bounds.
     */
    public static RI_PageRequest parse(String offsetParam, String sizeParam) {
        Integer parsedOffset = null;
        Integer parsedSize = null;
        if (String.isNotBlank(offsetParam)) {
            try {
                parsedOffset = Integer.valueOf(offsetParam);
            } catch (Exception e) {
                parsedOffset = 0;
            }
        }
        if (String.isNotBlank(sizeParam)) {
            try {
                parsedSize = Integer.valueOf(sizeParam);
            } catch (Exception e) {
                parsedSize = DEFAULT_SIZE;
            }
        }
        RI_PageRequest result = new RI_PageRequest(parsedOffset, parsedSize);
        Logger.debug(
            'PageRequest parsed: offset=' +
                result.offset +
                ', size=' +
                result.size +
                ' (raw offset=' +
                offsetParam +
                ', size=' +
                sizeParam +
                ')'
        );
        return result;
    }
}
