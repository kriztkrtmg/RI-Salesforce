/**
 * @description       : Data Model for VDoc Search Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-26-2024
**/
@SuppressWarnings('PMD.PropertyNamingConventions, PMD.VariableNamingConventions, PMD.ExcessiveParameterList', 'PMD.ExcessivePublicCount')
public without sharing class RI_VDocSearchRequest {
    public String AttachClientId { get; set; }
    public String CabinetId { get; set; }
    public String Data1 { get; set; } //Account
    public String Data2 { get; set; } //Policy
    public String Data3 { get; set; } //Claim
    public String Data4 { get; set; } //Task
    public String Data5 { get; set; } //Contact
    public String Data7 { get; set; } //Agency
    public String Data11 { get; set; } //DocumentOutreach
	public String Data12 { get; set; } //ProposedCarrier
    public String GenCode { get; set; }
    public String Keywords {get; set;}


    public RI_VDocSearchRequest(
        String attachClientId,
        String cabinetId,
        String data1,
        String data2,
        String data3,
        String data4,
        String data5,
        String data7,
        String data11,
        String data12,
        String genCode, 
        String keywords
    ) {
        this.AttachClientId = attachClientId;
        this.CabinetId = cabinetId;
        this.Data1 = data1;
        this.Data2 = data2;
        this.Data3 = data3;
        this.Data4 = data4;
        this.Data5 = data5;
        this.Data7 = data7;
        this.Data11 = data11;
        this.Data12 = data12;
        this.GenCode = genCode;
        this.Keywords = keywords;
    }
}
