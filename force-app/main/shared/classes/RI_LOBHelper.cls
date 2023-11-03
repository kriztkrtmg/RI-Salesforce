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
        lobMap.put('PET', 'Pet');
        lobMap.put('CONDO', 'Condo');
        
    }

    public static String getLOB(String product) {
        if (lobMap.containsKey(product)) {
            return lobMap.get(product);
        }
        return 'Personal Package';
    }
    
    public static List<String> getLOBs(List<String> products) {
        List<String> lobs = new List<String>();
        for(String product: products){
            lobs.add(getLOB(product));
        }
        return lobs;
    }
}