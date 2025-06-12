/**
 * @description Utility class for mapping and parsing coverage values in the Quote Rush Product Liability system.
 * Handles conversion of string values to decimal amounts, including deductible calculations
 * with support for dollar amounts and percentage-based values.
 */
public class RI_QuoteRushPLCoverageValueMapper {
    /**
     * @description Converts a string value to a decimal, with error handling for invalid formats
     * @param value The string value to convert to decimal
     * @return Decimal value if conversion successful, 0 if null/empty/invalid
     */
    public static Decimal getDecimalValue(String value) {
        if (String.isNotBlank(value) && value != '-1') {
            try {
                return Decimal.valueOf(value);
            } catch (Exception e) {
                Logger.info(
                    'Invalid number format received in RI_QuoteRushPLCoverageValueMapper.getDecimalValue method: ' +
                    value
                );
            }
        }
        return 0;
    }

    /**
     * @description Calculates deductible amount based on string input and dwelling limit.
     * Supports dollar amounts (e.g., "$1,000"), percentage amounts (e.g., "5%"), and exclusions.
     * @param value The deductible value as a string (dollar amount, percentage, or "Excluded")
     * @param dwellingLimit The dwelling limit used for percentage calculations
     * @return Decimal deductible amount, or null for excluded/invalid values
     */
    public static Decimal getDeductible(String value, Decimal dwellingLimit) {
        if (String.isBlank(value)) {
            return null;
        }
        if (value.equalsIgnoreCase('Excluded')) {
            return null;
        }
        if (value.startsWith('$')) {
            return parseDollarAmount(value);
        }
        if (value.endsWith('%')) {
            return parsePercentageAmount(value, dwellingLimit);
        }
        return null;
    }

    /**
     * @description Parses a dollar amount string into a decimal value.
     * Removes dollar sign, commas, and spaces before conversion.
     * @param value Dollar amount string (e.g., "$1,000", "$500")
     * @return Decimal value of the dollar amount, or null if parsing fails
     */
    private static Decimal parseDollarAmount(String value) {
        try {
            // Remove $ and commas, then convert to decimal
            String cleanValue = value.substring(1).replace(',', '').replace(' ', '');
            return Decimal.valueOf(cleanValue);
        } catch (Exception e) {
            Logger.info('Invalid dollar amount format: ' + value);
            return null;
        }
    }

    /**
     * @description Parses a percentage amount string and calculates the actual deductible
     * based on the dwelling limit.
     * @param value Percentage string (e.g., "5%", "2.5%")
     * @param dwellingLimit The dwelling limit to calculate percentage against
     * @return Decimal value representing the calculated deductible amount, or null if calculation fails
     */
    private static Decimal parsePercentageAmount(String value, Decimal dwellingLimit) {
        try {
            // Remove % and convert to decimal
            String percentageStr = value.substring(0, value.length() - 1).replace(' ', '');
            Decimal percentage = Decimal.valueOf(percentageStr);

            // Calculate percentage of dwelling limit
            if (dwellingLimit != null && dwellingLimit > 0) {
                return (dwellingLimit * percentage) / 100;
            }

            Logger.info('Cannot calculate percentage deductible - dwelling limit not set or invalid');
            return null;
        } catch (Exception e) {
            Logger.info('Invalid percentage format: ' + value);
            return null;
        }
    }
}
