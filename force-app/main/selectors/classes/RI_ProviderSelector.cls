/**
 * @description       : This class is used to select the providers for the quoting and carrier credential management.
 * @author            : Tridev
 * @group             :
 * @last modified on  : 06-03-2025
 **/
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_ProviderSelector {
    /**
     * @description List of integration types for which credential management is enabled.
     */
    public static final List<String> ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES = new List<String>{
        'EZLYNX',
        'DIRECT'
    };

    /**
     * @description Helper method to filter carriers based on eligible integration types
     * @param carriers List of carriers to filter
     * @return List<RI_LOBCarrier> Filtered list of carriers with eligible integration types
     */
    private static List<RI_LOBCarrier> filterCarriersByIntegrationType(List<RI_LOBCarrier> carriers) {
        List<RI_LOBCarrier> filteredCarriers = new List<RI_LOBCarrier>();
        for (RI_LOBCarrier carrier : carriers) {
            Boolean hasEligibleIntegrationType = false;
            for (RI_LOBJurisdiction jurisdiction : carrier.jurisdictions) {
                if (ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES.contains(jurisdiction.integrationType)) {
                    hasEligibleIntegrationType = true;
                    break;
                }
            }
            if (hasEligibleIntegrationType) {
                filteredCarriers.add(carrier);
            }
        }
        return filteredCarriers;
    }

    /**
     * @description
     *   Returns all available carriers for carrier credential management, filtered by integration type (EZLYNX/DIRECT) and uniqueness by carrier code.
     *   This is used for carrier credential management and does not filter by product/LOB or state.
     * @return List<RI_LOBCarrier> - Unique carriers eligible for credential management.
     */
    public static List<RI_LOBCarrier> getAllAvailableCarriersForCarrierCredentialManagement() {
        try {
            List<RI_LOBCarrier> allAvailableCarriersForAllProductAndIntegrationType = RI_LOBCarrierService.getAllCarriers();
            List<RI_LOBCarrier> filteredCarriers = filterCarriersByIntegrationType(
                allAvailableCarriersForAllProductAndIntegrationType
            );

            // Create a map to ensure unique carriers by carrierCode
            Map<String, RI_LOBCarrier> uniqueCarriersMap = new Map<String, RI_LOBCarrier>();
            for (RI_LOBCarrier carrier : filteredCarriers) {
                uniqueCarriersMap.put(carrier.carrierCode, carrier);
            }

            Logger.debug('@@filteredCarriers: ' + JSON.serialize(uniqueCarriersMap.values()));
            return uniqueCarriersMap.values();
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            throw new AuraHandledException(
                'Error getting available carriers for credential management: ' + ex.getMessage()
            );
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description
     *   Returns only the carriers eligible for quoting for the specified LOB (Line of Business) and state.
     *   Only carriers with integration types that support credential management (EZLYNX/DIRECT) are included.
     * @param lobType The line of business type (e.g., 'PersonalAuto', 'Homeowners').
     * @param stateCode The state code (e.g., 'CA', 'TX').
     * @return List<RI_LOBCarrier> - Carriers eligible for quoting and credential management for the given LOB and state.
     */
    public static List<RI_LOBCarrier> getEligibleCarriersForQuoting(String lobType, String stateCode) {
        try {
            List<RI_LOBCarrier> selectedCarriers = RI_RNQ_Service.getLOBCarriers(lobType, stateCode);
            Logger.debug('@@selectedCarriers: ' + JSON.serialize(selectedCarriers));

            List<RI_LOBCarrier> filteredCarriers = filterCarriersByIntegrationType(selectedCarriers);

            Logger.debug('@@filteredCarriers: ' + JSON.serialize(filteredCarriers));
            return filteredCarriers;
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            throw new AuraHandledException('Error getting eligible carriers for quoting: ' + ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }
}
