/**
 * @description Applies a partial update to an Account identified by Legacy_AccountId__c.
 *              Null fields in the DTO leave the underlying field unchanged.
 */
public without sharing class RI_AccountPatchService {
    public static Account patch(String legacyAccountId, RI_AccountPatchDTO dto) {
        if (String.isBlank(legacyAccountId)) {
            throw new RI_MissingParamException('legacyAccountId path parameter is required');
        }
        if (dto == null) {
            throw new RI_MissingParamException('PATCH body is required');
        }
        List<Account> found = [
            SELECT
                Id,
                Name,
                Phone,
                VRNA__Email__c,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Birthdate__c,
                Customer_Status__c,
                VRNA__Referral_Source__c,
                VRAS__Payment_Preference__c,
                ShippingStreet,
                ShippingCity,
                ShippingState,
                ShippingPostalCode,
                ShippingCountry,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingPostalCode,
                BillingCountry,
                LastModifiedDate
            FROM Account
            WHERE Legacy_AccountId__c = :legacyAccountId
            LIMIT 1
        ];
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Account matches legacyAccountId=' + legacyAccountId);
        }
        Account acct = found[0];
        apply(acct, dto);
        Database.update(acct, true);
        return acct;
    }

    private static void apply(Account acct, RI_AccountPatchDTO dto) {
        if (String.isNotBlank(dto.firstName)) {
            acct.VRNA__First_Name__c = dto.firstName;
        }
        if (String.isNotBlank(dto.lastName)) {
            acct.VRNA__Last_Name__c = dto.lastName;
        }
        if (String.isNotBlank(dto.email)) {
            acct.VRNA__Email__c = dto.email;
        }
        if (String.isNotBlank(dto.phone)) {
            acct.Phone = dto.phone;
        }
        if (String.isNotBlank(dto.dateOfBirth)) {
            try {
                acct.VRNA__Birthdate__c = Date.valueOf(dto.dateOfBirth);
            } catch (Exception ignored) {
                // ignore parse errors
            }
        }
        if (String.isNotBlank(dto.status)) {
            acct.Customer_Status__c = dto.status;
        }
        if (String.isNotBlank(dto.referralSource)) {
            acct.VRNA__Referral_Source__c = dto.referralSource;
        }
        if (String.isNotBlank(dto.paymentPreference)) {
            acct.VRAS__Payment_Preference__c = dto.paymentPreference;
        }
        if (dto.mailingAddress != null) {
            applyAddress(acct, dto.mailingAddress, 'Shipping');
        }
        if (dto.billingAddress != null && dto.billingAddress.sameAsMailing != true) {
            applyAddress(acct, dto.billingAddress, 'Billing');
        }
    }

    private static void applyAddress(Account acct, RI_SubmissionDTO.Address addr, String prefix) {
        if (prefix == 'Shipping') {
            if (String.isNotBlank(addr.street)) {
                acct.ShippingStreet = addr.street;
            }
            if (String.isNotBlank(addr.city)) {
                acct.ShippingCity = addr.city;
            }
            if (String.isNotBlank(addr.state)) {
                acct.ShippingStateCode = addr.state;
            }
            if (String.isNotBlank(addr.postalCode)) {
                acct.ShippingPostalCode = addr.postalCode;
            }
            if (String.isNotBlank(addr.country)) {
                acct.ShippingCountryCode = addr.country;
            }
        } else {
            if (String.isNotBlank(addr.street)) {
                acct.BillingStreet = addr.street;
            }
            if (String.isNotBlank(addr.city)) {
                acct.BillingCity = addr.city;
            }
            if (String.isNotBlank(addr.state)) {
                acct.BillingStateCode = addr.state;
            }
            if (String.isNotBlank(addr.postalCode)) {
                acct.BillingPostalCode = addr.postalCode;
            }
            if (String.isNotBlank(addr.country)) {
                acct.BillingCountryCode = addr.country;
            }
        }
    }
}
