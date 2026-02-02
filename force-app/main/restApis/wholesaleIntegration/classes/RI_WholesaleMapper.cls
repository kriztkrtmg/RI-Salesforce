/**
 * @description Mapper utilities for Wholesale integration.
 * Maps `RI_WholesaleDTO` payloads into Salesforce sObjects (Account, Policy, etc.).
 */
public class RI_WholesaleMapper {
    /**
     * @description Maps a CommercialDTO into a single Account record.
     * Consolidates scattered insured/operations/address fields into one Account.
     * @param dto The CommercialDTO to map
     * @return The mapped Account record
     * @throws RI_MissingParamException if the dto is null or the insured is null
     */
    public static Account mapAccountFromCommercial(RI_WholesaleDTO.CommercialDTO dto) {
        Logger.info('RI_WholesaleMapper.mapAccountFromCommercial: start');
        if (dto == null || dto.insured == null) {
            throw new RI_MissingParamException('Insured is null');
        }

        RI_WholesaleDTO.CommercialInsured insured = dto.insured;
        RI_WholesaleValidator.validateRequiredCommercialInsuredFields(insured);

        Account acc = new Account();

        mapCoreCommercialAccountFields(acc, insured);
        mapOperationsFields(acc, insured.operations);
        mapShippingAddress(acc, insured.physicalAddress);
        mapPrimaryContactFields(acc, insured.contacts);

        Logger.info('RI_WholesaleMapper.mapAccountFromCommercial: end');
        return acc;
    }

    /**
     * @description Generic mapper: DTO Policy list → VRNA__Policy__c list.
     * @param policyDtos The list of policy DTOs to map
     * @param operations The operations DTO containing the data (optional)
     * @return The list of mapped VRNA__Policy__c records
     */
    public static List<VRNA__Policy__c> mapPolicies(
        List<RI_WholesaleDTO.Policy> policyDtos,
        RI_WholesaleDTO.Operations operations
    ) {
        Logger.info('RI_WholesaleMapper.mapPolicies: start, count=' + (policyDtos == null ? 0 : policyDtos.size()));
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        if (policyDtos == null || policyDtos.isEmpty()) {
            return policies;
        }

        for (RI_WholesaleDTO.Policy pDto : policyDtos) {
            if (pDto == null) {
                continue;
            }

            RI_WholesaleValidator.validateRequiredPolicyFields(pDto);

            VRNA__Policy__c p = new VRNA__Policy__c();

            p.Legacy_PolicyId__c = pDto.policyId; //required
            p.VRNA__Policy_Number__c = pDto.policyNumber;
            p.VRNA__Policy_Type__c = pDto.policyType; //required
            p.VRNA__First_Named_Insured__c = pDto.firstNamedInsured; //required
            p.VRNA__Department__c = pDto.policyDepartment; //required

            p.VRNA__Effective_Date__c = RI_WholesaleMapperUtil.safeToDate(pDto.effectiveDate); //required
            p.VRNA__Expiration_Date__c = RI_WholesaleMapperUtil.safeToDate(pDto.expirationDate);

            p.VRNA__Target_Premium__c = RI_WholesaleMapperUtil.safeToDecimal(pDto.targetPremium);
            p.VRNA__Initial_Premium_Amount__c = RI_WholesaleMapperUtil.safeToDecimal(pDto.premium);

            p.Policy_Term__c = pDto.policyTerm;
            p.VRNA__Policy_Issuing_State_picklist__c = pDto.primaryRiskState;
            p.VRNA__Date_Sold__c = RI_WholesaleMapperUtil.safeToDate(pDto.dateSold);

            p.Payment_Type__c = pDto.paymentMethod;
            p.Pay_Mode__c = pDto.payMode;
            p.VRNA__Billing_Type__c = pDto.billingType;
            p.VRNA__Billing_Frequency__c = pDto.billingFrequency;
            p.Policy_Notes__c = pDto.underwritingNotes;
            if (operations != null) {
                p.Detailed_Operation_Descriptions__c = operations.description;
            }

            if (pDto.riskAddress != null) {
                RI_WholesaleDTO.Address a = pDto.riskAddress;
                p.Risk_Address__Street__s = a.streetAddress1;
                p.Risk_Address__City__s = a.city;
                p.Risk_Address__StateCode__s = a.state;
                p.Risk_Address__PostalCode__s = a.zipCode;
                p.Risk_Address__CountryCode__s = a.country;
            }

            // Agency-related fields (if there are matching fields on policy)
            if (pDto.agency != null) {
                RI_WholesaleDTO.Agency a = pDto.agency;
                p.VRNA__Agency__c = a.agencyName; //required
                p.VRNA__Branch__c = a.branchName; //required
                mapSubProducerIfExists(p, a);
            }
            policies.add(p);
        }

        Logger.info('RI_WholesaleMapper.mapPolicies: end, mapped=' + policies.size());
        return policies;
    }

