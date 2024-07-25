/**
 * @description       : Standard API Response data model
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-11-2024
**/
public abstract class RI_VDocApiResponse {
    
    private String message {get; set;}
    private Integer statusCode {get; set;}

    public RI_VDocApiResponse(String message, Integer statusCode){
        this.message = message;
        this.statusCode = statusCode;
    }

    public void setMessage(String message){
        this.message = message;
    }

    public void setStatusCode (Integer statusCode){
        this.statusCode = statusCode;
    }

    public String getMessage(){
        return this.message;
    }

    public Integer getStatusCode(){
        return this.statusCode;
    }
}
