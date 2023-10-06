public with sharing class QuoteInsured {
    public String givenName,
        otherGivenName,
        surname;
    public Long birthDate;
    public String gender,
        maritalStatus,
        insuranceScore;
    public List<QuoteAddress> addresses;
    public List<Email> emails;
    public List<Phone> phones;


    public class Email {
        public String email;
    }

    public class Phone {
        public Integer phoneNumber;
    }
}