public class RI_Lookup_Property_Request_DTO {
    public String addressLine1;
    public String city;
    public String state;
    public String zipCode;

    public void validate() {
        List<String> missingFields = new List<String>();

        if (String.isBlank(addressLine1)) {
            missingFields.add('addressLine1');
        }
        if (String.isBlank(state)) {
            missingFields.add('state');
        }

        if (!missingFields.isEmpty()) {
            throw new IllegalArgumentException(
                'Missing required field(s) in Property Request DTO: ' + String.join(missingFields, ', ')
            );
        }
    }
}
