@SuppressWarnings('PMD.PropertyNamingConventions, PMD.VariableNamingConventions, PMD.ExcessiveParameterList', 'PMD.ExcessivePublicCount')
public without sharing class RI_VDocSearchRequestDto {
    public String attachClientId { get; set; } //Account
    public String cabinetId { get; set; }
    public String data1 { get; set; } //Account
    public String data2 { get; set; } //Policy
    public String data3 { get; set; } //Claim
    public String data4 { get; set; } //Task
    public String data5 { get; set; } //Contact
    public String data7 { get; set; } //Agency
    public String data11 { get; set; } //DocumentOutreach
    public String data12 { get; set; } //ProposedCarrier
    public String genCode { get; set; }
    public String keywords {get; set;}

    public RI_VDocSearchRequestDto(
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
            String keywords)
        {

            this.attachClientId = attachClientId;
            this.cabinetId = cabinetId;
            this.data1 = data1;
            this.data2 = data2;
            this.data3 = data3;
            this.data4 = data4;
            this.data5 = data5;
            this.data7 = data7;
            this.data11 = data11;
            this.data12 = data12;
            this.genCode = genCode;
            this.keywords = keywords;
        }
}
