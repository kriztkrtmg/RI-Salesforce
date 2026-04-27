/**
 * @description Partial Contact update payload for PATCH /api/v1/contacts/{legacyContactId}.
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_ContactPatchDTO {
    public String firstName;
    public String middleName;
    public String lastName;
    public String email;
    public String phone;
    public String mobilePhone;
    public String dateOfBirth;
    public String gender;
    public String maritalStatus;
    public String occupation;
    public String role;
    public Boolean isPrimary;
    public RI_SubmissionDTO.Consent consent;
}
