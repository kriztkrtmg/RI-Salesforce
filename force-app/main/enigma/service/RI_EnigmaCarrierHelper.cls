/**
 * @description       : Helper class for carrier-related operations in the Enigma service.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 17-07-2025
 **/
public with sharing class RI_EnigmaCarrierHelper {

    /**
     * @description Initializes the filter with default values if null.
     * @param filter The filter to initialize.
     * @return RI_CarrierAttributeFilter The initialized filter.
     */
    public static RI_CarrierAttributeFilter initializeFilterIfNull(RI_CarrierAttributeFilter filter) {
        if (filter == null) {
            filter = new RI_CarrierAttributeFilter();
            // by default, we want to get all rater enabled carriers
            filter.raterAvailable = 'true'; 
        }
        return filter;
    }

    /**
     * @description Fetches carrier attributes based on the filter.
     * @param filter The filter criteria.
     * @return List<Carrier_Attribute__c> List of carrier attributes.
     */
    public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_CarrierAttributeFilter filter) {
        String enigmaQuery = RI_CarrierAttributeController.QUERY_MAP.get('enigmaQuery');
        return RI_CarrierAttributeController.fetchCarrierAttributes(filter, enigmaQuery);
    }

    /**
     * @description Gets existing agent credential carrier codes for an agent.
     * @param agentId The agent ID.
     * @return Set<String> Set of existing agent credential carrier codes.
     */
    public static Set<String> getExistingAgentCredentialCarrierCodes(Id agentId) {
        List<Agent_Carrier_Credential__c> existingCredentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentId(agentId);
        Set<String> existingCarrierCodes = new Set<String>();
        for (Agent_Carrier_Credential__c cred : existingCredentials) {
            existingCarrierCodes.add(cred.Carrier_Code__c);
        }
        return existingCarrierCodes;
    }

    /**
     * @description Groups carrier attributes by carrier code.
     * @param carrierAttributes List of carrier attributes.
     * @return Map<String, List<Carrier_Attribute__c>> Map of carrier code to carrier attributes.
     */
    public static Map<String, List<Carrier_Attribute__c>> groupCarriersByCode(List<Carrier_Attribute__c> carrierAttributes) {
        Map<String, List<Carrier_Attribute__c>> groupedCarriers = new Map<String, List<Carrier_Attribute__c>>();
        for (Carrier_Attribute__c ca : carrierAttributes) {
            if (String.isNotBlank(ca.Quoting_Carrier_Code__c)) {
                if (!groupedCarriers.containsKey(ca.Quoting_Carrier_Code__c)) {
                    groupedCarriers.put(ca.Quoting_Carrier_Code__c, new List<Carrier_Attribute__c>());
                }
                groupedCarriers.get(ca.Quoting_Carrier_Code__c).add(ca);
            }
        }
        return groupedCarriers;
    }

    /**
     * @description Builds the final carrier results from grouped carriers.
     * @param groupedCarriers Map of carrier code to carrier attributes.
     * @param existingAgentCredentialCarrierCodes Set of existing agent credential carrier codes.
     * @return List<RI_EnigmaRaterEnabledCarrier> List of carrier results.
     */
    public static List<RI_EnigmaRaterEnabledCarrier> buildCarrierResults(
        Map<String, List<Carrier_Attribute__c>> groupedCarriers, 
        Set<String> existingAgentCredentialCarrierCodes) {
        
        List<RI_EnigmaRaterEnabledCarrier> result = new List<RI_EnigmaRaterEnabledCarrier>();
        
        for (String carrierCode : groupedCarriers.keySet()) {
            List<Carrier_Attribute__c> carrierAttributesList = groupedCarriers.get(carrierCode);
            RI_EnigmaRaterEnabledCarrier carrier = buildCarrierFromAttributes(
                carrierAttributesList, 
                existingAgentCredentialCarrierCodes
            );
            result.add(carrier);
        }
        
        return result;
    }

    /**
     * @description Builds a single carrier from carrier attributes.
     * @param carrierAttributesList List of carrier attributes for the carrier.
     * @param existingAgentCredentialCarrierCodes Set of existing agent credential carrier codes.
     * @return RI_EnigmaRaterEnabledCarrier The built carrier.
     */
    public static RI_EnigmaRaterEnabledCarrier buildCarrierFromAttributes(
        List<Carrier_Attribute__c> carrierAttributesList, 
        Set<String> existingAgentCredentialCarrierCodes) {
        
        // Use the first carrier attribute for basic carrier info
        Carrier_Attribute__c firstCA = carrierAttributesList[0];
        RI_EnigmaRaterEnabledCarrier carrier = new RI_EnigmaRaterEnabledCarrier();
        
        // Set basic carrier properties
        setBasicCarrierProperties(carrier, firstCA, existingAgentCredentialCarrierCodes);
        
        // Set policy types and states
        Map<String, Set<String>> stateToPolicyTypesMap = buildStateToPolicyTypesMap(carrierAttributesList);
        setPolicyTypesAndStates(carrier, stateToPolicyTypesMap);
        
        return carrier;
    }

    /**
     * @description Sets basic carrier properties.
     * @param carrier The carrier to set properties on.
     * @param firstCA The first carrier attribute.
     * @param existingAgentCredentialCarrierCodes Set of existing agent credential carrier codes.
     */
    public static void setBasicCarrierProperties(
        RI_EnigmaRaterEnabledCarrier carrier, 
        Carrier_Attribute__c firstCA, 
        Set<String> existingAgentCredentialCarrierCodes) {
        
        carrier.carrierName = firstCA.Carrier_Name__c;
        carrier.carrierCode = firstCA.Quoting_Carrier_Code__c;
        carrier.carrierLogoUrl = firstCA.Carrier__r.VRNA__Company_Logo_URL__c;
        carrier.carrierLoginUrl = String.isNotBlank(firstCA.Quoting_Portal_URL__c) ? 
                                 firstCA.Quoting_Portal_URL__c : firstCA.Carrier__r.Carrier_Portal_URL__c;
        carrier.id = firstCA.Id;
        carrier.atLeastOneCredentialRecordSaved = existingAgentCredentialCarrierCodes.contains(firstCA.Quoting_Carrier_Code__c);
    }

    /**
     * @description Builds a map of state to policy types from carrier attributes.
     * @param carrierAttributesList List of carrier attributes.
     * @return Map<String, Set<String>> Map of state to policy types.
     */
    public static Map<String, Set<String>> buildStateToPolicyTypesMap(List<Carrier_Attribute__c> carrierAttributesList) {
        Map<String, Set<String>> stateToPolicyTypesMap = new Map<String, Set<String>>();
        
        for (Carrier_Attribute__c ca : carrierAttributesList) {
            if (String.isNotBlank(ca.State__c) && String.isNotBlank(ca.Appointed_LOBs__c)) {
                String trimmedState = ca.State__c.trim();
                String trimmedPolicyType = ca.Appointed_LOBs__c.trim();
                if (!stateToPolicyTypesMap.containsKey(trimmedState)) {
                    stateToPolicyTypesMap.put(trimmedState, new Set<String>());
                }
                stateToPolicyTypesMap.get(trimmedState).add(trimmedPolicyType);
            }
        }
        
        return stateToPolicyTypesMap;
    }

    /**
     * @description Sets policy types and states on the carrier.
     * @param carrier The carrier to set properties on.
     * @param stateToPolicyTypesMap Map of state to policy types.
     */
    public static void setPolicyTypesAndStates(
        RI_EnigmaRaterEnabledCarrier carrier, 
        Map<String, Set<String>> stateToPolicyTypesMap) {
        
        // Set aggregated values from the map
        Set<String> allPolicyTypes = new Set<String>();
        for (Set<String> policyTypes : stateToPolicyTypesMap.values()) {
            allPolicyTypes.addAll(policyTypes);
        }
        carrier.policyTypes = new List<String>(allPolicyTypes);
        carrier.states = new List<String>(stateToPolicyTypesMap.keySet());
        
        // Convert state to policy types mapping to the expected format
        for (String state : stateToPolicyTypesMap.keySet()) {
            carrier.stateToPolicyTypes.put(state, new List<String>(stateToPolicyTypesMap.get(state)));
        }
    }
} 