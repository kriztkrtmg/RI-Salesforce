/**
 * @description       : Utility class for building filter conditions for Policy Pipeline queries
 * @author            : Renegade AI
 * @group             : Policy Pipeline
 * @last modified on  : 12-19-2024
 * @last modified by  : Renegade AI
 **/
public class RI_PolicyPipelineFilterBuilder {
    /**
     * @description Builds all filter conditions from the DTO parameters
     * @param params RI_PolicyPipelineExtractorDto Parameters containing all filter values
     * @return List<String> List of filter conditions
     */
    public static List<String> buildFilterConditions(RI_PolicyPipelineExtractorDto params) {
        List<String> conditions = new List<String>();

        // Add primary producer filter
        addPrimaryProducerCondition(params.primaryProducerFilter, conditions);

        // Add account manager filter
        addAccountManagerCondition(params.accountManagerFilter, conditions);

        // Add house filter
        addHouseCondition(params.houseFilter, conditions);

        // Add branch filter
        addBranchCondition(params.branchFilter, conditions);

        // Add department filter
        addDepartmentCondition(params.departmentFilter, conditions);

        // Add CSR filter
        addCSRCondition(params.csrFilter, conditions);

        // Add LOB filter
        addLobCondition(params.lobFilter, conditions);

        // Add agency business type filter
        addAgencyBusinessTypeCondition(params.agencyBusinessTypeFilter, conditions);

        // Add source of lead filter
        addSourceOfLeadCondition(params.leadSourceFilter, conditions);

        // Add referral partner filter
        addReferralPartnerCondition(params.referralPartnerFilter, conditions);

        return conditions;
    }

    /**
     * @description Adds primary producer filter condition
     * @param primaryProducers List of selected primary producers
     * @param conditions List to add the condition to
     */
    private static void addPrimaryProducerCondition(
        List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter> primaryProducers,
        List<String> conditions
    ) {
        if (primaryProducers != null && !primaryProducers.isEmpty()) {
            List<String> producerIds = new List<String>();
            for (RI_PolicyPipelineExtractorDto.PrimaryProducerFilter producer : primaryProducers) {
                producerIds.add('\'' + producer.id + '\'');
            }
            conditions.add('VRNA__Primary_Producer__c IN (' + String.join(producerIds, ', ') + ')');
        }
    }

    /**
     * @description Adds account manager filter condition
     * @param accountManagers List of selected account managers
     * @param conditions List to add the condition to
     */
    private static void addAccountManagerCondition(
        List<RI_PolicyPipelineExtractorDto.AccountManagerFilter> accountManagers,
        List<String> conditions
    ) {
        if (accountManagers != null && !accountManagers.isEmpty()) {
            List<String> managerIds = new List<String>();
            for (RI_PolicyPipelineExtractorDto.AccountManagerFilter manager : accountManagers) {
                managerIds.add('\'' + manager.id + '\'');
            }
            conditions.add('VRNA__Account_Manager__c IN (' + String.join(managerIds, ', ') + ')');
        }
    }

    /**
     * @description Adds house filter condition
     * @param houseFilter Boolean flag for house filter (null = all, true = house only, false = non-house)
     * @param conditions List to add the condition to
     */
    private static void addHouseCondition(Boolean houseFilter, List<String> conditions) {
        if (houseFilter != null) {
            if (houseFilter) {
                // Filter for house policies only
                conditions.add('VRNA__House__c = true');
            } else {
                // Filter for non-house policies
                conditions.add('VRNA__House__c = false');
            }
        }
        // If houseFilter is null, no condition is added (show all records)
    }

    /**
     * @description Adds branch filter condition
     * @param branches List of selected branches
     * @param conditions List to add the condition to
     */
    private static void addBranchCondition(
        List<RI_PolicyPipelineExtractorDto.BranchFilter> branches,
        List<String> conditions
    ) {
        if (branches != null && !branches.isEmpty()) {
            List<String> branchValues = new List<String>();
            for (RI_PolicyPipelineExtractorDto.BranchFilter branch : branches) {
                branchValues.add('\'' + String.escapeSingleQuotes(branch.value) + '\'');
            }
            conditions.add('VRNA__Branch__c IN (' + String.join(branchValues, ', ') + ')');
        }
    }

