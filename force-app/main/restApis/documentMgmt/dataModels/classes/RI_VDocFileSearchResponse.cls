/**
 * @description       : Data Model for VDoc File Search Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-12-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocFileSearchResponse extends RI_VDocApiResponse {
    public List<RI_VDocFileResponse> documents { get; set; }

    public RI_VDocFileSearchResponse( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocFileSearchResponse(
          List<RI_VDocFileResponse> documents
        , String message
        , Integer statusCode) {
            super(message, statusCode);
            this.documents = documents;
    }
}
