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
            account.Home_Phone_Number__c = accountData.homePhone;
        }

        // Address fields - add null check
        if (accountData.address != null) {
            account.ShippingStreet = accountData.address.street;
            account.ShippingCity = accountData.address.city;
            account.ShippingState = accountData.address.state;
            account.ShippingPostalCode = accountData.address.postalCode;
            account.ShippingCountry = String.isNotBlank(accountData.address.country)
                ? accountData.address.country
                : 'United States';
        }
    }

    private static void mapCommercialAccountFields(Account account, RI_QuickSubmissionCAOPayload caoPayload) {
        RI_QuickSubmissionCAOPayload.AccountDetails accountData = caoPayload.accountDetails;

        account.RecordTypeId = RI_Constants.BUSINESS_ACCOUNT_SUSPECT_PROSPECT_RT_ID;
        account.Name = accountData.companyName;
        account.Company__c = accountData.companyName;
        // Add null check for dateBusinessStarted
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

            //     account.Business_NAICS_Code__c = accountData.naics.naicsCode;
            //     account.VRNA__NAICS_Code_Description__c = accountData.naics.description;
            //     account.Business_NAICS_Text__c = accountData.naics.nationalIndustryTitle;
            //     account.VRNA__SIC_Code__c = accountData.naics.sicCode;
        }
    }

    private static void mapPersonalAccountFields(Account account, RI_QuickSubmissionCAOPayload caoPayload) {
        RI_QuickSubmissionCAOPayload.AccountDetails accountData = caoPayload.accountDetails;

        account.RecordTypeId = RI_Constants.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT_RT_ID;
        account.Name = String.isNotBlank(accountData.firstName) && String.isNotBlank(accountData.lastName)
            ? accountData.firstName + ' ' + accountData.lastName
            : accountData.firstName;
        account.Phone = accountData.mobilePhone;
    }
}
