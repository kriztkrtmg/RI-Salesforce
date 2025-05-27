@SuppressWarnings('PMD.FieldNamingConventions')
public class RI_VoiceAIResponseWrapper {
    public Boolean success;
    public String message;
    public String conversation_id;
    public String callSid;

    public static RI_VoiceAIResponseWrapper parse(String json) {
        return (RI_VoiceAIResponseWrapper) System.JSON.deserialize(json, RI_VoiceAIResponseWrapper.class);
    }
}
