public with sharing class RI_WholesalePersonalMapper {
    public static RI_SFObjectDTO.DataContainer processor(RI_WholesaleDTO.PersonalDTO personalDTO) {
        RI_SFObjectDTO.DataContainer container = new RI_SFObjectDTO.DataContainer();
        processAccountInfo(container, personalDTO);
    }

    private static void processAccountInfo(
        RI_SFObjectDTO.DataContainer container,
        RI_WholesaleDTO.PersonalDTO personalDTO
    ) {
        RI_SFObjectDTO.AccountDTO account = new RI_SFObjectDTO.AccountDTO();

        account.legacyAccountId = personalDTO.insured.insuredId;
        account.firstName = personalDTO.insured.firstName;
        account.lastName = personalDTO.insured.lastName;
        account.dateOfBirth = RI_Utils.convertToSalesforceDate(personalDTO.insured.dateOfBirth);
        account.industry = personalDTO.insured.industry;
        account.occupation = personalDTO.insured.occupation;
        fillAccountInfoFromContact(account, personalDTO.insured.contacts);
        account.referralSource = personalDTO.insured.referralSource;
        account.shippingStreet = personalDTO.insured.physicalAddress.streetAddress1;
        account.shippingCity = personalDTO.insured.physicalAddress.city;
        account.shippingStateCode = personalDTO.insured.physicalAddress.state;
        account.shippingPostalCode = personalDTO.insured.physicalAddress.zipCode;
        account.recordTypeId = RI_Utils.getRecordTypeIdByDevName('Account', 'Individual_Account_Suspect_Prospect');
        // type
    }

    private static void fillAccountInfoFromContact(
        RI_SFObjectDTO.AccountDTO account,
        List<RI_WholesaleDTO.Contact> contacts
    ) {
        RI_WholesaleDTO.Contact primaryContact = new RI_WholesaleDTO.Contact();
        if (contacts == null || contacts.isEmpty()) {
            return;
        }
        for (RI_WholesaleDTO.Contact c : contacts) {
            if (c.primaryContact == true) {
                primaryContact = c;
                break;
            }
        }
        if (primaryContact == null) {
            primaryContact = contacts[0];
        }
        account.email = primaryContact.email;
        account.cellPhone = primaryContact.phone;
        account.BillingStreet = primaryContact.mailingAddress.streetAddress1;
        account.BillingCity = primaryContact.mailingAddress.city;
        account.BillingStateCode = primaryContact.mailingAddress.state;
        account.BillingPostalCode = primaryContact.mailingAddress.zipCode;
    }
}
