/**
 * @description Mapper class responsible for transforming QuoteRush lead information into Salesforce object DTOs.
 */
public class RI_QuoteRushMapper {
    /**
     * @description Main processor method that orchestrates the mapping of lead information
     *              to Salesforce object DTOs based on the specified policy type
     * @param leadInfo The lead information data transfer object
     * @param params The lead information wrapper containing policy type and other parameters
     * @return RI_SFObjectDTO.DataContainer Container object with mapped data
     */
    public static RI_SFObjectDTO.DataContainer processor(
        RI_QuoteRushDTO.LeadInfoDTO leadInfo,
        RI_QuoteRushDTO.LeadInfoWrapper params
    ) {
        RI_SFObjectDTO.DataContainer container = new RI_SFObjectDTO.DataContainer();
        processClientInfo(container, leadInfo);
        switch on params.policyType {
            when 'Homeowners', 'Renters', 'Condominium', 'Dwelling Fire' {
                processHOInfo(container, leadInfo);
                RI_QuoteRushProposedCarrier.mapToProposedCarriers(container, leadInfo, params);
            }
            when 'Personal Auto' {
                processAutoPolicyInfo(container, leadInfo);
                RI_QuoteRushProposedCarrier.mapToProposedCarriers(container, leadInfo, params);
            }
            when 'Flood' {
                RI_QuoteRushProposedCarrier.mapToProposedCarriers(container, leadInfo, params);
            }
            when else {
                Logger.error('Unknown policy type: ' + params.policyType);
            }
        }
        return container;
    }

    /**
     * @description Processes client information from lead data and maps it to account data
     * @param container The data container to populate with account information
     * @param leadInfo The lead information containing client details
     */
    private static void processClientInfo(
        RI_SFObjectDTO.DataContainer container,
        RI_QuoteRushDTO.LeadInfoDTO leadInfo
    ) {
        if (leadInfo.Client != null) {
            container.account = mapClientToAccount(leadInfo.Client);
        }
    }

    /**
     * @description Processes HO information and maps it to policy data
     * @param container The data container to populate with policy information
     * @param leadInfo The lead information containing HO details
     */
    private static void processHOInfo(RI_SFObjectDTO.DataContainer container, RI_QuoteRushDTO.LeadInfoDTO leadInfo) {
        if (leadInfo.HO != null) {
            container.policy = mapHOToPolicy(leadInfo.HO);
            container.plCoverage = mapHOToPlCoverage(leadInfo.HO);
            container.property = mapHOToProperty(leadInfo.HO);
        }
    }

    /**
     * @description Processes AutoPolicy information and maps it to policy data
     * @param container The data container to populate with policy information
     * @param leadInfo The lead information containing AutoPolicy details
     */
    private static void processAutoPolicyInfo(
        RI_SFObjectDTO.DataContainer container,
        RI_QuoteRushDTO.LeadInfoDTO leadInfo
    ) {
        if (leadInfo.AutoPolicy != null) {
            container.policy = mapAutoPolicyToPolicy(leadInfo.AutoPolicy);
        }
    }

    /**
     * @description Maps client information from lead data to Account DTO
     * @param data The lead information data containing client details
     * @return RI_SFObjectDTO.AccountDTO Mapped account data transfer object
     */
    private static RI_SFObjectDTO.AccountDTO mapClientToAccount(RI_QuoteRushDTO.ClientDTO data) {
        RI_SFObjectDTO.AccountDTO account = new RI_SFObjectDTO.AccountDTO();
        account.cellPhone = RI_QuoteRushAccountValueMapper.normalizePhoneNumber(data.PhoneCell);
        account.dateOfBirth = RI_Utils.convertToSalesforceDate(data.DateOfBirth);
        account.gender = data.Gender; // Direct assign - we have exact mapping from QuoteRush to Salesforce picklist.
        return account;
    }

    /**
     * @description Maps HO information to a list of Policy DTOs
     * @param data The lead information data containing HO details
     * @return List<RI_SFObjectDTO.PolicyDTO> List containing the mapped policy data transfer object
     */
    private static RI_SFObjectDTO.PolicyDTO mapHOToPolicy(RI_QuoteRushDTO.HomeownersDTO data) {
        RI_SFObjectDTO.PolicyDTO policy = new RI_SFObjectDTO.PolicyDTO();
        policy.effectiveDate = RI_Utils.convertToSalesforceDate(data.PolicyEffectiveDate);
        policy.expirationDate = RI_QuoteRushHelper.calculateExpirationDate(policy.effectiveDate, 12);
        return policy;
    }

