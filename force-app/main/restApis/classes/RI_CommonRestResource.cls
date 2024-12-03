@RestResource(urlMapping='/api/v1/query/records/*')
global with sharing class RI_CommonRestResource {
    
    @HttpPost
    global static void getRecordDetails(){
        RestRequest req = RestContext.request;
        String requestBody = req.requestBody.toString();
        
        // Deserialize the request body into QueryDto
        QueryDto queryDto = (QueryDto)JSON.deserialize(requestBody, QueryDto.class);

        QueryResponseDTO result = RI_CommonRestApiHelper.executeQuery(queryDto);
        
		RestContext.response.responseBody = Blob.valueOf(JSON.serialize(result));
        RestContext.response.headers.put('Content-Type', 'application/json');
		RestContext.response.statusCode = 200;
    }
    
	global class QueryDto {
        public String sobjectName { get; set; }
        public List<ConditionDto> conditions { get; set; }
        public List<String> returnFields { get; set; }
        public Integer limits { get; set; }
	}
    
    global class ConditionDto{
        public String field { get; set; }
        public String value { get; set; }
        public String type { get; set; }
    }

	global class QueryResponseDTO {
        public String message { get; set; }
        public Boolean success { get; set; }
        public Object data { get; set; }
        
        global QueryResponseDTO(String message, Boolean success, Object data) {
            this.message = message;
            this.success = success;
            this.data = data;
        }
	}

}