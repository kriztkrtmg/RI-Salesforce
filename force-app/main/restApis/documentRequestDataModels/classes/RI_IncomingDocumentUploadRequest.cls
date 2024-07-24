@SuppressWarnings(
	'PMD.VariableNamingConventions,PMD.ExcessivePublicCount,PMD.CognitiveComplexity,PMD.NcssMethodCount,PMD.EmptyStatementBlock'
)
public without sharing class RI_IncomingDocumentUploadRequest {
	public String parentId;
	public String documentRequestId;
	public String attachmentLabel;
	public String attachmentType;
	public String attachmentBlob;
	public String documentTypeCode;

	public RI_IncomingDocumentUploadRequest() {
	}
}
