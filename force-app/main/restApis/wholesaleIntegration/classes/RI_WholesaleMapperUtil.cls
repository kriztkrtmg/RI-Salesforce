/**
 * @description Utility helpers for Wholesale mapping.
 * Extracted from RI_WholesaleMapper to keep the mapper focused on field mapping
 * and to reduce cyclomatic complexity in that class.
 */
public class RI_WholesaleMapperUtil {
    /**
     * @description Safely converts a string to a date
     * @param value The string to convert
     * @return The date or null if the string is blank or invalid
     */
    public static Date safeToDate(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return Date.valueOf(value);
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Safely converts a string to an integer
     * @param value The string to convert
     * @return The integer or null if the string is blank or invalid
     */
    public static Integer safeToInteger(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return Integer.valueOf(value);
        } catch (Exception e) {
            Logger.warn('RI_WholesaleMapperUtil.safeToInteger: invalid integer value="' + value + '"');
            return null;
        }
    }

    /**
     * @description Safely converts a string to a decimal
     * @param value The string to convert
     * @return The decimal or null if the string is blank or invalid
     */
    public static Decimal safeToDecimal(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return Decimal.valueOf(value);
        } catch (Exception e) {
            Logger.warn('RI_WholesaleMapperUtil.safeToDecimal: invalid decimal value="' + value + '"');
            return null;
        }
    }
}
