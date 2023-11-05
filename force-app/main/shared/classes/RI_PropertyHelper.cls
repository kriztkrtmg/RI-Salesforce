@SuppressWarnings('PMD.CognitiveComplexity, PMD.NcssMethodCount')
public with sharing class RI_PropertyHelper {

    public static VRNA__PL_Schedule__c populatePropertyFromHomeLookup(VRNA__PL_Schedule__c property) {
        RI_HomeDetailsRequest homeDetailsRequest = new RI_HomeDetailsRequest(property);
        RI_HomeDetailsInfo homeDetailsInfo = RI_HomeDetailsService.makeHomeDetailsLookupRequest(homeDetailsRequest);
        // Only populating the fields if something is returned in the response. Otherwise return the Property__c
        // object back for insertion.
        if (homeDetailsInfo != null) {
            property = populatePropertyFields(property, homeDetailsInfo);
        }
        return property;
    }

    //@Deprecated
    /*public static Property__c populatePropertyFromHomeLookup(Property__c property) {
        RI_HomeDetailsRequest homeDetailsRequest = new RI_HomeDetailsRequest(property);
        RI_HomeDetailsInfo homeDetailsInfo = RI_HomeDetailsService.makeHomeDetailsLookupRequest(homeDetailsRequest);
        // Only populating the fields if something is returned in the response. Otherwise return the Property__c
        // object back for insertion.
        if (homeDetailsInfo != null) {
            property = populatePropertyFields(property, homeDetailsInfo);
        }
        return property;
    }*/
    //@Deprecated
    /*@TestVisible
    private static Property__c populatePropertyFields(Property__c property, RI_HomeDetailsInfo homeDetailsInfo) {
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.construction)) {
            property.Construction_Type__c = homeDetailsInfo.ratingInfo.construction;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.numberOfStories)) {
            property.Number_of_Stories__c = homeDetailsInfo.ratingInfo.numberOfStories;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.structure)) {
            property.Construction_Style__c = homeDetailsInfo.ratingInfo.structure;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.foundation)) {
            property.Foundation_Type__c = homeDetailsInfo.ratingInfo.foundation;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.heatingType)) {
            property.Primary_Heat_Source__c = homeDetailsInfo.ratingInfo.heatingType;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.secondaryHeatingSourceType)) {
            property.Secondary_Heat_Source_Code__c = homeDetailsInfo.ratingInfo.secondaryHeatingSourceType;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.dwellingUse)) {
            property.Dwell_Use__c = homeDetailsInfo.ratingInfo.dwellingUse;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.dwelling)) {
            property.Dwelling_Type__c = homeDetailsInfo.ratingInfo.dwelling;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.protectionClass)) {
            property.Protection_Class_Code__c = homeDetailsInfo.ratingInfo.protectionClass;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.roof)) {
            property.Roof_Material_Type__c = homeDetailsInfo.ratingInfo.roof;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.roofShape)) {
            property.Roof_Shape_Type__c = homeDetailsInfo.ratingInfo.roofShape;
        }
        if (homeDetailsInfo.ratingInfo.yearBuilt != null) {
            property.Year_Built__c = String.valueOf(homeDetailsInfo.ratingInfo.yearBuilt);
        }
        if (homeDetailsInfo.ratingInfo.purchaseDate != null) {
            property.Purchase_Date__c =
                RI_RenegadeUtils.convertEpochStringToDateWithTimeReset(String.valueOf(homeDetailsInfo.ratingInfo.purchaseDate));
        }
        if (homeDetailsInfo.ratingInfo.purchasedPrice != null) {
            property.Purchase_Amount__c = homeDetailsInfo.ratingInfo.purchasedPrice;
        }
        if (homeDetailsInfo.ratingInfo.propertyInsCancelledLapsed != null) {
            property.Prior_Insurance_Lapsed_Cancelled__c = homeDetailsInfo.ratingInfo.propertyInsCancelledLapsed;
        }
        if (homeDetailsInfo.ratingInfo.replacementCost?.dwelling != null) {
            property.Dwelling_Replacement_Cost__c = homeDetailsInfo.ratingInfo.replacementCost.dwelling;
        }
        // TODO update this to use Integer or Double when API makes their update
        //if (homeDetailsInfo.ratingInfo.distanceToFireHydrant != null) {
        //    property.Distance_To_Fire_Hydrant__c = homeDetailsInfo.ratingInfo.distanceToFireHydrant;
        //}
        if (homeDetailsInfo.ratingInfo.withinCityLimits != null) {
            property.Within_City_Limits__c = homeDetailsInfo.ratingInfo.withinCityLimits;
        }
        if (homeDetailsInfo.ratingInfo.swimmingPool != null) {
            property.Swimming_Pool__c = homeDetailsInfo.ratingInfo.swimmingPool;
        }
        if (homeDetailsInfo.ratingInfo.distanceToFireStation != null) {
            property.Distance_To_Fire_Station__c = homeDetailsInfo.ratingInfo.distanceToFireStation;
        }
        if (homeDetailsInfo.ratingInfo.squareFootage != null) {
            property.Square_Footage__c = homeDetailsInfo.ratingInfo.squareFootage;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.swimmingPoolType)) {
            property.Swimming_Pool_Type__c = homeDetailsInfo.ratingInfo.swimmingPoolType;
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.electricalUpdate)) {
            property.Electrical_Update__c = homeDetailsInfo.ratingInfo.electricalUpdate;
        }
        if (homeDetailsInfo.ratingInfo.electricalUpdateYear != null) {
            property.Electrical_Update_Year__c = String.valueOf(homeDetailsInfo.ratingInfo.electricalUpdateYear);
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.heatingUpdate)) {
            property.Heating_Update__c = homeDetailsInfo.ratingInfo.heatingUpdate;
        }
        if (homeDetailsInfo.ratingInfo.heatingUpdateYear != null) {
            property.Heating_Update_Year__c = String.valueOf(homeDetailsInfo.ratingInfo.heatingUpdateYear);
        }
        if (String.isNotBlank(homeDetailsInfo.ratingInfo.plumbingUpdate)) {
            property.Plumbing_Update__c = homeDetailsInfo.ratingInfo.plumbingUpdate;
        }
        if (homeDetailsInfo.ratingInfo.plumbingUpdateYear != null) {
            property.Plumbing_Update_Year__c = String.valueOf(homeDetailsInfo.ratingInfo.plumbingUpdateYear);
        }
        if (homeDetailsInfo.ratingInfo.underConstruction != null) {
            property.Under_Construction__c = homeDetailsInfo.ratingInfo.underConstruction;
        }
        if (homeDetailsInfo.ratingInfo.swimmingPoolFenced != null) {
            property.Swimming_Pool_Approved_Fence__c = homeDetailsInfo.ratingInfo.swimmingPoolFenced;
        }
        if (homeDetailsInfo.ratingInfo.woodBurningStove != null) {
            property.Wood_Burning_Stove__c = homeDetailsInfo.ratingInfo.woodBurningStove;
        }
        return property;
    }*/

    @TestVisible
    private static VRNA__PL_Schedule__c populatePropertyFields(VRNA__PL_Schedule__c property, RI_HomeDetailsInfo homeDetailsInfo) {
       //Returning the property as it is as there is no requirements on how to map other details.
       // @TODO: Discss to use the same Property__c object to prifill home info
       // And for address we will use PL Schedule ...
       // Also if we will use VRNA__PL_Schedule__c then we need to update he Quote Field Metadata for prrefill work
        return property;
    }
}