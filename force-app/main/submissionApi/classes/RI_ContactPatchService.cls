/**
 * @description Applies a partial update to a Contact identified by Legacy_ContactId__c.
 */
public without sharing class RI_ContactPatchService {
    public static Contact patch(String contactId, RI_ContactPatchDTO dto) {
        if (String.isBlank(contactId)) {
            throw new RI_MissingParamException('contactId path parameter is required');
        }
        if (dto == null) {
            throw new RI_MissingParamException('PATCH body is required');
        }
        String trimmed = contactId.trim();
        Boolean internalForm = RI_RestPathUtil.looksLikeInternalId(trimmed);
        String soql =
            'SELECT Id, AccountId, FirstName, LastName, Email, Phone, MobilePhone, ' +
            'Birthdate, RI_Gender__c, RI_Marital_Status__c, Occupation__c, ' +
            'Contact_Role__c, Is_Primary__c, AllowTexting__c, Allow_Email__c, ' +
            'Allow_Voice__c, LastModifiedDate ' +
            'FROM Contact ' +
            (internalForm
                ? 'WHERE (Id = :trimmed OR Legacy_ContactId__c = :trimmed) '
                : 'WHERE Legacy_ContactId__c = :trimmed ') +
            'LIMIT 1';
        List<Contact> found = Database.queryWithBinds(
            soql,
            new Map<String, Object>{ 'trimmed' => trimmed },
            AccessLevel.SYSTEM_MODE
        );
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Contact matches contactId=' + contactId);
        }
        Contact c = found[0];
        apply(c, dto);
        Database.update(c, true);
        return c;
    }

    private static void apply(Contact c, RI_ContactPatchDTO dto) {
        if (String.isNotBlank(dto.firstName)) {
            c.FirstName = dto.firstName;
        }
        if (String.isNotBlank(dto.lastName)) {
            c.LastName = dto.lastName;
        }
        if (String.isNotBlank(dto.email)) {
            c.Email = dto.email;
        }
        if (String.isNotBlank(dto.phone)) {
            c.Phone = dto.phone;
        }
        if (String.isNotBlank(dto.mobilePhone)) {
            c.MobilePhone = dto.mobilePhone;
        }
        if (String.isNotBlank(dto.dateOfBirth)) {
            try {
                c.Birthdate = Date.valueOf(dto.dateOfBirth);
            } catch (Exception ignored) {
                // ignore parse errors
            }
        }
        if (String.isNotBlank(dto.gender)) {
            c.RI_Gender__c = dto.gender;
        }
        if (String.isNotBlank(dto.maritalStatus)) {
            c.RI_Marital_Status__c = dto.maritalStatus;
        }
        if (String.isNotBlank(dto.occupation)) {
            c.Occupation__c = dto.occupation;
        }
        if (String.isNotBlank(dto.role)) {
            c.Contact_Role__c = dto.role;
        }
        if (dto.isPrimary != null) {
            c.Is_Primary__c = dto.isPrimary;
        }
        if (dto.consent != null) {
            if (dto.consent.allowTexting != null) {
                c.AllowTexting__c = dto.consent.allowTexting;
            }
            if (dto.consent.allowEmail != null) {
                c.Allow_Email__c = dto.consent.allowEmail;
            }
            if (dto.consent.allowVoice != null) {
                c.Allow_Voice__c = dto.consent.allowVoice;
            }
        }
    }
}
