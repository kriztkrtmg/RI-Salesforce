/**
 * @description Helper class for Quick Create account creation and field mapping.
 *              Follows the same patterns as RI_QuickSubmissionAccountHelper.
 *
 * @author Renegade Insurance
 * @since 2026-03
 */
@SuppressWarnings('PMD.CyclomaticComplexity')
public with sharing class RI_QuickCreateAccountHelper {
    /**
     * @description Custom exception thrown when a platform duplicate rule detects a match.
     *              Contains the matched Account ID so the caller can query and display it.
     */
    public class DuplicateDetectedException extends Exception {
        /**
         * @description The ID of the matched Account record
         */
        public Id matchedAccountId { get; private set; }

        /**
         * @description Constructor for DuplicateDetectedException
         * @param message - The error message
         * @param accountId - The ID of the matched Account record
         */
        public DuplicateDetectedException(String message, Id accountId) {
            this(message);
            this.matchedAccountId = accountId;
        }
    }

    /**
     * @description Creates an Account record from the Quick Create payload.
     *              Uses Database.insert with DMLOptions to detect platform duplicate rules.
     *              When a duplicate is detected (and allowDuplicates is false), throws
     *              DuplicateDetectedException with the matched Account ID.
     * @param payload - RI_QuickCreatePayload containing form data
     * @return Account record after insert
     * @throws DuplicateDetectedException when a platform duplicate rule fires
     * @throws System.NoAccessException when user lacks create permission
     */
    public static Account createAccount(RI_QuickCreatePayload payload) {
        Account acc = mapAccountFields(payload);
        setOwnershipFields(acc);

        if (!Schema.sObjectType.Account.isCreateable()) {
            throw new System.NoAccessException();
        }

        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.allowSave = (payload.allowDuplicates == true);

        Database.SaveResult sr = Database.insert(acc, dml);

        if (!sr.isSuccess()) {
            Id matchedId = extractDuplicateAccountId(sr);
            if (matchedId != null) {
                throw new DuplicateDetectedException('Duplicate account detected', matchedId);
            }
            String errorMsg = sr.getErrors()[0].getMessage();
            throw new DmlException(errorMsg);
        }

        return acc;
    }

    /**
     * @description Creates a primary Contact for the account
     * @param payload - RI_QuickCreatePayload containing contact data
     * @param accountId - ID of the parent Account
     * @return Contact record after insert
     */
    public static Contact createPrimaryContact(RI_QuickCreatePayload payload, Id accountId) {
        RI_QuickCreatePayload.AccountDetails details = payload.accountDetails;

        Contact con = new Contact();
        con.AccountId = accountId;
        con.FirstName = details.firstName;
        con.LastName = getContactLastName(details, payload.department);
        con.Email = details.email;
        if (payload.department == 'Commercial') {
            con.Phone = details.businessPhone;
            con.MobilePhone = details.phone;
        } else {
            con.Phone = details.phone;
        }
        con.IsPrimaryContact__c = true;

        if (details.address != null) {
            mapContactAddress(con, details.address);
        }

        if (!Schema.sObjectType.Contact.isCreateable()) {
            throw new System.NoAccessException();
        }
        insert con;

        return con;
    }

    // =========================================================================
    // PRIVATE METHODS - FIELD MAPPING
    // =========================================================================

    private static Account mapAccountFields(RI_QuickCreatePayload payload) {
        Account acc = new Account();
        RI_QuickCreatePayload.AccountDetails details = payload.accountDetails;

        if (payload.department == 'Personal') {
            mapPersonalAccountFields(acc, details);
        } else {
            mapCommercialAccountFields(acc, details);
        }

        mapCommonFields(acc, details);
        createNewPartnerIfNeeded(details);
        mapReferralFields(acc, details);

        if (details.address != null) {
            mapBillingAddressFields(acc, details.address);
        }
        if (details.riskAddressSameAsBilling == true || details.riskAddress == null) {
            if (details.address != null) {
                mapRiskAddressFields(acc, details.address);
            }
        } else {
            mapRiskAddressFields(acc, details.riskAddress);
        }

        acc.Creation_Source__c = 'QuickCreate';

        return acc;
    }

    private static void mapPersonalAccountFields(Account acc, RI_QuickCreatePayload.AccountDetails details) {
        acc.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('Account', 'Individual_Account_Suspect_Prospect');
        acc.Name = String.isNotBlank(details.insuredName)
            ? details.insuredName
            : buildPersonalAccountName(details.firstName, details.lastName);
        acc.VRNA__First_Name__c = details.firstName;
        acc.VRNA__Last_Name__c = getContactLastName(details, 'Personal');
        acc.Phone = details.phone;
    }

    private static void mapCommercialAccountFields(Account acc, RI_QuickCreatePayload.AccountDetails details) {
        acc.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('Account', 'Business_Account_Suspect_Prospect');
        acc.Name = details.businessName;
        acc.Company__c = details.businessName;
        acc.Phone = details.businessPhone;
        acc.VRNA__First_Name__c = details.firstName;
        acc.VRNA__Last_Name__c = details.lastName;

        if (String.isNotBlank(details.dateBusinessStarted)) {
            acc.VRNA__Date_Business_Started__c = Date.valueOf(details.dateBusinessStarted);
        }
        if (String.isNotBlank(details.fein)) {
            acc.VRNA__Federal_TaxID__c = details.fein;
        }
        if (String.isNotBlank(details.descriptionOfOperations)) {
            acc.Detailed_Operation_Descriptions__c = details.descriptionOfOperations;
        }
    }

    private static void mapCommonFields(Account acc, RI_QuickCreatePayload.AccountDetails details) {
        acc.VRNA__Email__c = details.email;
        acc.VRNA__Referral_Source__c = details.leadSource;
    }

    private static void createNewPartnerIfNeeded(RI_QuickCreatePayload.AccountDetails details) {
        if (String.isBlank(details.newPartnerName)) {
            return;
        }
        if (!Schema.sObjectType.Partner__c.isCreateable()) {
            throw new System.NoAccessException();
        }
        Partner__c newPartner = new Partner__c(Name = details.newPartnerName);
        insert newPartner;
        details.selectedPartnerId = newPartner.Id;
    }

    private static void mapReferralFields(Account acc, RI_QuickCreatePayload.AccountDetails details) {
        if (String.isNotBlank(details.selectedPartnerId)) {
            acc.Partner__c = details.selectedPartnerId;
        }
        if (String.isNotBlank(details.selectedCustomerId)) {
            acc.Customer_Name__c = details.selectedCustomerId;
        }
    }

    private static void mapBillingAddressFields(Account acc, RI_QuickCreatePayload.AddressDetails address) {
        if (String.isNotBlank(address.street)) {
            acc.BillingStreet = address.street.trim();
        }
        if (String.isNotBlank(address.city)) {
            acc.BillingCity = address.city.trim();
        }
        if (String.isNotBlank(address.state)) {
            acc.BillingStateCode = address.state.trim();
        }
        if (String.isNotBlank(address.postalCode)) {
            acc.BillingPostalCode = address.postalCode.trim();
        }
        if (String.isNotBlank(address.country)) {
            acc.BillingCountry = address.country.trim();
        }
    }

    private static void mapRiskAddressFields(Account acc, RI_QuickCreatePayload.AddressDetails address) {
        if (String.isNotBlank(address.street)) {
            acc.ShippingStreet = address.street.trim();
        }
        if (String.isNotBlank(address.city)) {
            acc.ShippingCity = address.city.trim();
        }
        if (String.isNotBlank(address.state)) {
            acc.ShippingStateCode = address.state.trim();
        }
        if (String.isNotBlank(address.postalCode)) {
            acc.ShippingPostalCode = address.postalCode.trim();
        }
        if (String.isNotBlank(address.country)) {
            acc.ShippingCountry = address.country.trim();
        }
    }

    private static void mapContactAddress(Contact con, RI_QuickCreatePayload.AddressDetails address) {
        con.MailingStreet = address.street;
        con.MailingCity = address.city;
        con.MailingStateCode = address.state;
        con.MailingPostalCode = address.postalCode;
        con.MailingCountry = address.country;
    }

    private static void setOwnershipFields(Account acc) {
        List<User> users = RI_UserSelector.getUserById(UserInfo.getUserId());
        if (!users.isEmpty()) {
            User currentUser = users[0];
            acc.Agency__c = currentUser.VRNA__Agency__c;
            acc.Branch__c = currentUser.VRNA__Branch__c;
        }
        acc.OwnerId = UserInfo.getUserId();
    }

    private static String buildPersonalAccountName(String firstName, String lastName) {
        if (String.isNotBlank(firstName) && String.isNotBlank(lastName)) {
            return firstName + ' ' + lastName;
        }
        return String.isNotBlank(firstName) ? firstName : lastName;
    }

    private static Id extractDuplicateAccountId(Database.SaveResult sr) {
        for (Database.Error err : sr.getErrors()) {
            if (err instanceof Database.DuplicateError) {
                Database.DuplicateError dupErr = (Database.DuplicateError) err;
                Datacloud.DuplicateResult dupResult = dupErr.getDuplicateResult();
                for (Datacloud.MatchResult mr : dupResult.getMatchResults()) {
                    List<Datacloud.MatchRecord> matchRecords = mr.getMatchRecords();
                    if (!matchRecords.isEmpty()) {
                        return matchRecords[0].getRecord().Id;
                    }
                }
            }
        }
        return null;
    }

    private static String getContactLastName(RI_QuickCreatePayload.AccountDetails details, String department) {
        if (String.isNotBlank(details.lastName)) {
            return details.lastName;
        }
        if (department == 'Personal' && String.isNotBlank(details.insuredName)) {
            return details.insuredName;
        }
        if (department == 'Commercial' && String.isNotBlank(details.businessName)) {
            return details.businessName;
        }
        return details.firstName;
    }
}
