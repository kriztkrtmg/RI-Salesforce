public with sharing class RI_CrossSellController {
    @AuraEnabled(cacheable=false)
    public static List<RI_CrossSellDTO.Recommendation> getRecommendations(Id accountId) {
        try {
            return RI_CrossSellService.getRecommendations(accountId);
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            AuraHandledException ex = new AuraHandledException(e.getMessage());
            ex.setMessage(e.getMessage());
            throw ex;
        }
    }

    @AuraEnabled
    public static void confirmVehicle(Id accountId, String vin, String coverageType) {
        try {
            // TODO: VRNA-10627 — Log agent confirmation action for vehicle
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void confirmDriver(Id accountId, String licenseNumber, String coverageType) {
        try {
            // TODO: VRNA-10627 — Log agent confirmation action for driver
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void startQuoting(Id accountId, String coverageType, String recommendationJson) {
        try {
            // TODO: VRNA-10627 — Hand off to existing quoting flow
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
