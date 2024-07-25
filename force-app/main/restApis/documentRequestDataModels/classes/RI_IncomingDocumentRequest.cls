@SuppressWarnings('PMD.VariableNamingConventions,PMD.ExcessivePublicCount,PMD.CognitiveComplexity,PMD.NcssMethodCount')
public without sharing class RI_IncomingDocumentRequest {
	public String documentRequestId;
	public String status;
	public String errors;

	public RI_IncomingDocumentRequest(String documentRequestId, String status, String errors){
        this.documentRequestId = documentRequestId;
        this.status = status;
        this.errors = errors;
    }
}