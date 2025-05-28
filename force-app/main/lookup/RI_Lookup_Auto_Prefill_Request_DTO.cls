public class RI_Lookup_Auto_Prefill_Request_DTO {
    public Person person;
    public Address address;

    public class Person {
        public String firstName;
        public String lastName;
        public String dateOfBirth;
    }

    public class Address {
        public String addressLine1;
        public String city;
        public String state;
        public String zipCode;
    }

    public void validate() {
        List<String> missingFields = new List<String>();

        if (person == null) {
            missingFields.add('person detail');
        }
        if (address == null) {
            missingFields.add('address detail');
        }

        if (person != null) {
            if (String.isBlank(person.firstName)) {
                missingFields.add('firstName');
            }
            if (String.isBlank(person.lastName)) {
                missingFields.add('lastName');
            }
        }

        if (address != null) {
            if (String.isBlank(address.addressLine1)) {
                missingFields.add('addressLine1');
            }
            if (String.isBlank(address.state)) {
                missingFields.add('state');
            }
        }

        if (!missingFields.isEmpty()) {
            throw new IllegalArgumentException(
                'Missing required field(s) in Auto Prefill Request DTO: ' + String.join(missingFields, ', ')
            );
        }
    }
}
