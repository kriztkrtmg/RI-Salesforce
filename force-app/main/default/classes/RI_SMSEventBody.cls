public class RI_SMSEventBody {
    public String description;
    public Id whatId;
    public String subject;

    public RI_SMSEventBody(String description, Id whatId, String subject) {
        this.description = description;
        this.whatId = whatId;
        this.subject = subject;
    }
}