    /**
     * @description Generic mapper: DTO Contact list → Contact list.
     * @param contactDtos The list of contact DTOs to map
     * @return The list of mapped Contact records
     */
    public static List<Contact> mapContacts(List<RI_WholesaleDTO.Contact> contactDtos) {
        Logger.info('RI_WholesaleMapper.mapContacts: start, count=' + (contactDtos == null ? 0 : contactDtos.size()));
        List<Contact> contacts = new List<Contact>();
        if (contactDtos == null || contactDtos.isEmpty()) {
            return contacts;
        }

        for (RI_WholesaleDTO.Contact cDto : contactDtos) {
            if (cDto == null) {
                continue;
            }

            Contact c = new Contact();
            c.FirstName = cDto.firstName;
            c.LastName = cDto.lastName;
            c.Email = cDto.email;
            c.Phone = cDto.phone;
            c.VRNA__Communication_Preference__c = cDto.preferredContactMethod;

            if (cDto.mailingAddress != null) {
                RI_WholesaleDTO.Address a = cDto.mailingAddress;
                c.MailingStreet = a.streetAddress1;
                c.MailingCity = a.city;
                c.MailingStateCode = a.state;
                c.MailingPostalCode = a.zipCode;
                c.MailingCountryCode = a.country;
            }

            contacts.add(c);
        }
        contacts[0].IsPrimaryContact__c  = true;
        Logger.info('RI_WholesaleMapper.mapContacts: end, mapped=' + contacts.size());
        return contacts;
    }

    /**
     * @description Maps core account identifier and business info fields
     * @param acc The Account record to populate
     * @param insured The Insured DTO containing the data
     */
    private static void mapCoreCommercialAccountFields(Account acc, RI_WholesaleDTO.CommercialInsured insured) {
        Logger.info('RI_WholesaleMapper.mapCoreCommercialAccountFields: start');
        acc.Legacy_AccountId__c = insured.insuredId; //required
        acc.Name = insured.businessName; //required
        acc.VRNA__D_B_A__c = insured.dbaName;
        acc.VRNA__Federal_TaxID__c = insured.fein; //required
        acc.VRNA__Referral_Source__c = insured.referralSource;
        acc.Website = insured.website;
        acc.VRNA__Date_Business_Started__c = RI_WholesaleMapperUtil.safeToDate(insured.businessStartDate);
        acc.Years_In_Industry__c = RI_WholesaleMapperUtil.safeToInteger(insured.yearsInIndustry);

        acc.VRNA__Organization_Type__c = insured.entityType; //required
        if (insured.entityType == 'Other') {
            acc.VRNA__Other_Organization_Type__c = insured.otherEntityType;
        }

        // Map NAICS fields using utility method
        if (insured.naicsCode != null && String.isNotBlank(insured.naicsCode)) {
            RI_WholesaleMapperUtil.mapNaicsFieldsToAccount(acc, insured);
        } else {
            Logger.info('RI_WholesaleMapper.mapCoreCommercialAccountFields: naicsCode is blank, skipping');
        }

        Logger.info('RI_WholesaleMapper.mapCoreCommercialAccountFields: end');
    }

