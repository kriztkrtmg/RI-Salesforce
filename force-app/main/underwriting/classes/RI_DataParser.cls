/**
 * @description Utility class for parsing and validating data types.
 * Extracted from RI_SubmitToUnderwriterController to reduce complexity.
 */
public class RI_DataParser {
    /**
     * @description Parses the date business started from the data object.
     * @param dateBusinessStartedObj the date object to parse
     * @return the parsed Date or null if parsing fails
     */
    public static Date parseDateBusinessStarted(Object dateBusinessStartedObj) {
        if (dateBusinessStartedObj == null || dateBusinessStartedObj == '') {
            return null;
        }

        if (dateBusinessStartedObj instanceof Date) {
            return (Date) dateBusinessStartedObj;
        }

        if (dateBusinessStartedObj instanceof String) {
            String dateStr = (String) dateBusinessStartedObj;
            if (dateStr != null && dateStr.trim() != '') {
                try {
                    return Date.valueOf(dateStr);
                } catch (Exception e) {
                    // If date parsing fails, return null
                    return null;
                }
            }
        }

        return null;
    }

    /**
     * @description Parses a value to Decimal, handling both String and numeric inputs.
     * @param value the value to parse
     * @return the parsed Decimal or null if parsing fails
     */
    public static Decimal parseDecimal(Object value) {
        if (value == null) {
            return null;
        }

        if (value instanceof Decimal) {
            return (Decimal) value;
        }

        if (value instanceof Integer) {
            return (Decimal) value;
        }

        if (value instanceof String) {
            String strValue = (String) value;
            if (strValue.trim() == '') {
                return null;
            }
            try {
                return Decimal.valueOf(strValue);
            } catch (Exception e) {
                return null;
            }
        }

        return null;
    }
}
