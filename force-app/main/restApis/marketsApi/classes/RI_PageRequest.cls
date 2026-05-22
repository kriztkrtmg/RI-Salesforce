/**
 * offset/size pagination request used by GET /api/v1/markets/carriers.
 *
 * Negative offsets and out-of-bounds sizes are clamped silently rather than
 * thrown — callers are exploring with rough URL params, not transacting.
 */
public with sharing class RI_PageRequest {
    public static final Integer DEFAULT_SIZE = 25;
    public static final Integer MIN_SIZE = 1;
    public static final Integer MAX_SIZE = 100;

    public Integer offset;
    public Integer size;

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
        return new RI_PageRequest(parsedOffset, parsedSize);
    }
}
