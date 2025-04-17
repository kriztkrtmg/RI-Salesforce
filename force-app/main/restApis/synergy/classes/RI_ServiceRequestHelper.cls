@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_ServiceRequestHelper {
    public String serviceRequestType { get; set; }
    public String subType { get; set; }
    public String details { get; set; }
    public String policyId { get; set; }
  
    // Constructor to initialize the fields
    public RI_ServiceRequestHelper(String policyId, String serviceRequestType, String subType, String details) {
      this.policyId = policyId;
      this.serviceRequestType = serviceRequestType;
      this.subType = subType;
      this.details = details;
    }
  }
  