    /**
     * @description Adds department filter condition
     * @param departments List of selected departments
     * @param conditions List to add the condition to
     */
    private static void addDepartmentCondition(
        List<RI_PolicyPipelineExtractorDto.DepartmentFilter> departments,
        List<String> conditions
    ) {
        if (departments != null && !departments.isEmpty()) {
            List<String> departmentValues = new List<String>();
            for (RI_PolicyPipelineExtractorDto.DepartmentFilter department : departments) {
                departmentValues.add('\'' + String.escapeSingleQuotes(department.value) + '\'');
            }
            conditions.add('VRNA__Department__c IN (' + String.join(departmentValues, ', ') + ')');
        }
    }

    /**
     * @description Adds CSR filter condition
     * @param csrs List of selected CSRs
     * @param conditions List to add the condition to
     */
    private static void addCSRCondition(List<RI_PolicyPipelineExtractorDto.CSRFilter> csrs, List<String> conditions) {
        if (csrs != null && !csrs.isEmpty()) {
            List<String> csrIds = new List<String>();
            for (RI_PolicyPipelineExtractorDto.CSRFilter csr : csrs) {
                csrIds.add('\'' + csr.id + '\'');
            }
            conditions.add('Customer_Service_Representative__c IN (' + String.join(csrIds, ', ') + ')');
        }
    }

    /**
     * @description Adds LOB filter condition
     * @param lobs List of selected lines of business
     * @param conditions List to add the condition to
     */
    private static void addLobCondition(List<String> lobs, List<String> conditions) {
        if (lobs != null && !lobs.isEmpty()) {
            List<String> quotedLobs = new List<String>();
            for (String lob : lobs) {
                // Escape single quotes using backslash for SOQL
                String escapedLob = lob.replace('\'', '\\\'');
                quotedLobs.add('\'' + escapedLob + '\'');
            }
            conditions.add('VRNA__Policy_Type__c IN (' + String.join(quotedLobs, ',') + ')');
        }
    }

    /**
     * @description Adds agency business type filter condition
     * @param agencyBusinessTypes List of selected agency business types
     * @param conditions List to add the condition to
     */
    private static void addAgencyBusinessTypeCondition(List<String> agencyBusinessTypes, List<String> conditions) {
        if (agencyBusinessTypes != null && !agencyBusinessTypes.isEmpty()) {
            List<String> quotedValues = new List<String>();
            for (String abt : agencyBusinessTypes) {
                quotedValues.add('\'' + String.escapeSingleQuotes(abt) + '\'');
            }
            conditions.add('VRNA__Agency_Business_Type__c IN (' + String.join(quotedValues, ', ') + ')');
        }
    }

    /**
     * @description Adds source of lead filter condition (crosses to Account via relationship)
     * @param leadSources List of selected lead sources
     * @param conditions List to add the condition to
     */
    private static void addSourceOfLeadCondition(List<String> leadSources, List<String> conditions) {
        if (leadSources != null && !leadSources.isEmpty()) {
            List<String> quotedValues = new List<String>();
            for (String source : leadSources) {
                quotedValues.add('\'' + String.escapeSingleQuotes(source) + '\'');
            }
            conditions.add('VRNA__Account__r.VRNA__Referral_Source__c IN (' + String.join(quotedValues, ', ') + ')');
        }
    }

    /**
     * @description Adds referral partner filter condition (crosses to Account via relationship)
     * @param referralPartners List of selected referral partners
     * @param conditions List to add the condition to
     */
    private static void addReferralPartnerCondition(
        List<RI_PolicyPipelineExtractorDto.ReferralPartnerFilter> referralPartners,
        List<String> conditions
    ) {
        if (referralPartners != null && !referralPartners.isEmpty()) {
            List<String> partnerIds = new List<String>();
            for (RI_PolicyPipelineExtractorDto.ReferralPartnerFilter partner : referralPartners) {
                partnerIds.add('\'' + partner.id + '\'');
            }
            conditions.add('VRNA__Account__r.Partner__c IN (' + String.join(partnerIds, ', ') + ')');
        }
    }
}
