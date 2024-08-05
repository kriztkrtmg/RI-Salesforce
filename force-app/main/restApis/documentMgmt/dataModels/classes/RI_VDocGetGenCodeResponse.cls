/**
 * @description       : Data Model for VDoc GenCode Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-16-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocGetGenCodeResponse {
	public String code { get; set; }
	public String description { get; set; }
	public String note { get; set; }

	public RI_VDocGetGenCodeResponse(String code, String description, String note) {
		this.code = code;
		this.description = description;
		this.note = note;
	}
}

    public RI_VDocGetGenCodeResponse(String code, String description, String note) {
        this.code = code;
        this.description = description;
        this.note = note;
    }
}