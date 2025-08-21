/**
 * @description Helper class for Communication Automation options retrieval operations
 * @author AI Assistant
 */
public with sharing class RI_CommAutomationOptionsHelper {
    /**
     * @description Returns a list of agents for selection
     * @return List<Map<String, String>> List of agent options
     */
    public static List<Map<String, String>> getAgentOptions() {
        List<Map<String, String>> results = new List<Map<String, String>>();
        try {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                return results;
            }
            // Query for unique agent names from Policy records
            List<AggregateResult> agents = [
                SELECT VRNA__Primary_Producer__c
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c != NULL
                GROUP BY VRNA__Primary_Producer__c
                ORDER BY VRNA__Primary_Producer__c
            ];

            for (AggregateResult agent : agents) {
                String agentName = (String) agent.get('VRNA__Primary_Producer__c');
                results.add(new Map<String, String>{ 'label' => agentName, 'value' => agentName });
            }
        } catch (Exception e) {
            Logger.error('Error getting agent options: ' + e.getMessage(), e);
        }
        return results;
    }

    /**
     * @description Returns a list of agencies for selection
     * @return List<Map<String, String>> List of agency options
     */
    public static List<Map<String, String>> getAgencyOptions() {
        List<Map<String, String>> results = new List<Map<String, String>>();
        try {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                return results;
            }
            // Query for unique agency names from Policy records
            List<AggregateResult> agencies = [
                SELECT VRNA__Agency__c
                FROM VRNA__Policy__c
                WHERE VRNA__Agency__c != NULL
                GROUP BY VRNA__Agency__c
                ORDER BY VRNA__Agency__c
            ];

            for (AggregateResult agency : agencies) {
                String agencyName = (String) agency.get('VRNA__Agency__c');
                results.add(new Map<String, String>{ 'label' => agencyName, 'value' => agencyName });
            }
        } catch (Exception e) {
            Logger.error('Error getting agency options: ' + e.getMessage(), e);
        }
        return results;
    }
}