    /**
     * @description Maps AutoPolicy information to a list of Policy DTOs
     * @param data The lead information data containing AutoPolicy details
     * @return List<RI_SFObjectDTO.PolicyDTO> List containing the mapped policy data transfer object
     */
    private static RI_SFObjectDTO.PolicyDTO mapAutoPolicyToPolicy(RI_QuoteRushDTO.AutoPolicyDTO data) {
        RI_SFObjectDTO.PolicyDTO policy = new RI_SFObjectDTO.PolicyDTO();
        policy.effectiveDate = RI_Utils.convertToSalesforceDate(data.EffectiveDate);
        Integer policyTerm = '6 Month'.equals(data.CurrentPolicyTerm) ? 6 : 12;
        policy.expirationDate = RI_QuoteRushHelper.calculateExpirationDate(policy.effectiveDate, policyTerm);
        return policy;
    }

    /**
     * @description Maps HO information to a list of Policy DTOs
     * @param data The lead information data containing HO details
     * @return RI_SFObjectDTO.PLCoverageDTO List containing the mapped pl coverage data transfer object
     */
    private static RI_SFObjectDTO.PLCoverageDTO mapHOToPlCoverage(RI_QuoteRushDTO.HomeownersDTO data) {
        RI_SFObjectDTO.PLCoverageDTO plCoverage = new RI_SFObjectDTO.PLCoverageDTO();
        plCoverage.homeownersCoverage = true;
        plCoverage.dwellingLimit = RI_QuoteRushPLCoverageValueMapper.getDecimalValue(data.CoverageA);
        plCoverage.otherStructureLimit = RI_QuoteRushPLCoverageValueMapper.getDecimalValue(data.CoverageB);
        plCoverage.personalPropertyLimit = RI_QuoteRushPLCoverageValueMapper.getDecimalValue(data.CoverageC);
        plCoverage.lossOfUseLimit = RI_QuoteRushPLCoverageValueMapper.getDecimalValue(data.CoverageD);
        plCoverage.personalLiability = RI_QuoteRushPLCoverageValueMapper.getDecimalValue(data.CoverageE);
        plCoverage.medicalPayment = RI_QuoteRushPLCoverageValueMapper.getDecimalValue(data.CoverageF);
        plCoverage.annualHurricaneDeductible = RI_QuoteRushPLCoverageValueMapper.getDeductible(
            data.HurricaneDeductible,
            plCoverage.dwellingLimit
        );
        plCoverage.windHailDeductible = RI_QuoteRushPLCoverageValueMapper.getDeductible(
            data.WindHailDeductible,
            plCoverage.dwellingLimit
        );
        return plCoverage;
    }

