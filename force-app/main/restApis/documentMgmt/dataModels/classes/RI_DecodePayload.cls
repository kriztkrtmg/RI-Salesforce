@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_DecodePayload{
	public String url { get; set; }
    public String token { get; set; }

    public RI_DecodePayload(String url, String token) {
        this.url = url;
        this.token = token;
	}
}
