/**
 * @description Controller for the read-only Asset Related List in Pipeline and CAO views.
 *              Resolves AccountId from a given policyId and returns all Account-level
 *              Assets (Properties, Vehicles, Drivers) as lightweight DTOs for LWC consumption.
 * @author Ranjan Koirala
 */
public with sharing class RI_AssetRelatedListController {
    /**
     * @description Retrieves all assets (Properties, Vehicles, Drivers) linked to the
     *              Account associated with the given policy. Enforces sharing rules and
     *              returns read-only DTOs for display in the Policy Drawer.
     * @param policyId The Id of the VRNA__Policy__c record
     * @return AssetRelatedListResult containing the accountId and list of AssetDisplayDTO records
     */
    @AuraEnabled(cacheable=true)
    public static AssetRelatedListResult getAssetsForPolicy(Id policyId) {
        Id accountId = resolveAccountId(policyId);
        List<AssetDisplayDTO> assets = collectAssetsForAccount(accountId);
        return new AssetRelatedListResult(accountId, assets);
    }

    /**
     * @description Validates the policyId and resolves the associated AccountId.
     * @param policyId The Id of the VRNA__Policy__c record
     * @return The AccountId linked to the policy
     */
    private static Id resolveAccountId(Id policyId) {
        if (policyId == null) {
            throw new AuraHandledException('Policy Id is required.');
        }

        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);
        if (policies == null || policies.isEmpty()) {
            throw new AuraHandledException('Policy not found.');
        }

        Id accountId = policies[0].VRNA__Account__c;
        if (accountId == null) {
            throw new AuraHandledException('No Account is associated with this policy.');
        }

        return accountId;
    }

    /**
     * @description Collects all asset DTOs (Properties, Vehicles, Drivers) for a given Account.
     * @param accountId The Id of the Account record
     * @return List of AssetDisplayDTO records
     */
    private static List<AssetDisplayDTO> collectAssetsForAccount(Id accountId) {
        List<AssetDisplayDTO> assets = new List<AssetDisplayDTO>();

        for (Property__c prop : RI_PropertySelector.getPropertiesForAccount(accountId)) {
            assets.add(buildPropertyDTO(prop));
        }

        for (Vehicle__c veh : RI_VehicleSelector.getVehiclesForAccount(null, accountId)) {
            assets.add(buildVehicleDTO(veh));
        }

        for (Driver__c drv : RI_DriverSelector.getDriversForAccount(null, accountId)) {
            assets.add(buildDriverDTO(drv));
        }

        return assets;
    }

    /**
     * @description Builds a PropertyDisplayDTO from a Property__c record
     * @param prop The Property__c record
     * @return The PropertyDisplayDTO
     */

    @TestVisible
    private static AssetDisplayDTO buildPropertyDTO(Property__c prop) {
        AssetDisplayDTO dto = new AssetDisplayDTO();
        dto.assetId = prop.Id;
        dto.assetType = 'Property';
        dto.iconName = 'standard:home';
        dto.name = prop.Name; // Property Number (auto-number)
        dto.detail1 = prop.Property_Street__c; // Name / Address
        dto.detail2 = prop.Property_City__c; // City
        dto.detail3 = prop.Property_Postal_Code__c; // Zip Code
        dto.detail4 = prop.Purchase_Amount__c != null ? String.valueOf(prop.Purchase_Amount__c) : null; // Purchase Amount
        dto.createdDate = prop.CreatedDate;
        return dto;
    }

    /**
     * @description Builds a VehicleDisplayDTO from a Vehicle__c record
     * @param veh The Vehicle__c record
     * @return The VehicleDisplayDTO
     */
    @TestVisible
    private static AssetDisplayDTO buildVehicleDTO(Vehicle__c veh) {
        AssetDisplayDTO dto = new AssetDisplayDTO();
        dto.assetId = veh.Id;
        dto.assetType = 'Vehicle';
        dto.iconName = 'standard:vehicle';
        dto.name = veh.Name; // Vehicle Asset Number
        dto.detail1 = veh.VIN__c; // VIN
        dto.detail2 = veh.Year__c; // Year
        dto.detail3 = veh.Make__c; // Make
        dto.detail4 = veh.Model__c; // Model
        dto.createdDate = veh.CreatedDate;
        return dto;
    }

    /**
     * @description Builds a DriverDisplayDTO from a Driver__c record
     * @param drv The Driver__c record
     * @return The DriverDisplayDTO
     */
    @TestVisible
    private static AssetDisplayDTO buildDriverDTO(Driver__c drv) {
        AssetDisplayDTO dto = new AssetDisplayDTO();
        dto.assetId = drv.Id;
        dto.assetType = 'Driver';
        dto.iconName = 'standard:people';
        dto.name = drv.Name; // Driver Name (auto-number)
        dto.detail1 = drv.First_Name__c; // First Name
        dto.detail2 = drv.Last_Name__c; // Last Name
        dto.detail3 = String.valueOf(drv.Date_of_Birth__c); // Date of Birth
        dto.detail4 = drv.Gender__c; // Gender
        dto.createdDate = drv.CreatedDate;
        return dto;
    }

    // ──────────────────────────────────────────────────────────────────────
    // DTOs — lightweight, @AuraEnabled, read-only-friendly
    // ──────────────────────────────────────────────────────────────────────

    /**
     * @description Wrapper result containing the resolved accountId and the list of asset DTOs.
     *              The accountId is used on the client to build navigation URLs.
     */
    public class AssetRelatedListResult {
        /**
         * @description The Id of the account
         */
        @AuraEnabled
        public Id accountId { get; set; }
        /**
         * @description The list of asset DTOs
         */
        @AuraEnabled
        public List<AssetDisplayDTO> assets { get; set; }

        /**
         * @description The constructor for the AssetRelatedListResult
         * @param accountId The Id of the account
         * @param assets The list of asset DTOs
         */
        public AssetRelatedListResult(Id accountId, List<AssetDisplayDTO> assets) {
            this.accountId = accountId;
            this.assets = assets;
        }
    }

    /**
     * @description The DTO for the asset
     */
    public class AssetDisplayDTO {
        /**
         * @description The Id of the asset
         */
        @AuraEnabled
        public Id assetId { get; set; }
        /**
         * @description The type of the asset
         */
        @AuraEnabled
        public String assetType { get; set; }
        /**
         * @description The icon name of the asset
         */
        @AuraEnabled
        public String iconName { get; set; }
        /**
         * @description The name of the asset
         */
        @AuraEnabled
        public String name { get; set; }
        /**
         * @description The first detail of the asset
         */
        @AuraEnabled
        public String detail1 { get; set; }
        /**
         * @description The second detail of the asset
         */
        @AuraEnabled
        public String detail2 { get; set; }
        /**
         * @description The third detail of the asset
         */
        @AuraEnabled
        public String detail3 { get; set; }
        /**
         * @description The fourth detail of the asset
         */
        @AuraEnabled
        public String detail4 { get; set; }
        /**
         * @description The created date of the asset
         */
        @AuraEnabled
        public DateTime createdDate { get; set; }
        /**
         * @description The updated date of the asset
         */
        @AuraEnabled
        public DateTime updatedDate { get; set; }
    }
}
