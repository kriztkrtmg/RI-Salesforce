/**
 * @description Utility class for fuzzy address matching that handles variations
 * in street types (St. vs Street), apartment/unit numbers, and other address formatting differences.
 * This class provides normalized address keys that can match addresses despite common variations.
 */
public with sharing class RI_AddressFuzzyMatcher {
    
    /**
     * @description Map of street type abbreviations to their normalized form
     * This handles variations like "St", "St.", "Street", "Ave", "Avenue", etc.
     */
    private static final Map<String, String> STREET_TYPE_NORMALIZATIONS = new Map<String, String>{
        // Street variations
        'st' => 'st',
        'st.' => 'st',
        'street' => 'st',
        'str' => 'st',
        // Avenue variations
        'ave' => 'ave',
        'ave.' => 'ave',
        'avenue' => 'ave',
        'av' => 'ave',
        'av.' => 'ave',
        // Road variations
        'rd' => 'rd',
        'rd.' => 'rd',
        'road' => 'rd',
        // Drive variations
        'dr' => 'dr',
        'dr.' => 'dr',
        'drive' => 'dr',
        // Lane variations
        'ln' => 'ln',
        'ln.' => 'ln',
        'lane' => 'ln',
        // Court variations
        'ct' => 'ct',
        'ct.' => 'ct',
        'court' => 'ct',
        // Circle variations
        'cir' => 'cir',
        'cir.' => 'cir',
        'circle' => 'cir',
        // Boulevard variations
        'blvd' => 'blvd',
        'blvd.' => 'blvd',
        'boulevard' => 'blvd',
        // Parkway variations
        'pkwy' => 'pkwy',
        'pkwy.' => 'pkwy',
        'parkway' => 'pkwy',
        // Place variations
        'pl' => 'pl',
        'pl.' => 'pl',
        'place' => 'pl',
        // Way variations
        'way' => 'way',
        // Square variations
        'sq' => 'sq',
        'sq.' => 'sq',
        'square' => 'sq',
        // Point variations
        'pt' => 'pt',
        'pt.' => 'pt',
        'point' => 'pt',
        // Trail variations
        'trl' => 'trl',
        'trl.' => 'trl',
        'trail' => 'trl',
        // Highway variations
        'hwy' => 'hwy',
        'hwy.' => 'hwy',
        'highway' => 'hwy'
    };
    
    /**
     * @description Map of direction abbreviations to their normalized form
     * This handles variations like "North" vs "N", "Southwest" vs "SW", etc.
     */
    private static final Map<String, String> DIRECTION_NORMALIZATIONS = new Map<String, String>{
        'north' => 'n', 'n.' => 'n',
        'south' => 's', 's.' => 's',
        'east' => 'e', 'e.' => 'e',
        'west' => 'w', 'w.' => 'w',
        'northeast' => 'ne', 'ne.' => 'ne',
        'northwest' => 'nw', 'nw.' => 'nw',
        'southeast' => 'se', 'se.' => 'se',
        'southwest' => 'sw', 'sw.' => 'sw'
    };
    
    /**
     * @description Patterns for apartment/unit/suite identifiers
     * These are used to extract and normalize unit numbers
     */
    private static final Set<String> UNIT_IDENTIFIERS = new Set<String>{
        'apt', 'apartment', 'apt.', 'apt#', 'apt #',
        'unit', 'unit.', 'unit#', 'unit #',
        'suite', 'suite.', 'suite#', 'suite #', 'ste', 'ste.', 'ste #',
        '#', 'no', 'no.', 'number', 'num', 'num.'
    };
    
    /**
     * @description Builds a normalized address key for fuzzy matching
     * This method handles:
     * - Street type variations (St. vs Street)
     * - Apartment/unit/suite number variations
     * - Punctuation and spacing differences
     * - Case insensitivity
     * 
     * @param address Street address (e.g., "123 Main St. Apt 5")
     * @param city City name
     * @param state State code or name
     * @param postalCode Postal/ZIP code
     * @return Normalized address key for matching
     */
    public static String buildNormalizedAddressKey(String address, String city, String state, String postalCode) {
        String normalizedAddress = normalizeStreetAddress(address);
        String normalizedCity = normalizeComponent(city);
        String normalizedState = normalizeState(state);
        String normalizedPostalCode = normalizePostalCode(postalCode);
        
        return normalizedAddress + '|' + normalizedCity + '|' + normalizedState + '|' + normalizedPostalCode;
    }
    
    /**
     * @description Normalizes a street address by:
     * - Removing apartment/unit/suite numbers (for matching purposes)
     * - Normalizing direction abbreviations (North -> n, Southwest -> sw, etc.)
     * - Normalizing street type abbreviations
     * - Removing punctuation and extra spaces
     * - Converting to lowercase
     * 
     * @param address Raw street address
     * @return Normalized street address
     */
    private static String normalizeStreetAddress(String address) {
        if (String.isBlank(address)) {
            return '';
        }
        
        // Convert to lowercase and remove extra whitespace
        String normalized = address.trim().toLowerCase();
        
        // Remove apartment/unit/suite numbers and identifiers
        // Pattern: matches "apt 5", "unit#10", "suite 2b", "#3", etc.
        normalized = removeUnitNumbers(normalized);
        
        // Normalize punctuation - replace common punctuation with spaces
        normalized = normalized.replaceAll('[.,;:!?]', ' ');
        
        // Remove multiple spaces
        normalized = normalized.replaceAll('\\s+', ' ');
        normalized = normalized.trim();
        
        // Split into words and normalize street type and directions
        List<String> words = normalized.split(' ');
        List<String> normalizedWords = new List<String>();
        
        for (String word : words) {
            if (String.isNotBlank(word)) {
                // Check if this word is a direction that needs normalization
                String normalizedWord = DIRECTION_NORMALIZATIONS.get(word);
                if (normalizedWord != null) {
                    normalizedWords.add(normalizedWord);
                } else {
                    // Check if this word is a street type that needs normalization
                    normalizedWord = STREET_TYPE_NORMALIZATIONS.get(word);
                    if (normalizedWord != null) {
                        normalizedWords.add(normalizedWord);
                    } else {
                        // Keep the word as-is if it's not a direction or street type
                        normalizedWords.add(word);
                    }
                }
            }
        }
        
        return String.join(normalizedWords, ' ');
    }
    
    /**
     * @description Removes apartment/unit/suite numbers from address string
     * This allows matching addresses that differ only in unit numbers
     * 
     * @param address Address string
     * @return Address string with unit numbers removed
     */
    private static String removeUnitNumbers(String address) {
        if (String.isBlank(address)) {
            return address;
        }
        
        String result = address;
        
        // Pattern 1: "apt 5", "unit 10", "suite 2b" (with space)
        for (String identifier : UNIT_IDENTIFIERS) {
            // Match identifier followed by optional space, optional #, and alphanumeric unit number
            // Use Pattern.quote() to properly escape all special regex characters
            String pattern = '\\b' + Pattern.quote(identifier) + '\\s*#?\\s*[a-z0-9]+\\b';
            result = result.replaceAll(pattern, '');
        }
        
        // Pattern 2: "#5", "#1A" standalone (not part of another word)
        // Match # followed by optional space and alphanumeric, with word boundary after
        result = result.replaceAll('\\s*#\\s*[a-z0-9]+\\b', '');
        
        // Pattern 3: "Apt.5", "Unit#10", "Apt#5" (no space, with or without punctuation)
        result = result.replaceAll('\\b(apt|apartment|unit|suite|ste)\\.?#?\\s*[a-z0-9]+\\b', '');
        
        // Clean up any double spaces left behind
        result = result.replaceAll('\\s+', ' ').trim();
        
        return result;
    }
    
    /**
     * @description Normalizes a city name by removing punctuation and extra spaces
     * 
     * @param city City name
     * @return Normalized city name
     */
    private static String normalizeComponent(String city) {
        if (String.isBlank(city)) {
            return '';
        }
        
        String normalized = city.trim().toLowerCase();
        // Remove punctuation
        normalized = normalized.replaceAll('[.,;:!?]', '');
        // Remove multiple spaces
        normalized = normalized.replaceAll('\\s+', ' ');
        return normalized.trim();
    }
    
    /**
     * @description Normalizes state code or name
     * Converts full state names to abbreviations if possible
     * 
     * @param state State code or name
     * @return Normalized state (lowercase, 2-letter code preferred)
     */
    private static String normalizeState(String state) {
        if (String.isBlank(state)) {
            return '';
        }
        
        String normalized = state.trim().toLowerCase();
        
        // Remove punctuation
        normalized = normalized.replaceAll('[.,;:!?]', '');
        
        // If it's already a 2-letter code, return it
        if (normalized.length() == 2) {
            return normalized;
        }
        
        // Map common full state names to abbreviations
        Map<String, String> stateNameToCode = new Map<String, String>{
            'california' => 'ca',
            'texas' => 'tx',
            'florida' => 'fl',
            'new york' => 'ny',
            'pennsylvania' => 'pa',
            'illinois' => 'il',
            'ohio' => 'oh',
            'georgia' => 'ga',
            'north carolina' => 'nc',
            'michigan' => 'mi',
            'new jersey' => 'nj',
            'virginia' => 'va',
            'washington' => 'wa',
            'arizona' => 'az',
            'massachusetts' => 'ma',
            'tennessee' => 'tn',
            'indiana' => 'in',
            'missouri' => 'mo',
            'maryland' => 'md',
            'wisconsin' => 'wi',
            'colorado' => 'co',
            'minnesota' => 'mn',
            'south carolina' => 'sc',
            'alabama' => 'al',
            'louisiana' => 'la',
            'kentucky' => 'ky',
            'oregon' => 'or',
            'oklahoma' => 'ok',
            'connecticut' => 'ct',
            'utah' => 'ut',
            'iowa' => 'ia',
            'nevada' => 'nv',
            'arkansas' => 'ar',
            'mississippi' => 'ms',
            'kansas' => 'ks',
            'new mexico' => 'nm',
            'nebraska' => 'ne',
            'west virginia' => 'wv',
            'idaho' => 'id',
            'hawaii' => 'hi',
            'new hampshire' => 'nh',
            'maine' => 'me',
            'montana' => 'mt',
            'rhode island' => 'ri',
            'delaware' => 'de',
            'south dakota' => 'sd',
            'north dakota' => 'nd',
            'alaska' => 'ak',
            'vermont' => 'vt',
            'wyoming' => 'wy'
        };
        
        if (stateNameToCode.containsKey(normalized)) {
            return stateNameToCode.get(normalized);
        }
        
        return normalized;
    }
    
    /**
     * @description Normalizes postal code by removing spaces and hyphens
     * 
     * @param postalCode Postal/ZIP code
     * @return Normalized postal code
     */
    private static String normalizePostalCode(String postalCode) {
        if (String.isBlank(postalCode)) {
            return '';
        }
        
        // Remove spaces, hyphens, and other punctuation
        String normalized = postalCode.replaceAll('[^0-9]', '');
        
        // For ZIP+4 codes, we can use just the first 5 digits for matching
        // or keep all digits. Keeping all digits for now for better matching.
        return normalized;
    }
    
    /**
     * @description Checks if two addresses match using fuzzy logic
     * This is a convenience method that builds normalized keys and compares them
     * 
     * @param address1 First address
     * @param city1 First city
     * @param state1 First state
     * @param postalCode1 First postal code
     * @param address2 Second address
     * @param city2 Second city
     * @param state2 Second state
     * @param postalCode2 Second postal code
     * @return True if addresses match after normalization
     */
    public static Boolean addressesMatch(
        String address1, String city1, String state1, String postalCode1,
        String address2, String city2, String state2, String postalCode2
    ) {
        String key1 = buildNormalizedAddressKey(address1, city1, state1, postalCode1);
        String key2 = buildNormalizedAddressKey(address2, city2, state2, postalCode2);
        return key1.equals(key2);
    }
}

