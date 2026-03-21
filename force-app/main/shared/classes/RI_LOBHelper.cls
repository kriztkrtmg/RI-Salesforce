/** @description RI_LOBHelper class */
public with sharing class RI_LOBHelper {
    private String description;

    static Map<String, String> lobMap = new Map<String, String>();

    static {
        lobMap.put('HOME', 'Homeowners');
        lobMap.put('AUTO', 'Personal Auto');
        lobMap.put('FLOOD', 'Flood');
        lobMap.put('WIND', 'Wind Policies');
        lobMap.put('UMBRELLA', 'Personal Umbrella');
        lobMap.put('MOTORCYCLE', 'Motorcycle');
        lobMap.put('RENTER', 'Renters');
        lobMap.put('PET', 'Pet Insurance');
        lobMap.put('CONDO', 'Condominium');
        lobMap.put('TRUCKING', 'Truckers');
        lobMap.put('BUSINESS_OWNERS_POLICY', 'Business Owners');
        lobMap.put('GENERAL_LIABILITY', 'General Liability');
        lobMap.put('PROPERTY', 'Commercial Property');
        lobMap.put('ERRORS_AND_OMISSIONS', 'Errors And Omissions');
        lobMap.put('WORKERS_COMPENSATION', 'Worker\'s Compensation');
        lobMap.put('CYBER_LIABILITY', 'Commercial Cyber And Privacy Liability');
        lobMap.put('COMMERCIAL_UMBRELLA', 'Commercial Umbrella');
        lobMap.put('COMMERCIAL_AUTO', 'Business Automobile');
    }

    /** @description get L O B */
    public static String getLOB(String product) {
        if (lobMap.containsKey(product)) {
            return lobMap.get(product);
        }
        return 'Personal Package';
    }

    /** @description get L O Bs */
    public static List<String> getLOBs(List<String> products) {
        List<String> lobs = new List<String>();
        for (String product : products) {
            lobs.add(getLOB(product));
        }
        return lobs;
    }

    /** @description get Product Type */
    public static String getProductType(String lob) {
        for (String key : lobMap.keySet()) {
            if (lobMap.get(key) == lob) {
                return key;
            }
        }
        return 'HOME'; // Default to HOME if not found
    }
}
