/**
 * @description Outbound projection of a Producer (User) for the REST mirror.
 *              The external key is Username; Salesforce User Ids are not exposed.
 */
@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_ProducerReadDTO {
    public String username;
    public String firstName;
    public String lastName;
    public String fullName;
    public String email;
    public String phone;
    public String mobilePhone;
    public String title;
    public String department;
    public Boolean isActive;
    public Boolean isProducer;
    public Datetime createdAt;
    public Datetime updatedAt;

    public static RI_ProducerReadDTO fromRecord(User u) {
        RI_ProducerReadDTO dto = new RI_ProducerReadDTO();
        dto.username = u.Username;
        dto.firstName = u.FirstName;
        dto.lastName = u.LastName;
        dto.fullName = u.Name;
        dto.email = u.Email;
        dto.phone = u.Phone;
        dto.mobilePhone = u.MobilePhone;
        dto.title = u.Title;
        dto.department = u.Department;
        dto.isActive = u.IsActive;
        dto.isProducer = u.VRNA__Producer__c;
        dto.createdAt = u.CreatedDate;
        dto.updatedAt = u.LastModifiedDate;
        return dto;
    }

    public static List<RI_ProducerReadDTO> fromRecords(List<User> users) {
        List<RI_ProducerReadDTO> out = new List<RI_ProducerReadDTO>();
        for (User u : users) {
            out.add(fromRecord(u));
        }
        return out;
    }
}
