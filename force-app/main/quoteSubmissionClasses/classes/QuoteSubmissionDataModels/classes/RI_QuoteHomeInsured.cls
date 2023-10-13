public with sharing class RI_QuoteHomeInsured {
    public String givenName,
        otherGivenName,
        surname;
    public Long birthDate;
    public String gender,
        maritalStatus,
        insuranceScore,
        educationLevel,
        occupationDesc;
    public List<RI_QuoteAddress> addresses;
    public List<Email> emails;
    public List<Phone> phones;

    public class Phone {
        public Integer phoneNumber;
    }

    public class Email {
        public String email;
    }
}