    /**
     * @description Maps HO information to Property DTO
     * @param data The lead information data containing HO details
     * @return RI_SFObjectDTO.PropertyDTO Mapped property data transfer object
     */
    private static RI_SFObjectDTO.PropertyDTO mapHOToProperty(RI_QuoteRushDTO.HomeownersDTO data) {
        RI_SFObjectDTO.PropertyDTO property = new RI_SFObjectDTO.PropertyDTO();
        property.propertyStreet = data.Address;
        property.propertyCity = data.City;
        property.propertyStateCode = data.State;
        property.propertyPostalCode = data.Zip;
        property.propertyCounty = data.County;
        property.basement = RI_QuoteRushPropertyValueMapper.hasBasement(data.FoundationType);
        property.burglarAlarm = RI_QuoteRushPropertyValueMapper.checkPropertyInfo(data.BurglarAlarm, 'burglarAlarm');
        property.buildingQualityCode = data.BuildingCode; // Direct assign - we have all the mapping from QuoteRush to Salesforce picklist.
        property.businessOnPremises = RI_QuoteRushPropertyValueMapper.checkPropertyInfo(
            data.BusinessOnPremises,
            'businessOnPremises'
        );
        property.constructionStyle = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.StructureType,
            'constructionStyle'
        );
        property.dwellingUsage = RI_QuoteRushPropertyValueMapper.getPropertyValue(data.UsageType, 'dwellingUsage');
        property.electricalUpdate = RI_QuoteRushPropertyValueMapper.hasPropertyUpdate(data.UpdateElectricalYear);
        property.electricalUpdateType = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.ElectricalType,
            'electricalUpdateType'
        );
        property.electricalUpdateYear = '-1'.equals(data.UpdateElectricalYear) ? null : data.UpdateElectricalYear;
        property.exteriorWallMaterial = RI_QuoteRushPropertyValueMapper.getExteriorWallMaterial(data);
        property.fireExtinguisher = data.underwriting.FireExtinguisher;
        property.floodZone = data.FloodZone; // Direct assign - we have all the mapping from QuoteRush to Salesforce picklist.
        property.foundationType = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.FoundationType,
            'foundationType'
        );
        property.fullBathCount = RI_QuoteRushPropertyValueMapper.getIntegerValue(data.FullBathCount);
        property.gatedCommunityCode = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.GatedCommunity,
            'gatedCommunityCode'
        );
        property.halfBathCount = RI_QuoteRushPropertyValueMapper.getIntegerValue(data.HalfBathCount);
        property.heatingUpdate = RI_QuoteRushPropertyValueMapper.hasPropertyUpdate(data.UpdateHeatingYear);
        property.heatingUpdateType = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.PrimaryHeatSource,
            'heatingUpdateType'
        );
        property.heatingUpdateYear = '-1'.equals(data.UpdateHeatingYear) ? null : data.UpdateHeatingYear;
        property.plumbingUpdate = RI_QuoteRushPropertyValueMapper.hasPropertyUpdate(data.UpdatePlumbingYear);
        property.plumbingUpdateType = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.PlumbingType,
            'plumbingUpdateType'
        );
        property.plumbingUpdateYear = '-1'.equals(data.UpdatePlumbingYear) ? null : data.UpdatePlumbingYear;
        property.primaryHeatSource = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.PrimaryHeatSource,
            'primaryHeatSource'
        );
        property.protectionClass = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.ProtectionClass,
            'protectionClass'
        );
        property.purchaseDate = RI_Utils.convertToSalesforceDate(data.PurchaseDate);
        property.purchasePrice = RI_QuoteRushPropertyValueMapper.getDecimalValue(data.PurchasePrice);
        property.roofMaterial = RI_QuoteRushPropertyValueMapper.getPropertyValue(data.RoofMaterial, 'roofMaterial');
        property.roofShape = RI_QuoteRushPropertyValueMapper.getPropertyValue(data.RoofShape, 'roofShape');
        property.roofUpdate = RI_QuoteRushPropertyValueMapper.hasPropertyUpdate(data.UpdateRoofYear);
        property.roofUpdateType = RI_QuoteRushPropertyValueMapper.getPropertyValue(
            data.UpdateRoofType,
            'roofUpdateType'
        );
        property.roofUpdateYear = '-1'.equals(data.UpdateRoofYear) ? null : data.UpdateRoofYear;
        property.sprinklerProtectionDevice = RI_QuoteRushPropertyValueMapper.checkPropertyInfo(
            data.Sprinklers,
            'sprinklerProtectionDevice'
        );
        property.squareFeet = RI_QuoteRushPropertyValueMapper.getIntegerValue(data.SquareFeet);
        property.stories = RI_QuoteRushPropertyValueMapper.getStories(data.Stories);
        property.swimmingPool = RI_QuoteRushPropertyValueMapper.hasSwimmingPool(data.Pool);
        property.swimmingPoolDivingBoard = data.PoolDivingboardSlide;
        property.swimmingPoolFence = data.PoolFence;
        property.swimmingPoolType = RI_QuoteRushPropertyValueMapper.getSwimmingPool(
            data.Pool,
            data.PoolDivingboardSlide
        );
        property.trampolineOnPremises = data.underwriting.Trampoline;
        property.underConstruction = data.UnderConstruction;
        property.withinCityLimits = data.WithinCityLimits;
        property.woodBurningStove = data.WoodBurningStove;
        property.yearBuilt = '-1'.equals(data.YearBuilt) ? null : data.YearBuilt;
        return property;
    }
}
