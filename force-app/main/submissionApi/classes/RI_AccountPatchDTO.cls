/**
 * @description Partial Account update payload for PATCH /api/v2/accounts/{legacyAccountId}.
 *              All fields optional; null values mean "leave unchanged".
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_AccountPatchDTO {
    public String firstName;
    public String middleName;
    public String lastName;
    public String email;
    public String phone;
    public String dateOfBirth;
    public String status;
    public String referralSource;
    public String paymentPreference;
    public RI_SubmissionDTO.Address mailingAddress;
    public RI_SubmissionDTO.Address billingAddress;
}