    /**
     * @description Maps operations-related fields to Account
     * @param acc The Account record to populate
     * @param operations The Operations DTO containing the data
     */
    private static void mapOperationsFields(Account acc, RI_WholesaleDTO.Operations operations) {
        Logger.info('RI_WholesaleMapper.mapOperationsFields: start');
        if (operations == null) {
            return;
        }
        acc.VRNA__Number_of_Employees__c = RI_WholesaleMapperUtil.safeToInteger(operations.numberOfEmployees);
        acc.VRNA__FT_Employees__c = operations.fullTimeEmployees;
        acc.AnnualRevenue = RI_WholesaleMapperUtil.safeToDecimal(operations.annualRevenue);
        acc.VRNA__Estimated_Payroll__c = RI_WholesaleMapperUtil.safeToDecimal(operations.estimatedPayroll);
        acc.VRNA__NumberofLocations__c = RI_WholesaleMapperUtil.safeToInteger(operations.numberOfLocations);
        Logger.info('RI_WholesaleMapper.mapOperationsFields: end');
    }

    /**
     * @description Maps physical/shipping address fields
     * @param acc The Account record to populate
     * @param physicalAddress The Address DTO containing the data
     */
    private static void mapShippingAddress(Account acc, RI_WholesaleDTO.Address physicalAddress) {
        Logger.info('RI_WholesaleMapper.mapShippingAddress: start');
        if (physicalAddress == null) {
            return;
        }
        acc.ShippingStreet = physicalAddress.streetAddress1;
        acc.ShippingCity = physicalAddress.city;
        acc.ShippingStateCode = physicalAddress.state;
        acc.ShippingPostalCode = physicalAddress.zipCode;
        acc.ShippingCountryCode = physicalAddress.country;
        Logger.info('RI_WholesaleMapper.mapShippingAddress: end');
    }

    /**
     * @description Maps primary contact info and billing address from first contact
     * @param acc The Account record to populate
     * @param contacts The list of Contact DTOs
     */
    private static void mapPrimaryContactFields(Account acc, List<RI_WholesaleDTO.Contact> contacts) {
        Logger.info('RI_WholesaleMapper.mapPrimaryContactFields: start');
        if (contacts == null || contacts.isEmpty()) {
            return;
        }
        RI_WholesaleDTO.Contact primary = contacts[0];
        acc.VRNA__First_Name__c = primary.firstName;
        acc.VRNA__Last_Name__c = primary.lastName;
        acc.VRNA__Email__c = primary.email;
        acc.Phone = primary.phone;

        if (primary.mailingAddress != null) {
            acc.BillingStreet = primary.mailingAddress.streetAddress1;
            acc.BillingCity = primary.mailingAddress.city;
            acc.BillingStateCode = primary.mailingAddress.state;
            acc.BillingPostalCode = primary.mailingAddress.zipCode;
            acc.BillingCountryCode = primary.mailingAddress.country;
        }
        Logger.info('RI_WholesaleMapper.mapPrimaryContactFields: end');
    }

    /**
     * @description Maps the sub producer if it exists
     * @param p The policy record to populate
     * @param a The agency DTO containing the data
     */
    private static void mapSubProducerIfExists(VRNA__Policy__c p, RI_WholesaleDTO.Agency a) {
        Logger.info('RI_WholesaleMapper.mapSubProducerIfExists: start with email=' + a.agentEmail);
        if (a.agentEmail != null && String.isNotBlank(a.agentEmail)) {
            Account agentAccount = RI_WholesaleSelector.getAccountByEmail(a.agentEmail);

            if (agentAccount != null) {
                Logger.info(
                    'RI_WholesaleMapper.mapSubProducerIfExists: Employee account found, mapping sub producer=' +
                    agentAccount.Id
                );
                p.VRNA__Sub_Producer__c = agentAccount.Id;
            } else {
                Logger.info('RI_WholesaleMapper.mapSubProducerIfExists: Employee account not found, skipping');
            }
        }
    }
}
