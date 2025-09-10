/**
 * @description Mapper class to map submission fields to respective object
 */
public with sharing class RI_SubmissionFieldMapper {
    /**
     * @description Map Account fields
     * @param caoPayload - RI_QuickSubmissionCAOPayload
     * @return Account
     */
    public static Account mapAccountFields(RI_QuickSubmissionCAOPayload caoPayload) {
        if (caoPayload == null) {
            throw new IllegalArgumentException('caoPayload cannot be null');
        }
        Account acc = new Account();

        mapCommonAccountFields(acc, caoPayload);
        if (caoPayload.lob == 'Commercial') {
            mapCommercialAccountFields(acc, caoPayload);
        } else {
            mapPersonalAccountFields(acc, caoPayload);
        }
        return acc;
    }

    private static void mapCommonAccountFields(Account account, RI_QuickSubmissionCAOPayload caoPayload) {
        RI_QuickSubmissionCAOPayload.AccountDetails accountData = caoPayload.accountDetails;
        if (accountData == null) {
            return;
        }
        account.VRNA__First_Name__c = accountData.firstName;
        account.VRNA__Last_Name__c = accountData.lastName;
        account.VRNA__Email__c = accountData.email;
        account.VRNA__Referral_Source__c = accountData.leadSource;
        if (String.isNotBlank(accountData.selectedPartnerId)) {
            account.Partner__c = accountData.selectedPartnerId;
        }
        if (String.isNotBlank(accountData.selectedCustomerId)) {
            account.Customer_Name__c = accountData.selectedCustomerId;
        }

        if (String.isNotBlank(accountData.mobilePhone)) {
            account.VRNA__Cell_Phone__c = accountData.mobilePhone;
        }
        if (String.isNotBlank(accountData.homePhone)) {
            account.Phone = accountData.homePhone;
        }
        if (String.isNotBlank(accountData.accountId)) {
            account.Id = accountData.accountId;
        }

        RI_QuickSubmissionCAOPayload.AddressDetails address = accountData.address;
        if (address == null) {
            return;
        }

        mapAddressFields(account, address);
    }

    private static void mapAddressFields(Account account, RI_QuickSubmissionCAOPayload.AddressDetails address) {
        if (isNotNullOrEmpty(address.street)) {
            account.ShippingStreet = address.street.trim();
            account.BillingStreet = address.street.trim();
        }
        if (isNotNullOrEmpty(address.city)) {
            account.ShippingCity = address.city.trim();
            account.BillingCity = address.city.trim();
        }
        if (isNotNullOrEmpty(address.state)) {
            account.ShippingStateCode = address.state.trim();
            account.BillingStateCode = address.state.trim();
        }
        if (isNotNullOrEmpty(address.postalCode)) {
            account.ShippingPostalCode = address.postalCode.trim();
            account.BillingPostalCode = address.postalCode.trim();
        }
        if (isNotNullOrEmpty(address.country)) {
            account.ShippingCountry = address.country.trim();
            account.BillingCountry = address.country.trim();
        }
    }

    private static void mapCommercialAccountFields(Account account, RI_QuickSubmissionCAOPayload caoPayload) {
        RI_QuickSubmissionCAOPayload.AccountDetails accountData = caoPayload.accountDetails;
        if (accountData == null) {
            return;
        }

        account.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('Account', 'Business_Account_Suspect_Prospect');
        account.Name = accountData.companyName;
        account.Company__c = accountData.companyName;
        if (String.isNotBlank(accountData.accountId)) {
            account.Id = accountData.accountId;
        }
        if (String.isNotBlank(accountData.dbaName)) {
            account.VRNA__D_B_A__c = accountData.dbaName;
        }

        if (String.isNotBlank(accountData.dateBusinessStarted)) {
            account.VRNA__Date_Business_Started__c = Date.valueOf(accountData.dateBusinessStarted);
        }
        account.Phone = accountData.businessPhone;

        if (accountData.naics != null) {
            RI_NaicsLookupController.NaicsUpdateRequest naicsRequest = new RI_NaicsLookupController.NaicsUpdateRequest();
            naicsRequest.naicsCode = accountData.naics.naicsCode;
            naicsRequest.naicsDescription = accountData.naics.description;
            naicsRequest.sicCode = accountData.naics.sicCode;
            naicsRequest.nationalIndustryTitle = accountData.naics.nationalIndustryTitle;

            Business_NAICS_Code__c naicsCode = RI_NaicsLookupHelper.getOrCreateNaicsCode(naicsRequest);

            String naicsText = naicsRequest.naicsCode;
            if (String.isNotBlank(naicsRequest.naicsDescription)) {
                naicsText += ' - ' + naicsRequest.naicsDescription;
            }
            if (String.isNotBlank(naicsRequest.nationalIndustryTitle)) {
                naicsText += ' - ' + naicsRequest.nationalIndustryTitle;
            }
            account.Business_NAICS_Code__c = naicsCode.Id;
            account.Business_NAICS_Text__c = naicsText.left(255);
        }
    }

    private static void mapPersonalAccountFields(Account account, RI_QuickSubmissionCAOPayload caoPayload) {
        RI_QuickSubmissionCAOPayload.AccountDetails accountData = caoPayload.accountDetails;
        if (accountData == null) {
            return;
        }

        account.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('Account', 'Individual_Account_Suspect_Prospect');
        account.Name = String.isNotBlank(accountData.firstName) && String.isNotBlank(accountData.lastName)
            ? accountData.firstName + ' ' + accountData.lastName
            : accountData.firstName;

        // Map phone numbers to appropriate fields
        if (String.isNotBlank(accountData.homePhone)) {
            account.Phone = accountData.homePhone;
        }
        if (String.isNotBlank(accountData.mobilePhone)) {
            account.VRNA__Cell_Phone__c = accountData.mobilePhone;
        }
    }

    private static Boolean isNotNullOrEmpty(String value) {
        return value != null && !String.isEmpty(value) && value != '';
    }
}
