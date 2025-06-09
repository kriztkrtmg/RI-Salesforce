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
            when 'Homeowners' {
                processHOInfo(container, leadInfo);
            }
            when 'Personal Auto' {
                processAutoPolicyInfo(container, leadInfo);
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
            container.account = mapClientToAccount(leadInfo);
        }
    }

    /**
     * @description Processes HO information and maps it to policy data
     * @param container The data container to populate with policy information
     * @param leadInfo The lead information containing HO details
     */
    private static void processHOInfo(RI_SFObjectDTO.DataContainer container, RI_QuoteRushDTO.LeadInfoDTO leadInfo) {
        if (leadInfo.HO != null) {
            container.policyList = mapHOToPolicy(leadInfo.HO);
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
            container.policyList = mapAutoPolicyToPolicy(leadInfo.AutoPolicy);
        }
    }

    /**
     * @description Maps client information from lead data to Account DTO
     * @param data The lead information data containing client details
     * @return RI_SFObjectDTO.AccountDTO Mapped account data transfer object
     */
    private static RI_SFObjectDTO.AccountDTO mapClientToAccount(RI_QuoteRushDTO.LeadInfoDTO data) {
        RI_SFObjectDTO.AccountDTO account = new RI_SFObjectDTO.AccountDTO();
        account.dateOfBirth = RI_Utils.convertToSalesforceDate(data.Client.DateOfBirth);
        account.gender = RI_QuoteRushAccountValueMapper.transformGender(data.Client.Gender);
        account.cellPhone = RI_QuoteRushAccountValueMapper.normalizePhoneNumber(data.Client.PhoneCell);
        return account;
    }

    /**
     * @description Maps HO information to a list of Policy DTOs
     * @param data The lead information data containing HO details
     * @return List<RI_SFObjectDTO.PolicyDTO> List containing the mapped policy data transfer object
     */
    private static List<RI_SFObjectDTO.PolicyDTO> mapHOToPolicy(RI_QuoteRushDTO.HomeownersDTO data) {
        List<RI_SFObjectDTO.PolicyDTO> policyList = new List<RI_SFObjectDTO.PolicyDTO>();
        RI_SFObjectDTO.PolicyDTO policy = new RI_SFObjectDTO.PolicyDTO();
        policy.effectiveDate = RI_Utils.convertToSalesforceDate(data.PolicyEffectiveDate);
        policy.expirationDate = RI_QuoteRushHelper.calculateExpirationDate(policy.effectiveDate, 12);
        policyList.add(policy);
        return policyList;
    }

    /**
     * @description Maps AutoPolicy information to a list of Policy DTOs
     * @param data The lead information data containing AutoPolicy details
     * @return List<RI_SFObjectDTO.PolicyDTO> List containing the mapped policy data transfer object
     */
    private static List<RI_SFObjectDTO.PolicyDTO> mapAutoPolicyToPolicy(RI_QuoteRushDTO.AutoPolicyDTO data) {
        List<RI_SFObjectDTO.PolicyDTO> policyList = new List<RI_SFObjectDTO.PolicyDTO>();
        RI_SFObjectDTO.PolicyDTO policy = new RI_SFObjectDTO.PolicyDTO();
        policy.effectiveDate = RI_Utils.convertToSalesforceDate(data.EffectiveDate);
        policy.expirationDate = RI_QuoteRushHelper.calculateExpirationDate(policy.effectiveDate, 6);
        policyList.add(policy);
        return policyList;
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
        return property;
    }
}
