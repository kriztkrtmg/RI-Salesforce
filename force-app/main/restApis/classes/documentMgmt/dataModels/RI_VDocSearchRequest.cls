/**
 * @description       : Data Model for VDoc Search Request
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-13-2024
**/
@SuppressWarnings('PMD.PropertyNamingConventions')
public without sharing class RI_VDocSearchRequest {
    public String AttachClientId { get; set; }
    public String CabinetId { get; set; }
    public String Data2 { get; set; }

    public RI_VDocSearchRequest(
        String attachClientId,
        String cabinetId,
        String data
    ) {
        this.AttachClientId = attachClientId;
        this.CabinetId = cabinetId;
        this.Data2 = data;
    }
}
